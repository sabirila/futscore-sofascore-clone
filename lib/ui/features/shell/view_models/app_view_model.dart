import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/data/repositories/football_repository.dart';
import 'package:sofascore_clone/data/services/football_api_service.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:sofascore_clone/data/services/media_lookup.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';
import 'package:sofascore_clone/domain/models/market_feed.dart';
import 'package:sofascore_clone/domain/models/market_source.dart';
import 'package:sofascore_clone/domain/services/live_poller.dart';

enum MarketSortMode { valueDesc, growthDesc, dropDesc, ratingDesc }

extension MarketSortModeX on MarketSortMode {
  String get label => switch (this) {
    MarketSortMode.valueDesc => 'Maior Valor',
    MarketSortMode.growthDesc => 'Mais Valorizados',
    MarketSortMode.dropDesc => 'Maior Queda',
    MarketSortMode.ratingDesc => 'Nota SofaScore',
  };
}

class AppViewModel extends ChangeNotifier {
  AppViewModel({
    required this._repository,
    String initialApiFootballKey = '',
  })  : _apiFootballKey = initialApiFootballKey;

  final FootballRepository _repository;

  int _selectedTabIndex = 0;
  int get selectedTabIndex => _selectedTabIndex;

  // Live API sync state
  ApiProviderMode _apiProviderMode = ApiProviderMode.espnPublic;
  ApiProviderMode get apiProviderMode => _apiProviderMode;

  String _apiFootballKey;
  String get apiFootballKey => _apiFootballKey;

  // Tempo real: mercado e placar têm ritmos independentes.
  static const marketInterval = Duration(seconds: 60);

  late final LivePoller _marketPoller = LivePoller(
    task: _pollMarket,
    interval: () => marketInterval,
  );
  late final LivePoller _scorePoller = LivePoller(
    task: _pollScores,
    interval: _scoreInterval,
  );

  bool _isDisposed = false;
  bool _isInForeground = false;
  bool _realtimeEnabled = true;

  /// Preferência do usuário (botão pausar/retomar).
  bool get realtimeEnabled => _realtimeEnabled;
  bool get isRealtimeActive => _marketPoller.isActive;

  DateTime? _marketUpdatedAt;
  DateTime? get marketUpdatedAt => _marketUpdatedAt;

  bool _marketFailed = false;
  bool get marketFailed => _marketFailed;

  bool _isRefreshingMarket = false;
  bool get isRefreshingMarket => _isRefreshingMarket;

  int _unseenMarketCount = 0;
  int get unseenMarketCount => _unseenMarketCount;

  MarketMoveKind? _marketKindFilter;
  MarketMoveKind? get marketKindFilter => _marketKindFilter;

  List<MarketFeedItem> get marketFeed => _repository.getMarketFeed();

  String? _marketSourceFilter;
  String? get marketSourceFilter => _marketSourceFilter;

  String _marketNewsQuery = '';
  String get marketNewsQuery => _marketNewsQuery;

  bool _forceMarketRefresh = false;

  /// Notícias após busca e filtro de fonte, antes do filtro de situação.
  List<MarketFeedItem> get _searchedMarketFeed {
    final words = foldText(_marketNewsQuery)
        .split(' ')
        .where((word) => word.isNotEmpty)
        .toList();
    return marketFeed.where((item) {
      if (_marketSourceFilter != null && item.sourceId != _marketSourceFilter) {
        return false;
      }
      if (words.isEmpty) return true;
      final text = item.searchText;
      return words.every(text.contains);
    }).toList();
  }

  List<MarketFeedItem> get filteredMarketFeed {
    final items = _searchedMarketFeed;
    return _marketKindFilter == null
        ? items
        : items.where((i) => i.kind == _marketKindFilter).toList();
  }

  /// Quantas notícias de cada situação há na busca atual.
  Map<MarketMoveKind, int> get marketKindCounts {
    final counts = <MarketMoveKind, int>{};
    for (final item in _searchedMarketFeed) {
      counts[item.kind] = (counts[item.kind] ?? 0) + 1;
    }
    return counts;
  }

  int marketSourceCount(String sourceId) =>
      marketFeed.where((item) => item.sourceId == sourceId).length;

  MarketSourceStatus? marketSourceStatus(String sourceId) =>
      _repository.getMarketSourceStatus(sourceId);

  /// Clubes mais citados nas notícias carregadas.
  List<String> get trendingMarketClubs {
    final counts = <String, int>{};
    for (final item in marketFeed) {
      for (final club in item.clubNames) {
        counts[club] = (counts[club] ?? 0) + 1;
      }
    }
    final clubs = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    return clubs.take(10).toList();
  }

  bool _syncRequested = false;
  bool _syncWithStandings = false;
  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  bool _isApiConnected = false;
  bool get isApiConnected => _isApiConnected;

  String _apiStatusMessage = 'ESPN PT-BR + TheSportsDB pronta';
  String get apiStatusMessage => _apiStatusMessage;

  bool _isLoadingMatchSummary = false;
  bool get isLoadingMatchSummary => _isLoadingMatchSummary;

  // Global live player search (TheSportsDB 123)
  bool _isSearchingGlobalPlayers = false;
  bool get isSearchingGlobalPlayers => _isSearchingGlobalPlayers;

  List<GlobalPlayerSearchResult> _globalPlayerResults = const [];
  List<GlobalPlayerSearchResult> get globalPlayerResults =>
      List.unmodifiable(_globalPlayerResults);

  // Matches state (real calendar date)
  DateTime _selectedDate = DateTime.now();
  DateTime get selectedDate => _selectedDate;

  int _selectedDayOffset = 0;
  int get selectedDayOffset => _selectedDayOffset;

  bool _onlyLiveMatches = false;
  bool get onlyLiveMatches => _onlyLiveMatches;

  String _matchSearchQuery = '';
  String get matchSearchQuery => _matchSearchQuery;

  // Transfers state
  TransferStatus? _transferFilter;
  TransferStatus? get transferFilter => _transferFilter;

  String _transferSearchQuery = '';
  String get transferSearchQuery => _transferSearchQuery;

  // Market value state
  PlayerPosition? _marketPositionFilter;
  PlayerPosition? get marketPositionFilter => _marketPositionFilter;

  String? _marketLeagueFilter;
  String? get marketLeagueFilter => _marketLeagueFilter;

  MarketSortMode _marketSortMode = MarketSortMode.valueDesc;
  MarketSortMode get marketSortMode => _marketSortMode;

  String _marketSearchQuery = '';
  String get marketSearchQuery => _marketSearchQuery;

  // Leagues state
  String _selectedLeagueId = 'epl';
  String get selectedLeagueId => _selectedLeagueId;

  // Favorites state
  final Set<String> _favoriteMatchIds = {'m1', 'm2'};
  final Set<String> _favoritePlayerIds = {'yamal', 'vini', 'estevao'};
  final Set<String> _favoriteClubIds = {'fla', 'rma'};

  Set<String> get favoriteMatchIds => Set.unmodifiable(_favoriteMatchIds);
  Set<String> get favoritePlayerIds => Set.unmodifiable(_favoritePlayerIds);
  Set<String> get favoriteClubIds => Set.unmodifiable(_favoriteClubIds);

  // Repository accessors
  List<League> get leagues => _repository.getLeagues();
  List<Club> get clubs => _repository.getClubs();
  List<Player> get allPlayers => _repository.getPlayers();
  List<FootballMatch> get allMatches => _repository.getMatches();
  List<TransferDeal> get allTransfers => _repository.getTransfers();
  bool get hasRemoteMatches => _repository.hasRemoteMatches;

  Club clubById(String id) => _repository.getClubById(id);
  League leagueById(String id) => _repository.getLeagueById(id);
  Player? playerById(String id) => _repository.getPlayerById(id);
  FootballMatch? matchById(String id) => _repository.getMatchById(id);
  List<FootballMatch> get favoriteMatches =>
      _repository.getMatchesByIds(_favoriteMatchIds);
  List<StandingRow> standingsFor(String leagueId) =>
      _repository.getStandingsForLeague(leagueId);

  int get liveMatchesCount =>
      _repository.getMatches().where((m) => m.isLive).length;

  String get formattedSelectedDate {
    final d = _selectedDate.day.toString().padLeft(2, '0');
    final m = _selectedDate.month.toString().padLeft(2, '0');
    final y = _selectedDate.year;
    return '$d/$m/$y';
  }

  List<FootballMatch> get filteredMatches {
    final q = _matchSearchQuery.trim().toLowerCase();
    return _repository.getMatches().where((m) {
      if (_onlyLiveMatches && !m.isLive) return false;
      // When showing offline fallback data, filter by dayOffset;
      // when showing remote matches, all loaded matches already belong to _selectedDate.
      if (!hasRemoteMatches &&
          !_onlyLiveMatches &&
          q.isEmpty &&
          m.dayOffset != _selectedDayOffset) {
        return false;
      }
      if (q.isNotEmpty) {
        final home = clubById(m.homeClubId).name.toLowerCase();
        final away = clubById(m.awayClubId).name.toLowerCase();
        final league = leagueById(m.leagueId).name.toLowerCase();
        if (!home.contains(q) && !away.contains(q) && !league.contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  List<TransferDeal> get filteredTransfers {
    final q = _transferSearchQuery.trim().toLowerCase();
    return _repository.getTransfers().where((t) {
      if (_transferFilter != null && t.status != _transferFilter) return false;
      if (q.isNotEmpty) {
        final player = playerById(t.playerId)?.name.toLowerCase() ?? '';
        final from = clubById(t.fromClubId).name.toLowerCase();
        final to = clubById(t.toClubId).name.toLowerCase();
        if (!player.contains(q) && !from.contains(q) && !to.contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  double get totalConfirmedTransferVolumeMillions => _repository
      .getTransfers()
      .where((t) => t.status == TransferStatus.confirmed)
      .fold<double>(0.0, (sum, item) => sum + item.feeMillions);

  int get activeRumorsCount => _repository
      .getTransfers()
      .where((t) => t.status == TransferStatus.rumor)
      .length;

  List<Player> get filteredMarketPlayers {
    final q = _marketSearchQuery.trim().toLowerCase();
    final list = _repository.getPlayers().where((p) {
      if (_marketPositionFilter != null && p.position != _marketPositionFilter) {
        return false;
      }
      if (_marketLeagueFilter != null && p.leagueId != _marketLeagueFilter) {
        return false;
      }
      if (q.isNotEmpty) {
        final club = clubById(p.clubId).name.toLowerCase();
        if (!p.name.toLowerCase().contains(q) &&
            !club.contains(q) &&
            !p.nationality.toLowerCase().contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();

    list.sort((a, b) => switch (_marketSortMode) {
      MarketSortMode.valueDesc =>
        b.marketValueMillions.compareTo(a.marketValueMillions),
      MarketSortMode.growthDesc =>
        b.valueDeltaPercent.compareTo(a.valueDeltaPercent),
      MarketSortMode.dropDesc =>
        a.valueDeltaPercent.compareTo(b.valueDeltaPercent),
      MarketSortMode.ratingDesc =>
        b.sofascoreRating.compareTo(a.sofascoreRating),
    });
    return list;
  }

  // API Commands
  void setApiProviderMode(ApiProviderMode mode) {
    _apiProviderMode = mode;
    _applyRealtimeState();
    notifyListeners();
  }

  // Tempo real

  /// Chamado quando o app abre/volta (`true`) ou vai para segundo plano
  /// (`false`), para não gastar bateria e dados com a tela apagada.
  void setForeground(bool value) {
    if (_isInForeground == value) return;
    _isInForeground = value;
    if (value) unawaited(loadMarketValues());
    _applyRealtimeState();
  }

  DateTime? get valuesUpdatedAt => _repository.valuesUpdatedAt;
  String? get valuesSource => _repository.valuesSource;
  int get verifiedValuesCount =>
      allPlayers.where((p) => p.hasVerifiedValue).length;

  DateTime? _valuesCheckedAt;

  /// Carrega os valores conferidos: primeiro a cópia que veio com o app,
  /// depois a mais recente do repositório (no máximo uma vez a cada 12 h).
  Future<void> loadMarketValues() async {
    MediaLookup.instance.enabled = true;
    if (_repository.valuesUpdatedAt == null) {
      try {
        _repository.applyMarketValues(
          await rootBundle.loadString('data/valores.json'),
        );
        _notify();
      } catch (_) {
        // Sem a cópia local, seguem os valores de demonstração.
      }
    }
    final last = _valuesCheckedAt;
    final now = DateTime.now();
    if (_apiProviderMode == ApiProviderMode.offlineOnly ||
        (last != null && now.difference(last) < const Duration(hours: 12))) {
      return;
    }
    _valuesCheckedAt = now;
    try {
      await _repository.refreshMarketValues();
      _notify();
    } catch (_) {
      // Sem conexão: tenta de novo quando o app voltar a abrir.
      _valuesCheckedAt = null;
    }
  }

  /// Usado em testes e em recargas manuais.
  int applyMarketValues(String jsonText) {
    final verified = _repository.applyMarketValues(jsonText);
    _notify();
    return verified;
  }

  void toggleRealtime() {
    _realtimeEnabled = !_realtimeEnabled;
    _applyRealtimeState();
    notifyListeners();
  }

  void _applyRealtimeState() {
    final shouldRun = _isInForeground &&
        _realtimeEnabled &&
        _apiProviderMode != ApiProviderMode.offlineOnly;
    if (shouldRun) {
      _marketPoller.start();
      _scorePoller.start();
    } else {
      _marketPoller.stop();
      _scorePoller.stop();
    }
  }

  Duration _scoreInterval() {
    // A chave gratuita da API-Football permite só 100 consultas por dia.
    if (_apiProviderMode == ApiProviderMode.apiFootballV3) {
      return const Duration(minutes: 15);
    }
    return hasRemoteMatches && liveMatchesCount > 0
        ? const Duration(seconds: 30)
        : const Duration(minutes: 5);
  }

  Future<bool> _pollScores() async {
    if (_selectedDayOffset == 0) _selectedDate = DateTime.now();
    // A classificação muda pouco: só é buscada até a primeira sincronização.
    await syncFromApi(includeStandings: !_isApiConnected);
    return _isApiConnected;
  }

  Future<bool> _pollMarket() async {
    _isRefreshingMarket = true;
    _notify();
    try {
      final isFirstLoad = marketFeed.isEmpty;
      final force = _forceMarketRefresh;
      _forceMarketRefresh = false;
      final added = await _repository.refreshMarketFeed(force: force);
      if (!isFirstLoad && _selectedTabIndex != 1) _unseenMarketCount += added;
      _marketUpdatedAt = DateTime.now();
      _marketFailed = false;
      return true;
    } catch (_) {
      _marketFailed = true;
      return false;
    } finally {
      _isRefreshingMarket = false;
      _notify();
    }
  }

  Future<void> refreshMarket() async {
    if (_apiProviderMode == ApiProviderMode.offlineOnly) return;
    _forceMarketRefresh = true;
    await _marketPoller.runNow();
  }

  void setMarketSourceFilter(String? sourceId) {
    _marketSourceFilter = sourceId;
    notifyListeners();
  }

  void setMarketNewsQuery(String query) {
    _marketNewsQuery = query.trim();
    notifyListeners();
  }

  void setMarketKindFilter(MarketMoveKind? kind) {
    _marketKindFilter = kind;
    notifyListeners();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _marketPoller.stop();
    _scorePoller.stop();
    super.dispose();
  }

  void setApiFootballKey(String key) {
    _apiFootballKey = key.trim();
    notifyListeners();
  }

  Future<void> syncFromApi({bool includeStandings = true}) async {
    _syncWithStandings = _syncWithStandings || includeStandings;
    if (_isSyncing) {
      // Trocar de dia durante uma sincronização não pode ser ignorado.
      _syncRequested = true;
      return;
    }
    _isSyncing = true;
    try {
      do {
        _syncRequested = false;
        final withStandings = _syncWithStandings;
        _syncWithStandings = false;
        await _syncOnce(withStandings);
      } while (_syncRequested && !_isDisposed);
    } finally {
      _isSyncing = false;
      _notify();
    }
  }

  Future<void> _syncOnce(bool includeStandings) async {
    _apiStatusMessage = 'Atualizando jogos reais de $formattedSelectedDate...';
    _notify();

    try {
      final result = await _repository.syncFromApi(
        mode: _apiProviderMode,
        targetDate: _selectedDate,
        includeStandings: includeStandings,
        apiFootballKey: _apiFootballKey,
      );
      _isApiConnected = _apiProviderMode != ApiProviderMode.offlineOnly;
      _apiStatusMessage = result;
    } catch (e) {
      _isApiConnected = false;
      _apiStatusMessage =
          'Sem conexão: ${e.toString().replaceFirst('Exception: ', '')}';
    }
  }

  Future<void> loadMatchDetails(String matchId, {bool silent = false}) async {
    if (!matchId.startsWith('espn_')) return;
    if (!silent) {
      _isLoadingMatchSummary = true;
      notifyListeners();
    }
    try {
      await _repository.loadMatchSummary(matchId);
    } finally {
      if (!silent) _isLoadingMatchSummary = false;
      _notify();
    }
  }

  Future<void> searchGlobalPlayers(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      _globalPlayerResults = const [];
      notifyListeners();
      return;
    }
    _isSearchingGlobalPlayers = true;
    notifyListeners();
    try {
      _globalPlayerResults = await _repository.searchGlobalPlayers(trimmed);
    } finally {
      _isSearchingGlobalPlayers = false;
      notifyListeners();
    }
  }

  // Navigation & filter commands
  void setTab(int index) {
    if (_selectedTabIndex == index) return;
    _selectedTabIndex = index;
    if (index == 1) _unseenMarketCount = 0;
    notifyListeners();
  }

  void setDayOffset(int offset) {
    _selectedDayOffset = offset;
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day + offset);
    _onlyLiveMatches = false;
    notifyListeners();
    if (_apiProviderMode == ApiProviderMode.espnPublic) {
      syncFromApi(includeStandings: false);
    }
  }

  void setCustomDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final chosen = DateTime.utc(date.year, date.month, date.day);
    _selectedDate = DateTime(date.year, date.month, date.day);
    _selectedDayOffset = chosen.difference(today).inDays;
    _onlyLiveMatches = false;
    notifyListeners();
    if (_apiProviderMode == ApiProviderMode.espnPublic) {
      syncFromApi(includeStandings: false);
    }
  }

  void toggleOnlyLive() {
    _onlyLiveMatches = !_onlyLiveMatches;
    notifyListeners();
  }

  void setMatchSearchQuery(String query) {
    _matchSearchQuery = query;
    notifyListeners();
  }

  void setTransferFilter(TransferStatus? status) {
    _transferFilter = status;
    notifyListeners();
  }

  void setTransferSearchQuery(String query) {
    _transferSearchQuery = query;
    notifyListeners();
  }

  void setMarketPositionFilter(PlayerPosition? pos) {
    _marketPositionFilter = pos;
    notifyListeners();
  }

  void setMarketLeagueFilter(String? leagueId) {
    _marketLeagueFilter = leagueId;
    notifyListeners();
  }

  void setMarketSortMode(MarketSortMode mode) {
    _marketSortMode = mode;
    notifyListeners();
  }

  void setMarketSearchQuery(String query) {
    _marketSearchQuery = query;
    notifyListeners();
  }

  void setSelectedLeagueId(String id) {
    _selectedLeagueId = id;
    notifyListeners();
  }

  bool isMatchFavorite(String id) => _favoriteMatchIds.contains(id);
  bool isPlayerFavorite(String id) => _favoritePlayerIds.contains(id);
  bool isClubFavorite(String id) => _favoriteClubIds.contains(id);

  void toggleFavoriteMatch(String id) {
    if (!_favoriteMatchIds.remove(id)) {
      _favoriteMatchIds.add(id);
    }
    notifyListeners();
  }

  void toggleFavoritePlayer(String id) {
    if (!_favoritePlayerIds.remove(id)) {
      _favoritePlayerIds.add(id);
    }
    notifyListeners();
  }

  void toggleFavoriteClub(String id) {
    if (!_favoriteClubIds.remove(id)) {
      _favoriteClubIds.add(id);
    }
    notifyListeners();
  }

  void addTransferSimulation({
    required String playerId,
    required String toClubId,
    required double feeMillions,
    required TransferStatus status,
    required int probabilityPercent,
  }) {
    final player = playerById(playerId);
    if (player == null) return;
    final toClub = clubById(toClubId);
    final deal = TransferDeal(
      id: 'sim_${DateTime.now().millisecondsSinceEpoch}',
      playerId: player.id,
      fromClubId: player.clubId,
      toClubId: toClubId,
      status: status,
      feeMillions: status == TransferStatus.freeAgent ? 0 : feeMillions,
      feeLabel: status == TransferStatus.freeAgent
          ? 'Livre'
          : status == TransferStatus.loan
              ? 'Empréstimo (€ ${feeMillions.toStringAsFixed(0)}M)'
              : '€ ${feeMillions.toStringAsFixed(feeMillions % 1 == 0 ? 0 : 1)}M',
      dateLabel: 'Agora',
      windowLabel: 'Simulação do Usuário',
      probabilityPercent:
          status == TransferStatus.confirmed ? 100 : probabilityPercent,
      source: 'Central Xandão Score',
      headline:
          '${player.name} ligado ao ${toClub.name} em negociação registrada na central de mercado.',
      contractYears: 4,
    );
    _repository.addCustomTransfer(deal);
    notifyListeners();
  }

  void advanceLiveClock() {
    _repository.tickLiveMatches();
    notifyListeners();
  }
}
