import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/data/repositories/football_repository.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';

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

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  bool _isApiConnected = false;
  bool get isApiConnected => _isApiConnected;

  String _apiStatusMessage = 'ESPN API Pública pronta para sincronizar';
  String get apiStatusMessage => _apiStatusMessage;

  // Matches state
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
  String _selectedLeagueId = 'bra';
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
  List<TransferNewsItem> get liveNews => _repository.getLiveNews();

  Club clubById(String id) => _repository.getClubById(id);
  League leagueById(String id) => _repository.getLeagueById(id);
  Player? playerById(String id) => _repository.getPlayerById(id);
  List<StandingRow> standingsFor(String leagueId) =>
      _repository.getStandingsForLeague(leagueId);

  int get liveMatchesCount =>
      _repository.getMatches().where((m) => m.isLive).length;

  List<FootballMatch> get filteredMatches {
    final q = _matchSearchQuery.trim().toLowerCase();
    return _repository.getMatches().where((m) {
      if (_onlyLiveMatches && !m.isLive) return false;
      if (!_onlyLiveMatches && q.isEmpty && m.dayOffset != _selectedDayOffset) {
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
    notifyListeners();
  }

  void setApiFootballKey(String key) {
    _apiFootballKey = key.trim();
    notifyListeners();
  }

  Future<void> syncFromApi() async {
    if (_isSyncing) return;
    _isSyncing = true;
    _apiStatusMessage = 'Sincronizando dados reais de futebol...';
    notifyListeners();

    try {
      final result = await _repository.syncFromApi(
        mode: _apiProviderMode,
        apiFootballKey: _apiFootballKey,
      );
      _isApiConnected = _apiProviderMode != ApiProviderMode.offlineOnly;
      _apiStatusMessage = result;
    } catch (e) {
      _isApiConnected = false;
      _apiStatusMessage = 'Offline (fallback local): ${e.toString().replaceFirst('Exception: ', '')}';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  // Navigation & filter commands
  void setTab(int index) {
    if (_selectedTabIndex == index) return;
    _selectedTabIndex = index;
    notifyListeners();
  }

  void setDayOffset(int offset) {
    _selectedDayOffset = offset;
    _onlyLiveMatches = false;
    notifyListeners();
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
