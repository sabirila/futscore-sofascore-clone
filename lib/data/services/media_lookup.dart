import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:sofascore_clone/domain/models/market_feed.dart' show foldText;

/// Escudos de clubes e fotos de jogadores, sempre carregados da internet.
///
/// - Escudos: endereços informados pela ESPN junto com jogos e tabelas.
/// - Fotos: cadastro de jogadores do TheSportsDB, consultado pelo nome. Só
///   são aceitas quando o esporte e o clube conferem, para não exibir a foto
///   de outra pessoa.
class MediaLookup extends ChangeNotifier {
  MediaLookup({http.Client? client}) : _client = client ?? http.Client();

  static MediaLookup instance = MediaLookup();

  static const _playerSearch =
      'https://www.thesportsdb.com/api/v1/json/123/searchplayers.php';

  // O plano gratuito aceita 30 consultas por minuto; ficamos bem abaixo.
  static const _pause = Duration(seconds: 3);

  final http.Client _client;

  /// Desligado por padrão: nos testes não há consultas nem temporizadores.
  bool enabled = false;

  final Map<String, String> _clubLogos = {};
  final Map<String, String?> _playerPhotos = {};
  final Map<String, String> _playerQueries = {};
  final List<(String key, String query, String team)> _queue = [];
  bool _working = false;

  static const _clubAliases = {
    'inter de milao': 'internazionale',
    'bayern de munique': 'bayern munich',
  };

  static String _clubKey(String name) => foldText(name)
      .replaceAll(RegExp(r'\b(fc|cf|sc|ec|afc)\b'), '')
      .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  void registerClubLogo(String clubName, String? url) {
    if (url == null || !url.startsWith('https://')) return;
    final key = _clubKey(clubName);
    if (key.isEmpty || _clubLogos[key] == url) return;
    _clubLogos[key] = url;
    notifyListeners();
  }

  /// Escudo de um clube pelo nome, tolerando variações ("FC Barcelona").
  String? clubLogo(String clubName) {
    final key = _clubKey(clubName);
    final direct = _clubLogos[key] ?? _clubLogos[_clubAliases[key]];
    if (direct != null || key.length < 5) return direct;
    for (final entry in _clubLogos.entries) {
      if (entry.key.length < 5) continue;
      if (entry.key.contains(key) || key.contains(entry.key)) {
        return entry.value;
      }
    }
    return null;
  }

  /// Nome a usar na busca da foto, quando difere do nome exibido.
  void setPlayerQuery(String playerId, String query) =>
      _playerQueries[playerId] = query;

  /// Foto já encontrada, ou `null`. A primeira chamada agenda a busca.
  String? playerPhoto({
    required String playerId,
    required String name,
    required String team,
  }) {
    final key = '$playerId|${_clubKey(team)}';
    if (_playerPhotos.containsKey(key)) return _playerPhotos[key];
    if (!enabled) return null;
    _playerPhotos[key] = null;
    _queue.add((key, _playerQueries[playerId] ?? name, team));
    if (!_working) unawaited(_work());
    return null;
  }

  Future<void> _work() async {
    _working = true;
    while (_queue.isNotEmpty && enabled) {
      final (key, query, team) = _queue.removeAt(0);
      final photo = await _findPhoto(query, team);
      if (photo != null) {
        _playerPhotos[key] = photo;
        notifyListeners();
      }
      await Future<void>.delayed(_pause);
    }
    _working = false;
  }

  Future<String?> _findPhoto(String query, String team) async {
    try {
      final uri = Uri.parse(_playerSearch).replace(
        queryParameters: {'p': query},
      );
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      return pickPlayerPhoto(
        jsonDecode(utf8.decode(response.bodyBytes)),
        query: query,
        team: team,
      );
    } catch (_) {
      return null;
    }
  }

  /// Escolhe a foto na resposta do TheSportsDB, ou `null` se algo não bater.
  @visibleForTesting
  static String? pickPlayerPhoto(
    Object? decoded, {
    required String query,
    required String team,
  }) {
    final players = decoded is Map ? decoded['player'] : null;
    if (players is! List) return null;
    final teamKey = _clubKey(team);
    final queryWords = foldText(query).split(' ').where((w) => w.length > 3);
    for (final raw in players) {
      if (raw is! Map || raw['strSport'] != 'Soccer') continue;
      final name = foldText('${raw['strPlayer'] ?? ''}');
      final playerTeam = _clubKey('${raw['strTeam'] ?? ''}');
      final sameName = queryWords.any(name.contains);
      final sameTeam = playerTeam.length >= 4 &&
          teamKey.length >= 4 &&
          (playerTeam.contains(teamKey) || teamKey.contains(playerTeam));
      if (!sameName || !sameTeam) continue;
      for (final field in ['strCutout', 'strThumb', 'strRender']) {
        final url = raw[field];
        if (url is String && url.startsWith('https://')) return url;
      }
    }
    return null;
  }
}
