import 'dart:convert';

import 'package:sofascore_clone/data/services/football_api_service.dart';
import 'package:sofascore_clone/data/services/media_lookup.dart';
import 'package:sofascore_clone/data/services/mock_football_data.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';
import 'package:sofascore_clone/domain/models/market_feed.dart';
import 'package:sofascore_clone/domain/models/market_source.dart';
import 'package:material_ui/material_ui.dart' show Color;

class FootballRepository {
  FootballRepository({FootballApiService? apiService})
      : _apiService = apiService ?? FootballApiService(),
        _leagues = {
          for (final league in MockFootballData.leagues) league.id: league,
        },
        _clubs = {
          for (final club in MockFootballData.clubs) club.id: club,
        },
        _players = {
          for (final player in MockFootballData.players) player.id: player,
        },
        _transfers = List<TransferDeal>.from(MockFootballData.transfers),
        _matches = List<FootballMatch>.from(MockFootballData.matches),
        _standingsByLeague = {
          for (final entry in MockFootballData.standingsByLeague.entries)
            entry.key: List<StandingRow>.from(entry.value),
        };

  final FootballApiService _apiService;
  final Map<String, League> _leagues;
  final Map<String, Club> _clubs;
  final Map<String, Player> _players;
  final List<TransferDeal> _transfers;
  final List<FootballMatch> _matches;
  final Map<String, List<StandingRow>> _standingsByLeague;
  final Map<String, FootballMatch> _matchArchive = {
    for (final m in MockFootballData.matches) m.id: m,
  };
  List<MarketFeedItem> _marketFeed = const [];
  final Map<String, MarketSourceStatus> _marketSourceStatus = {};
  bool _hasRemoteMatches = false;
  DateTime? _loadedDate;

  bool get hasRemoteMatches => _hasRemoteMatches;

  List<League> getLeagues() => List.unmodifiable(_leagues.values);

  // ID desconhecido devolve um registro neutro, nunca outro clube ou liga.
  League getLeagueById(String id) =>
      _leagues[id] ??
      League(
        id: id,
        name: 'Outra competição',
        country: 'Mundo',
        flag: '⚽',
        accentColor: const Color(0xFF374DF5),
        season: '',
      );

  List<Club> getClubs() => List.unmodifiable(_clubs.values);

  Club getClubById(String id) =>
      _clubs[id] ??
      Club(
        id: id,
        name: 'Clube não identificado',
        shortName: '?',
        leagueId: '',
        country: '',
        primaryColor: const Color(0xFF64748B),
        secondaryColor: const Color(0xFFE2E8F0),
        squadValueMillions: 0,
      );

  List<Player> getPlayers() => List.unmodifiable(_players.values);

  Player? getPlayerById(String id) => _players[id];

  List<TransferDeal> getTransfers() => List.unmodifiable(_transfers);

  List<FootballMatch> getMatches() => List.unmodifiable(_matches);

  FootballMatch? getMatchById(String id) {
    for (final m in _matches) {
      if (m.id == id) return m;
    }
    return _matchArchive[id];
  }

  List<FootballMatch> getMatchesByIds(Iterable<String> ids) {
    final result = <FootballMatch>[];
    for (final id in ids) {
      final m = getMatchById(id);
      if (m != null) result.add(m);
    }
    return result;
  }

  DateTime? _valuesUpdatedAt;
  String? _valuesSource;

  /// Data da base de valores conferidos em uso.
  DateTime? get valuesUpdatedAt => _valuesUpdatedAt;
  String? get valuesSource => _valuesSource;

  Future<void> refreshMarketValues() async =>
      applyMarketValues(await _apiService.fetchMarketValuesJson());

  /// Aplica a base `data/valores.json`. Devolve quantos jogadores ficaram
  /// com valor conferido. Bases mais antigas que a atual são ignoradas.
  int applyMarketValues(String jsonText) {
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map) throw const FormatException('Base de valores inválida');
    final updatedAt = DateTime.tryParse('${decoded['atualizadoEm']}');
    final players = decoded['jogadores'];
    if (updatedAt == null || players is! List) {
      throw const FormatException('Base de valores inválida');
    }
    final current = _valuesUpdatedAt;
    if (current != null && updatedAt.isBefore(current)) return 0;

    var verified = 0;
    for (final raw in players) {
      if (raw is! Map) continue;
      final id = '${raw['id']}';
      final player = _players[id];
      if (player == null) continue;
      final query = raw['busca'];
      if (query is String && query.isNotEmpty) {
        MediaLookup.instance.setPlayerQuery(id, query);
      }
      final value = raw['valor'];
      final checkedAt = DateTime.tryParse('${raw['conferidoEm']}');
      if (value is! num || value <= 0 || checkedAt == null) continue;
      final previous = raw['anterior'];
      final reference = raw['referencia'];
      _players[id] = player.withVerifiedValue(
        valueMillions: value.toDouble(),
        checkedAt: checkedAt,
        previousValueMillions: previous is num ? previous.toDouble() : null,
        referenceUrl: reference is String && reference.startsWith('https://')
            ? reference
            : null,
      );
      verified++;
    }
    _valuesUpdatedAt = updatedAt;
    final source = decoded['fonte'];
    _valuesSource = source is String ? source : null;
    return verified;
  }

  List<MarketFeedItem> getMarketFeed() => List.unmodifiable(_marketFeed);

  /// Busca as notícias do mercado e devolve quantas são novas.
  ///
  /// Cada fonte é independente: uma fora do ar não esconde as outras. Só
  /// lança erro quando nenhuma responde. Sem [force], respeita o intervalo
  /// mínimo de cada fonte.
  Future<int> refreshMarketFeed({bool force = false}) async {
    final now = DateTime.now();
    final due = MarketSource.all.where((source) {
      final last = _marketSourceStatus[source.id]?.checkedAt;
      return force || last == null || now.difference(last) >= source.minInterval;
    });
    var added = 0;
    await Future.wait(
      due.map((source) async {
        var failed = false;
        try {
          added += _mergeMarketFeed(await _apiService.fetchMarketSource(source));
        } catch (_) {
          failed = true;
        }
        _marketSourceStatus[source.id] = MarketSourceStatus(
          failed: failed,
          checkedAt: DateTime.now(),
        );
      }),
    );
    final allFailed = MarketSource.all.every(
      (source) => _marketSourceStatus[source.id]?.failed ?? false,
    );
    if (allFailed) throw Exception('Notícias do mercado indisponíveis');
    return added;
  }

  MarketSourceStatus? getMarketSourceStatus(String sourceId) =>
      _marketSourceStatus[sourceId];

  int _mergeMarketFeed(List<MarketFeedItem> incoming) {
    final known = {for (final item in _marketFeed) item.id};
    _marketFeed = MarketFeedItem.merge(_marketFeed, incoming);
    return _marketFeed.where((item) => !known.contains(item.id)).length;
  }

  List<StandingRow> getStandingsForLeague(String leagueId) =>
      List.unmodifiable(_standingsByLeague[leagueId] ?? const []);

  void addCustomTransfer(TransferDeal deal) {
    _transfers.insert(0, deal);
  }

  /// Syncs REAL current-day matches and standings from the selected API. Replaces mock matches when online so data is
  /// 100% up-to-date for the requested date, while preserving archived matches
  /// so Favorites and open MatchDetail screens never break.
  Future<String> syncFromApi({
    required ApiProviderMode mode,
    DateTime? targetDate,
    bool includeStandings = true,
    String? apiFootballKey,
  }) async {
    if (mode == ApiProviderMode.offlineOnly) {
      _showLocalMatches();
      return 'Modo offline ativo (base local)';
    }

    final date = targetDate ?? DateTime.now();
    final FootballApiPayload payload;
    try {
      payload = switch (mode) {
        ApiProviderMode.espnPublic => await _apiService.fetchFromEspnPublic(
          targetDate: targetDate,
          includeStandings: includeStandings,
        ),
        ApiProviderMode.apiFootballV3 =>
          await _apiService.fetchFromApiFootballV3(apiFootballKey ?? ''),
        ApiProviderMode.offlineOnly => FootballApiPayload(
          leagues: const [],
          clubs: const [],
          matches: const [],
          standingsByLeague: const {},
          providerLabel: 'Offline',
          syncedDate: DateTime.now(),
        ),
      };
    } catch (_) {
      // Sem conexão, mantém o que já foi carregado do mesmo dia; de outro
      // dia, volta à base local para não exibir jogos na data errada.
      final loaded = _loadedDate;
      if (loaded == null || !_isSameDay(loaded, date)) _showLocalMatches();
      rethrow;
    }

    for (final league in payload.leagues) {
      _leagues[league.id] = league;
    }

    for (final club in payload.clubs) {
      _clubs[club.id] = club;
      MediaLookup.instance.registerClubLogo(club.name, club.logoUrl);
    }

    _hasRemoteMatches = true;
    _loadedDate = date;
    _matches
      ..clear()
      ..addAll(payload.matches.map(_keepLoadedDetails));
    for (final m in _matches) {
      _matchArchive[m.id] = m;
    }

    for (final entry in payload.standingsByLeague.entries) {
      if (entry.value.isNotEmpty) {
        _standingsByLeague[entry.key] = entry.value;
      }
    }

    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    return '${payload.providerLabel} ($hh:$mm): ${payload.matches.length} jogos reais';
  }

  void _showLocalMatches() {
    _hasRemoteMatches = false;
    _loadedDate = null;
    _matches
      ..clear()
      ..addAll(MockFootballData.matches);
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// O placar geral não traz gols, estatísticas nem escalações; sem isto, cada
  /// atualização automática apagaria os detalhes de uma partida já aberta.
  FootballMatch _keepLoadedDetails(FootballMatch fresh) {
    final old = _matchArchive[fresh.id];
    if (old == null) return fresh;
    return fresh.copyWith(
      events: fresh.events.isEmpty ? old.events : null,
      stats: fresh.stats.length < old.stats.length ? old.stats : null,
      homeLineup: fresh.homeLineup.isEmpty ? old.homeLineup : null,
      awayLineup: fresh.awayLineup.isEmpty ? old.awayLineup : null,
      homeFormation: fresh.homeLineup.isEmpty ? old.homeFormation : null,
      awayFormation: fresh.awayLineup.isEmpty ? old.awayFormation : null,
    );
  }

  /// Loads live match events, boxscore statistics, and starting 11 lineups
  /// on demand from ESPN's unified summary endpoint.
  Future<bool> loadMatchSummary(String matchId) async {
    if (!matchId.startsWith('espn_')) return false;
    if (getMatchById(matchId) == null) return false;

    final summary = await _apiService.fetchEspnMatchSummary(matchId);
    if (summary == null) return false;

    // Lido depois da resposta: o placar pode ter mudado durante a espera.
    final idx = _matches.indexWhere((m) => m.id == matchId);
    final existing = idx != -1 ? _matches[idx] : _matchArchive[matchId];
    if (existing == null) return false;

    final updated = existing.copyWith(
      homeFormation: summary.homeFormation,
      awayFormation: summary.awayFormation,
      events: summary.events.isNotEmpty ? summary.events : null,
      stats: summary.stats.isNotEmpty ? summary.stats : null,
      homeLineup: summary.homeLineup.isNotEmpty ? summary.homeLineup : null,
      awayLineup: summary.awayLineup.isNotEmpty ? summary.awayLineup : null,
    );
    _matchArchive[matchId] = updated;
    if (idx != -1) {
      _matches[idx] = updated;
    }
    return true;
  }

  /// Searches any player globally via TheSportsDB free API (`v1/json/123`).
  Future<List<GlobalPlayerSearchResult>> searchGlobalPlayers(String query) {
    return _apiService.searchGlobalPlayers(query);
  }

  /// Avança 1 minuto apenas nos jogos de demonstração; nunca nos reais.
  void tickLiveMatches() {
    if (_hasRemoteMatches) return;
    for (var i = 0; i < _matches.length; i++) {
      final m = _matches[i];
      if (m.status == MatchStatus.live && m.minute < 90) {
        final nextMinute = m.minute + 1;
        _matches[i] = m.copyWith(
          status: nextMinute >= 90 ? MatchStatus.finished : MatchStatus.live,
          minute: nextMinute,
        );
      }
    }
  }
}
