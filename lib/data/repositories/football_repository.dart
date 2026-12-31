import 'package:sofascore_clone/data/services/football_api_service.dart';
import 'package:sofascore_clone/data/services/mock_football_data.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';

class FootballRepository {
  FootballRepository({FootballApiService? apiService})
      : _apiService = apiService ?? FootballApiService(),
        _leagues = List<League>.from(MockFootballData.leagues),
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
  final List<League> _leagues;
  final Map<String, Club> _clubs;
  final Map<String, Player> _players;
  final List<TransferDeal> _transfers;
  final List<FootballMatch> _matches;
  final Map<String, List<StandingRow>> _standingsByLeague;
  List<TransferNewsItem> _liveNews = const [];

  List<League> getLeagues() => List.unmodifiable(_leagues);

  League getLeagueById(String id) =>
      _leagues.firstWhere((league) => league.id == id, orElse: () => _leagues.first);

  List<Club> getClubs() => List.unmodifiable(_clubs.values);

  Club getClubById(String id) => _clubs[id] ?? _clubs.values.first;

  List<Player> getPlayers() => List.unmodifiable(_players.values);

  Player? getPlayerById(String id) => _players[id];

  List<TransferDeal> getTransfers() => List.unmodifiable(_transfers);

  List<FootballMatch> getMatches() => List.unmodifiable(_matches);

  List<TransferNewsItem> getLiveNews() => List.unmodifiable(_liveNews);

  List<StandingRow> getStandingsForLeague(String leagueId) =>
      List.unmodifiable(_standingsByLeague[leagueId] ?? const []);

  void addCustomTransfer(TransferDeal deal) {
    _transfers.insert(0, deal);
  }

  /// Syncs live matches, standings, and breaking football news from the selected
  /// football API, merging seamlessly with the local rich dataset.
  Future<String> syncFromApi({
    required ApiProviderMode mode,
    String? apiFootballKey,
  }) async {
    if (mode == ApiProviderMode.offlineOnly) {
      return 'Modo offline ativo (base local)';
    }

    final FootballApiPayload payload = switch (mode) {
      ApiProviderMode.espnPublic => await _apiService.fetchFromEspnPublic(),
      ApiProviderMode.apiFootballV3 =>
        await _apiService.fetchFromApiFootballV3(apiFootballKey ?? ''),
      ApiProviderMode.offlineOnly => const FootballApiPayload(
          clubs: [],
          matches: [],
          standingsByLeague: {},
          news: [],
          providerLabel: 'Offline',
        ),
    };

    for (final club in payload.clubs) {
      _clubs[club.id] = club;
    }

    // Replace previous remote matches while keeping curated showcase matches
    _matches.removeWhere(
      (m) => m.id.startsWith('espn_') || m.id.startsWith('apif_'),
    );
    _matches.insertAll(0, payload.matches);

    for (final entry in payload.standingsByLeague.entries) {
      if (entry.value.isNotEmpty) {
        _standingsByLeague[entry.key] = entry.value;
      }
    }

    if (payload.news.isNotEmpty) {
      _liveNews = payload.news;
    }

    return '${payload.providerLabel}: ${payload.matches.length} jogos e ${payload.news.length} notícias sincronizados';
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
