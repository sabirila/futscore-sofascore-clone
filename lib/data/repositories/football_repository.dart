import 'package:sofascore_clone/data/services/football_api_service.dart';
import 'package:sofascore_clone/data/services/mock_football_data.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';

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
  List<TransferNewsItem> _liveNews = const [];
  bool _hasRemoteMatches = false;

  bool get hasRemoteMatches => _hasRemoteMatches;

  List<League> getLeagues() => List.unmodifiable(_leagues.values);

  League getLeagueById(String id) => _leagues[id] ?? _leagues.values.first;

  List<Club> getClubs() => List.unmodifiable(_clubs.values);

  Club getClubById(String id) => _clubs[id] ?? _clubs.values.first;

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

  List<TransferNewsItem> getLiveNews() => List.unmodifiable(_liveNews);

  List<StandingRow> getStandingsForLeague(String leagueId) =>
      List.unmodifiable(_standingsByLeague[leagueId] ?? const []);

  void addCustomTransfer(TransferDeal deal) {
    _transfers.insert(0, deal);
  }

  /// Syncs REAL current-day matches, standings, and PT-BR football/transfer
  /// news from the selected API. Replaces mock matches when online so data is
  /// 100% up-to-date for the requested date, while preserving archived matches
  /// so Favorites and open MatchDetail screens never break.
  Future<String> syncFromApi({
    required ApiProviderMode mode,
    DateTime? targetDate,
    bool includeStandingsAndNews = true,
    String? apiFootballKey,
  }) async {
    if (mode == ApiProviderMode.offlineOnly) {
      _hasRemoteMatches = false;
      _matches
        ..clear()
        ..addAll(MockFootballData.matches);
      return 'Modo offline ativo (base local)';
    }

    final FootballApiPayload payload = switch (mode) {
      ApiProviderMode.espnPublic => await _apiService.fetchFromEspnPublic(
          targetDate: targetDate,
          includeStandingsAndNews: includeStandingsAndNews,
        ),
      ApiProviderMode.apiFootballV3 =>
        await _apiService.fetchFromApiFootballV3(apiFootballKey ?? ''),
      ApiProviderMode.offlineOnly => FootballApiPayload(
          leagues: const [],
          clubs: const [],
          matches: const [],
          standingsByLeague: const {},
          news: const [],
          providerLabel: 'Offline',
          syncedDate: DateTime.now(),
        ),
    };

    for (final league in payload.leagues) {
      _leagues[league.id] = league;
    }

    for (final club in payload.clubs) {
      _clubs[club.id] = club;
    }

    if (payload.matches.isNotEmpty || mode == ApiProviderMode.espnPublic) {
      _hasRemoteMatches = true;
      for (final m in payload.matches) {
        _matchArchive[m.id] = m;
      }
      _matches
        ..clear()
        ..addAll(payload.matches);
    }

    for (final entry in payload.standingsByLeague.entries) {
      if (entry.value.isNotEmpty) {
        _standingsByLeague[entry.key] = entry.value;
      }
    }

    if (payload.news.isNotEmpty) {
      _liveNews = payload.news;
    }

    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    return '${payload.providerLabel} ($hh:$mm): ${payload.matches.length} jogos reais • ${_liveNews.length} notícias';
  }

  /// Loads live match events, boxscore statistics, and starting 11 lineups
  /// on demand from ESPN's unified summary endpoint.
  Future<bool> loadMatchSummary(String matchId) async {
    if (!matchId.startsWith('espn_')) return false;
    final idx = _matches.indexWhere((m) => m.id == matchId);
    final existing = idx != -1 ? _matches[idx] : _matchArchive[matchId];
    if (existing == null) return false;

    final summary = await _apiService.fetchEspnMatchSummary(matchId);
    if (summary == null) return false;

    final updated = FootballMatch(
      id: existing.id,
      leagueId: existing.leagueId,
      roundLabel: existing.roundLabel,
      dayOffset: existing.dayOffset,
      kickoffTime: existing.kickoffTime,
      status: existing.status,
      minute: existing.minute,
      homeClubId: existing.homeClubId,
      awayClubId: existing.awayClubId,
      homeScore: existing.homeScore,
      awayScore: existing.awayScore,
      stadium: existing.stadium,
      referee: existing.referee,
      homeFormation: summary.homeFormation,
      awayFormation: summary.awayFormation,
      momentum: existing.momentum,
      events: summary.events.isNotEmpty ? summary.events : existing.events,
      stats: summary.stats.isNotEmpty ? summary.stats : existing.stats,
      homeLineup: summary.homeLineup.isNotEmpty
          ? summary.homeLineup
          : existing.homeLineup,
      awayLineup: summary.awayLineup.isNotEmpty
          ? summary.awayLineup
          : existing.awayLineup,
      h2hSummary: existing.h2hSummary,
      mvpPlayerId: existing.mvpPlayerId,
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

  /// Advances live matches by 1 minute for interactive live-score simulation.
  void tickLiveMatches() {
    for (var i = 0; i < _matches.length; i++) {
      final m = _matches[i];
      if (m.status == MatchStatus.live && m.minute < 90) {
        final nextMinute = m.minute + 1;
        _matches[i] = FootballMatch(
          id: m.id,
          leagueId: m.leagueId,
          roundLabel: m.roundLabel,
          dayOffset: m.dayOffset,
          kickoffTime: m.kickoffTime,
          status: nextMinute >= 90 ? MatchStatus.finished : MatchStatus.live,
          minute: nextMinute,
          homeClubId: m.homeClubId,
          awayClubId: m.awayClubId,
          homeScore: m.homeScore,
          awayScore: m.awayScore,
          stadium: m.stadium,
          referee: m.referee,
          homeFormation: m.homeFormation,
          awayFormation: m.awayFormation,
          momentum: m.momentum,
          events: m.events,
          stats: m.stats,
          homeLineup: m.homeLineup,
          awayLineup: m.awayLineup,
          h2hSummary: m.h2hSummary,
          mvpPlayerId: m.mvpPlayerId,
        );
      }
    }
  }
}
