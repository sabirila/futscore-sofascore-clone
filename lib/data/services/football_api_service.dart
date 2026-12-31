import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';
import 'package:sofascore_clone/domain/models/market_feed.dart';
import 'package:sofascore_clone/domain/models/market_source.dart';
import 'package:sofascore_clone/domain/services/rss_parser.dart';

class FootballApiPayload {
  const FootballApiPayload({
    required this.leagues,
    required this.clubs,
    required this.matches,
    required this.standingsByLeague,
    required this.providerLabel,
    required this.syncedDate,
  });

  final List<League> leagues;
  final List<Club> clubs;
  final List<FootballMatch> matches;
  final Map<String, List<StandingRow>> standingsByLeague;
  final String providerLabel;
  final DateTime syncedDate;
}

class MatchSummaryData {
  const MatchSummaryData({
    required this.events,
    required this.stats,
    required this.homeFormation,
    required this.awayFormation,
    required this.homeLineup,
    required this.awayLineup,
  });

  final List<MatchEvent> events;
  final List<MatchStatItem> stats;
  final String homeFormation;
  final String awayFormation;
  final List<LineupPlayer> homeLineup;
  final List<LineupPlayer> awayLineup;
}

class GlobalPlayerSearchResult {
  const GlobalPlayerSearchResult({
    required this.id,
    required this.name,
    required this.teamName,
    required this.nationality,
    required this.position,
    required this.signingFee,
    required this.wage,
    required this.dateBorn,
    required this.transferHistory,
  });

  final String id;
  final String name;
  final String teamName;
  final String nationality;
  final String position;
  final String signingFee;
  final String wage;
  final String dateBorn;
  final List<PlayerTransferHistoryItem> transferHistory;
}

class FootballApiService {
  FootballApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const Duration _timeout = Duration(seconds: 10);
  static const Duration _feedTimeout = Duration(seconds: 20);

  /// Free public TheSportsDB v1 test key (updated from '3' to '123').
  static const String _theSportsDbBase =
      'https://www.thesportsdb.com/api/v1/json/123';

  static const Map<String, String> espnLeagueSlugs = {
    'epl': 'eng.1',
    'laliga': 'esp.1',
    'bra': 'bra.1',
    'ucl': 'uefa.champions',
    'seriea': 'ita.1',
    'bundesliga': 'ger.1',
    'ligue1': 'fra.1',
    'primeira': 'por.1',
  };

  static String formatEspnDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y$m$d';
  }

  /// Fetches REAL matches for the exact requested date across ALL leagues
  /// worldwide (in PT-BR) and real league standings from the ESPN public API.
  Future<FootballApiPayload> fetchFromEspnPublic({
    DateTime? targetDate,
    bool includeStandings = true,
  }) async {
    final date = targetDate ?? DateTime.now();
    final dateParam = formatEspnDate(date);
    final now = DateTime.now();
    // UTC evita erro de um dia nas viradas de horário de verão.
    final today = DateTime.utc(now.year, now.month, now.day);
    final targetDay = DateTime.utc(date.year, date.month, date.day);
    final dayOffset = targetDay.difference(today).inDays.clamp(-1, 1);

    final discoveredLeagues = <String, League>{};
    final discoveredClubs = <String, Club>{};
    final fetchedMatches = <FootballMatch>[];
    final fetchedStandings = <String, List<StandingRow>>{};

    // 1. Fetch ALL worldwide soccer matches for the exact date in one request
    final allRes = await _fetchEspnAllScoreboard(dateParam, dayOffset);
    for (final l in allRes.$1) {
      discoveredLeagues[l.id] = l;
    }
    for (final c in allRes.$2) {
      discoveredClubs[c.id] = c;
    }
    fetchedMatches.addAll(allRes.$3);

    if (includeStandings) {
      // 2. Fetch real current standings for top leagues in parallel
      final standingsEntries = [
        const MapEntry('bra', 'bra.1'),
        const MapEntry('epl', 'eng.1'),
        const MapEntry('laliga', 'esp.1'),
        const MapEntry('seriea', 'ita.1'),
        const MapEntry('bundesliga', 'ger.1'),
        const MapEntry('ucl', 'uefa.champions'),
      ];

      final standingsFuture = Future.wait(
        standingsEntries.map(
          (entry) => _fetchEspnStandingsForLeague(entry.key, entry.value),
        ),
      );
      final standingsResults = await standingsFuture;

      for (final res in standingsResults) {
        for (final c in res.$1) {
          discoveredClubs.putIfAbsent(c.id, () => c);
        }
        if (res.$3.isNotEmpty) {
          fetchedStandings[res.$2] = res.$3;
        }
      }
    }

    return FootballApiPayload(
      leagues: discoveredLeagues.values.toList(),
      clubs: discoveredClubs.values.toList(),
      matches: fetchedMatches,
      standingsByLeague: fetchedStandings,
      providerLabel: 'ESPN PT-BR + TheSportsDB',
      syncedDate: date,
    );
  }

  /// Fetches REAL live match details (events, boxscore stats, formations,
  /// and starting 11 lineups) on demand for any ESPN match ID.
  Future<MatchSummaryData?> fetchEspnMatchSummary(String espnEventId) async {
    try {
      final cleanId = espnEventId.replaceFirst('espn_', '');
      final uri = Uri.parse(
        'https://site.api.espn.com/apis/site/v2/sports/soccer/all/summary?event=$cleanId&lang=pt&region=br',
      );
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, Object?>;

      // Determine home team id from boxscore/rosters/header
      String? homeTeamId;
      final header = decoded['header'] as Map<String, Object?>?;
      final headerComps =
          (header?['competitions'] as List<Object?>?) ?? const [];
      if (headerComps.isNotEmpty) {
        final competitors =
            ((headerComps.first as Map<String, Object?>)['competitors']
                as List<Object?>?) ??
            const [];
        for (final raw in competitors) {
          final m = raw as Map<String, Object?>?;
          if (m != null && m['homeAway'] == 'home') {
            homeTeamId = '${(m['team'] as Map<String, Object?>?)?['id'] ?? ''}';
          }
        }
      }

      // 1. Parse real match events (goals, penalties, cards, subs)
      final rawEvents = (decoded['keyEvents'] as List<Object?>?) ?? const [];
      final events = <MatchEvent>[];
      for (final raw in rawEvents) {
        final e = raw as Map<String, Object?>?;
        if (e == null) continue;
        final isGoal = e['scoringPlay'] == true;
        final isYellow = e['yellowCard'] == true;
        final isRed = e['redCard'] == true;
        final typeMap = e['type'] as Map<String, Object?>? ?? const {};
        final typeText = (typeMap['text'] as String? ?? '').trim();
        final isSub = typeText.toLowerCase().contains('substitu');
        if (!isGoal && !isYellow && !isRed && !isSub) continue;

        final clockStr =
            ((e['clock'] as Map<String, Object?>?)?['displayValue'] as String? ??
                    '')
                .replaceAll("'", '');
        final minute = int.tryParse(clockStr.split('+').first) ?? 0;
        final eventTeamId =
            '${(e['team'] as Map<String, Object?>?)?['id'] ?? ''}';
        final isHome = homeTeamId == null || eventTeamId == homeTeamId;

        final participants =
            (e['participants'] as List<Object?>?) ?? const [];
        String playerName = typeText;
        String? detail;
        if (participants.isNotEmpty) {
          final firstAthlete =
              (participants.first as Map<String, Object?>?)?['athlete']
                  as Map<String, Object?>?;
          playerName =
              (firstAthlete?['displayName'] as String?) ?? playerName;
          if (participants.length > 1) {
            final secondAthlete =
                (participants[1] as Map<String, Object?>?)?['athlete']
                    as Map<String, Object?>?;
            final secondName = secondAthlete?['displayName'] as String?;
            if (secondName != null && secondName.isNotEmpty) {
              detail = isGoal
                  ? 'Assistência: $secondName'
                  : isSub
                      ? 'Saiu: $secondName'
                      : secondName;
            }
          }
        }
        detail ??= (e['text'] as String?)?.trim();

        events.add(
          MatchEvent(
            minute: minute,
            isHome: isHome,
            type: isGoal
                ? 'goal'
                : isRed
                    ? 'red'
                    : isYellow
                        ? 'yellow'
                        : 'sub',
            playerName: playerName,
            detail: detail,
          ),
        );
      }

      // 2. Parse real boxscore stats
      final boxscore = decoded['boxscore'] as Map<String, Object?>? ?? const {};
      final boxTeams = (boxscore['teams'] as List<Object?>?) ?? const [];
      final stats = <MatchStatItem>[];
      if (boxTeams.length >= 2) {
        final t0 = boxTeams[0] as Map<String, Object?>;
        final t1 = boxTeams[1] as Map<String, Object?>;
        final t0Id = '${(t0['team'] as Map<String, Object?>?)?['id'] ?? ''}';
        final homeStatsList =
            ((t0Id == homeTeamId ? t0 : t1)['statistics'] as List<Object?>?) ??
            const [];
        final awayStatsList =
            ((t0Id == homeTeamId ? t1 : t0)['statistics'] as List<Object?>?) ??
            const [];

        String? valOf(List<Object?> list, String key) {
          for (final item in list) {
            final m = item as Map<String, Object?>?;
            if (m != null && m['name'] == key) {
              return m['displayValue'] as String?;
            }
          }
          return null;
        }

        const statDefs = [
          ('possessionPct', 'Posse de bola', '%'),
          ('totalShots', 'Finalizações', ''),
          ('shotsOnTarget', 'Finalizações no gol', ''),
          ('wonCorners', 'Escanteios', ''),
          ('foulsCommitted', 'Faltas cometidas', ''),
          ('offsides', 'Impedimentos', ''),
          ('yellowCards', 'Cartões amarelos', ''),
          ('redCards', 'Cartões vermelhos', ''),
        ];

        for (final (key, label, suffix) in statDefs) {
          final hv = valOf(homeStatsList, key);
          final av = valOf(awayStatsList, key);
          if (hv != null && av != null) {
            final hNum = double.tryParse(hv.replaceAll('%', '')) ?? 0;
            final aNum = double.tryParse(av.replaceAll('%', '')) ?? 0;
            stats.add(
              MatchStatItem(
                label: label,
                homeValue: hNum,
                awayValue: aNum,
                homeDisplay: suffix.isEmpty || hv.endsWith(suffix)
                    ? hv
                    : '$hv$suffix',
                awayDisplay: suffix.isEmpty || av.endsWith(suffix)
                    ? av
                    : '$av$suffix',
              ),
            );
          }
        }
      }

      // 3. Parse real starting 11 lineups & formations
      final rosters = (decoded['rosters'] as List<Object?>?) ?? const [];
      var homeFormation = '4-3-3';
      var awayFormation = '4-2-3-1';
      var homeLineup = <LineupPlayer>[];
      var awayLineup = <LineupPlayer>[];

      for (var rIdx = 0; rIdx < rosters.length; rIdx++) {
        final rosterObj = rosters[rIdx] as Map<String, Object?>? ?? const {};
        final teamId =
            '${(rosterObj['team'] as Map<String, Object?>?)?['id'] ?? ''}';
        final isHome = homeTeamId != null ? teamId == homeTeamId : rIdx == 0;
        final formation = (rosterObj['formation'] as String?)?.trim();
        final rawPlayers = (rosterObj['roster'] as List<Object?>?) ?? const [];
        final starters = rawPlayers
            .where((p) => (p as Map<String, Object?>?)?['starter'] == true)
            .cast<Map<String, Object?>>()
            .toList();

        final mapped = _layoutStartersOnPitch(starters, isHome: isHome);
        if (isHome) {
          if (formation != null && formation.isNotEmpty) {
            homeFormation = formation;
          }
          homeLineup = mapped;
        } else {
          if (formation != null && formation.isNotEmpty) {
            awayFormation = formation;
          }
          awayLineup = mapped;
        }
      }

      return MatchSummaryData(
        events: events,
        stats: stats,
        homeFormation: homeFormation,
        awayFormation: awayFormation,
        homeLineup: homeLineup,
        awayLineup: awayLineup,
      );
    } catch (_) {
      return null;
    }
  }

  /// Searches ANY real football player worldwide via TheSportsDB free API
  /// (`v1/json/123`) and fetches their real former clubs / transfer history.
  Future<List<GlobalPlayerSearchResult>> searchGlobalPlayers(
    String query,
  ) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    try {
      final uri = Uri.parse(
        '$_theSportsDbBase/searchplayers.php?p=${Uri.encodeQueryComponent(trimmed)}',
      );
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, Object?>;
      final rawPlayers = (decoded['player'] as List<Object?>?) ?? const [];

      final soccerPlayers = rawPlayers
          .where((item) {
            final map = item as Map<String, Object?>?;
            return map != null &&
                (map['strSport'] as String? ?? '').toLowerCase() == 'soccer';
          })
          .cast<Map<String, Object?>>()
          .take(8)
          .toList();

      final results = <GlobalPlayerSearchResult>[];
      for (var i = 0; i < soccerPlayers.length; i++) {
        final p = soccerPlayers[i];
        final id = '${p['idPlayer'] ?? ''}';
        final history = i < 3 && id.isNotEmpty
            ? await _fetchFormerTeams(id)
            : const <PlayerTransferHistoryItem>[];

        results.add(
          GlobalPlayerSearchResult(
            id: id,
            name: (p['strPlayer'] as String? ?? 'Jogador').trim(),
            teamName: (p['strTeam'] as String? ?? 'Sem clube').trim(),
            nationality: (p['strNationality'] as String? ?? 'Internacional').trim(),
            position: (p['strPosition'] as String? ?? 'Jogador').trim(),
            signingFee: (p['strSigning'] as String? ?? '').trim(),
            wage: (p['strWage'] as String? ?? '').trim(),
            dateBorn: (p['dateBorn'] as String? ?? '').trim(),
            transferHistory: history,
          ),
        );
      }
      return results;
    } catch (_) {
      return const [];
    }
  }

  Future<List<PlayerTransferHistoryItem>> _fetchFormerTeams(
    String playerId,
  ) async {
    try {
      final uri = Uri.parse(
        '$_theSportsDbBase/lookupformerteams.php?id=$playerId',
      );
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, Object?>;
      final list = (decoded['formerteams'] as List<Object?>?) ?? const [];
      final items = <PlayerTransferHistoryItem>[];
      for (final raw in list) {
        final m = raw as Map<String, Object?>?;
        if (m == null) continue;
        final joined = (m['strJoined'] as String? ?? '').trim();
        final departed = (m['strDeparted'] as String? ?? '').trim();
        final club = (m['strFormerTeam'] as String? ?? 'Clube').trim();
        final moveType = (m['strMoveType'] as String? ?? 'Permanent').trim();
        final isLoan = moveType.toLowerCase().contains('loan');

        items.add(
          PlayerTransferHistoryItem(
            dateLabel: joined.isEmpty
                ? 'Histórico'
                : departed.isEmpty
                    ? joined
                    : '$joined-$departed',
            fromClubName: club,
            toClubName: isLoan ? 'Empréstimo' : 'Transferência',
            feeLabel: isLoan ? 'Empréstimo' : 'Definitivo',
            marketValueAtTransferMillions: 0,
            type: isLoan ? TransferStatus.loan : TransferStatus.confirmed,
          ),
        );
      }
      return items;
    } catch (_) {
      return const [];
    }
  }

  Future<(List<League>, List<Club>, List<FootballMatch>)>
      _fetchEspnAllScoreboard(String dateParam, int dayOffset) async {
    // Falhas de rede são propagadas: antes viravam lista vazia e o app
    // aparecia como "conectado" mesmo sem internet.
    final uri = Uri.parse(
      'https://site.api.espn.com/apis/site/v2/sports/soccer/all/scoreboard?dates=$dateParam&limit=300&lang=pt&region=br',
    );
    final response = await _client.get(uri).timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('ESPN retornou HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, Object?>;
    final events = (decoded['events'] as List<Object?>?) ?? const [];
    final leaguesMap = <String, League>{};
    final clubs = <Club>[];
    final matches = <FootballMatch>[];

    for (final rawEvent in events) {
      try {
        final event = rawEvent as Map<String, Object?>?;
        if (event == null) continue;
        final competitions = (event['competitions'] as List<Object?>?) ?? const [];
        if (competitions.isEmpty) continue;
        final comp = competitions.first as Map<String, Object?>;
        final competitors = (comp['competitors'] as List<Object?>?) ?? const [];
        if (competitors.length < 2) continue;

        final seasonSlug =
            ((event['season'] as Map<String, Object?>?)?['slug'] as String? ??
                    'internacional')
                .toLowerCase();
        final leagueInfo = _resolveLeague(
          '${event['uid'] ?? ''}',
          seasonSlug,
        );
        leaguesMap[leagueInfo.id] = leagueInfo;

        final homeComp = competitors.firstWhere(
          (c) => (c as Map<String, Object?>)['homeAway'] == 'home',
          orElse: () => competitors.first,
        ) as Map<String, Object?>;
        final awayComp = competitors.firstWhere(
          (c) => (c as Map<String, Object?>)['homeAway'] == 'away',
          orElse: () => competitors.last,
        ) as Map<String, Object?>;

        final homeClub = _parseEspnClub(
          homeComp['team'] as Map<String, Object?>? ?? const {},
          leagueInfo.id,
        );
        final awayClub = _parseEspnClub(
          awayComp['team'] as Map<String, Object?>? ?? const {},
          leagueInfo.id,
        );
        clubs
          ..add(homeClub)
          ..add(awayClub);

        final statusMap = event['status'] as Map<String, Object?>? ?? const {};
        final statusType = statusMap['type'] as Map<String, Object?>? ?? const {};
        final state = (statusType['state'] as String? ?? 'pre').toLowerCase();
        final detail = (statusType['detail'] as String? ??
                statusType['shortDetail'] as String? ??
                '')
            .trim();
        final displayClock = (statusMap['displayClock'] as String? ?? '')
            .replaceAll("'", '');
        final parsedMin =
            int.tryParse(displayClock.split('+').first) ??
            ((statusMap['clock'] as num?)?.toInt() ?? 0) ~/ 60;

        final statusName = (statusType['name'] as String? ?? '').toUpperCase();
        // Adiados e cancelados chegam como "post", mas não têm resultado.
        final notPlayed = RegExp('POSTPONED|CANCEL').hasMatch(statusName);

        final matchStatus = switch (state) {
          'in' => statusName == 'STATUS_HALFTIME' ||
                  const {'HT', 'INT', 'INTERVALO'}
                      .contains(detail.toUpperCase())
              ? MatchStatus.halftime
              : MatchStatus.live,
          'post' when notPlayed => MatchStatus.upcoming,
          'post' => MatchStatus.finished,
          _ => MatchStatus.upcoming,
        };

        final venueMap = comp['venue'] as Map<String, Object?>? ?? const {};
        final stadium = venueMap['fullName'] as String? ?? 'Estádio Oficial';
        final dateIso = event['date'] as String? ?? '';
        final kickoff = _formatIsoTime(dateIso);

        final homeScore = int.tryParse('${homeComp['score'] ?? 0}') ?? 0;
        final awayScore = int.tryParse('${awayComp['score'] ?? 0}') ?? 0;

        final parsedStats = _parseEspnStats(homeComp, awayComp);

        matches.add(
          FootballMatch(
            id: 'espn_${event['id']}',
            leagueId: leagueInfo.id,
            roundLabel: detail.isNotEmpty
                ? '${leagueInfo.name} • $detail'
                : leagueInfo.name,
            dayOffset: dayOffset,
            kickoffTime: kickoff,
            status: matchStatus,
            minute: matchStatus == MatchStatus.live
                ? parsedMin.clamp(1, 130)
                : (matchStatus == MatchStatus.finished ? 90 : 0),
            homeClubId: homeClub.id,
            awayClubId: awayClub.id,
            homeScore: homeScore,
            awayScore: awayScore,
            stadium: stadium,
            referee: 'Arbitragem oficial',
            homeFormation: '4-3-3',
            awayFormation: '4-2-3-1',
            // A ESPN não informa pressão de ataque; não inventamos a curva.
            momentum: const [],
            events: const [],
            stats: parsedStats,
            homeLineup: const [],
            awayLineup: const [],
            h2hSummary: [
              'Partida real sincronizada via ESPN Soccer API PT-BR ($dateParam)',
              if (detail.isNotEmpty) 'Status oficial: $detail',
            ],
          ),
        );
      } catch (_) {
        // Um evento fora do formato não pode derrubar os demais.
        continue;
      }
    }

    return (leaguesMap.values.toList(), clubs, matches);
  }

  Future<(List<Club>, String, List<StandingRow>)> _fetchEspnStandingsForLeague(
    String leagueId,
    String slug,
  ) async {
    try {
      final uri = Uri.parse(
        'https://site.api.espn.com/apis/v2/sports/soccer/$slug/standings?lang=pt&region=br',
      );
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode != 200) {
        return (const <Club>[], leagueId, const <StandingRow>[]);
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, Object?>;
      final children = (decoded['children'] as List<Object?>?) ?? const [];
      if (children.isEmpty) {
        return (const <Club>[], leagueId, const <StandingRow>[]);
      }

      final standingsObj =
          (children.first as Map<String, Object?>)['standings']
              as Map<String, Object?>? ??
          const {};
      final entries = (standingsObj['entries'] as List<Object?>?) ?? const [];
      final clubs = <Club>[];
      final rows = <StandingRow>[];

      for (var i = 0; i < entries.length; i++) {
        final entry = entries[i] as Map<String, Object?>;
        final teamMap = entry['team'] as Map<String, Object?>? ?? const {};
        final club = _parseEspnClub(teamMap, leagueId);
        clubs.add(club);

        final statsList = (entry['stats'] as List<Object?>?) ?? const [];
        int statVal(String name, [int fallback = 0]) {
          for (final item in statsList) {
            final map = item as Map<String, Object?>?;
            if (map != null && map['name'] == name) {
              return (map['value'] as num?)?.toInt() ?? fallback;
            }
          }
          return fallback;
        }

        final played = statVal('gamesPlayed');
        final won = statVal('wins');
        final drawn = statVal('ties');
        final lost = statVal('losses');
        final gf = statVal('pointsFor');
        final ga = statVal('pointsAgainst');
        final rank = statVal('rank', i + 1);

        rows.add(
          StandingRow(
            position: rank > 0 ? rank : i + 1,
            clubId: club.id,
            played: played,
            won: won,
            drawn: drawn,
            lost: lost,
            goalsFor: gf,
            goalsAgainst: ga,
            // A tabela da ESPN não traz a sequência de resultados.
            form: const [],
          ),
        );
      }

      rows.sort((a, b) => a.position.compareTo(b.position));
      return (clubs, leagueId, rows);
    } catch (_) {
      return (const <Club>[], leagueId, const <StandingRow>[]);
    }
  }

  static const marketValuesUrl =
      'https://raw.githubusercontent.com/sabirila/futscore-sofascore-clone/main/data/valores.json';

  /// Base de valores de mercado conferidos, mantida no repositório do app.
  Future<String> fetchMarketValuesJson() async {
    final response = await _client
        .get(Uri.parse(marketValuesUrl))
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('Base de valores indisponível');
    }
    return utf8.decode(response.bodyBytes);
  }

  final Map<String, String> _feedEtags = {};

  /// Notícias do mercado de uma fonte (ESPN, ge.globo, Gazeta, Trivela).
  ///
  /// Lança erro somente se nenhum endereço da fonte responder.
  Future<List<MarketFeedItem>> fetchMarketSource(MarketSource source) async {
    var results = await Future.wait(
      source.urls.map((url) => _fetchMarketUrl(source, url)),
    );
    if (results.every((items) => items == null)) {
      results = await Future.wait(
        source.fallbackUrls.map((url) => _fetchMarketUrl(source, url)),
      );
    }
    if (results.every((items) => items == null)) {
      throw Exception('${source.name} indisponível');
    }
    return [for (final items in results) ...?items];
  }

  Future<List<MarketFeedItem>?> _fetchMarketUrl(
    MarketSource source,
    String url,
  ) async {
    try {
      final isRss = source.format == MarketSourceFormat.rss;
      final etag = _feedEtags[url];
      final response = await _client.get(
        Uri.parse(url),
        headers: {
          if (isRss) 'Accept': 'application/rss+xml, application/xml, text/xml',
          if (isRss) 'User-Agent': 'XandaoScore/1.0 (leitor de RSS)',
          // Evita baixar de novo um feed que não mudou.
          'If-None-Match': ?etag,
        },
      ).timeout(_feedTimeout);
      if (response.statusCode == 304) return const [];
      if (response.statusCode != 200) return null;

      final List<MarketFeedItem> items;
      if (isRss) {
        final parsed = parseRss(decodeFeedBytes(response.bodyBytes));
        if (parsed == null) return null;
        items = [
          for (final item in parsed) ?MarketFeedItem.fromRss(item, source),
        ];
      } else {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        final articles = decoded is Map ? decoded['articles'] : null;
        if (articles is! List) return null;
        items = [
          for (final raw in articles) ?MarketFeedItem.fromEspnArticle(raw),
        ];
      }
      final newEtag = response.headers['etag'];
      if (newEtag != null) _feedEtags[url] = newEtag;
      return items;
    } catch (_) {
      return null;
    }
  }

  /// Optional provider: API-Football v3 (https://v3.football.api-sports.io)
  Future<FootballApiPayload> fetchFromApiFootballV3(String apiKey) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) {
      throw Exception('Informe uma chave válida da API-Football v3.');
    }

    final headers = {'x-apisports-key': cleanKey};
    final fixturesUri = Uri.parse(
      'https://v3.football.api-sports.io/fixtures?live=all',
    );
    final response = await _client
        .get(fixturesUri, headers: headers)
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception(
        'API-Football retornou HTTP ${response.statusCode}. Verifique sua chave.',
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, Object?>;
    final errors = decoded['errors'];
    if (errors is Map && errors.isNotEmpty) {
      throw Exception('API-Football: ${errors.values.first}');
    }

    final list = (decoded['response'] as List<Object?>?) ?? const [];
    final leagues = <String, League>{};
    final clubs = <Club>[];
    final matches = <FootballMatch>[];

    for (final raw in list) {
      final item = raw as Map<String, Object?>?;
      if (item == null) continue;
      final fixture = item['fixture'] as Map<String, Object?>? ?? const {};
      final teams = item['teams'] as Map<String, Object?>? ?? const {};
      final goals = item['goals'] as Map<String, Object?>? ?? const {};
      final league = item['league'] as Map<String, Object?>? ?? const {};
      final statusObj = fixture['status'] as Map<String, Object?>? ?? const {};

      final homeMap = teams['home'] as Map<String, Object?>? ?? const {};
      final awayMap = teams['away'] as Map<String, Object?>? ?? const {};
      final apiLeagueId = (league['id'] as num?)?.toInt();
      // Ligas fora do mapa mantêm o próprio nome (antes viravam "Champions").
      final leagueId =
          _mapApiFootballLeagueId(apiLeagueId) ?? 'apif_league_$apiLeagueId';
      if (leagueId.startsWith('apif_')) {
        leagues[leagueId] = League(
          id: leagueId,
          name: league['name'] as String? ?? 'Futebol Internacional',
          country: league['country'] as String? ?? 'Mundo',
          flag: '⚽',
          accentColor: const Color(0xFF374DF5),
          season: '${league['season'] ?? ''}',
        );
      }

      final homeClub = Club(
        id: 'apif_${homeMap['id']}',
        name: homeMap['name'] as String? ?? 'Mandante',
        shortName: _abbrev(homeMap['name'] as String? ?? 'MAN'),
        leagueId: leagueId,
        country: league['country'] as String? ?? 'Internacional',
        primaryColor: const Color(0xFF374DF5),
        secondaryColor: const Color(0xFFFFFFFF),
        squadValueMillions: 0,
      );
      final awayClub = Club(
        id: 'apif_${awayMap['id']}',
        name: awayMap['name'] as String? ?? 'Visitante',
        shortName: _abbrev(awayMap['name'] as String? ?? 'VIS'),
        leagueId: leagueId,
        country: league['country'] as String? ?? 'Internacional',
        primaryColor: const Color(0xFF00C853),
        secondaryColor: const Color(0xFFFFFFFF),
        squadValueMillions: 0,
      );
      clubs
        ..add(homeClub)
        ..add(awayClub);

      final elapsed = (statusObj['elapsed'] as num?)?.toInt() ?? 1;
      final shortStatus = statusObj['short'] as String? ?? '1H';

      matches.add(
        FootballMatch(
          id: 'apif_${fixture['id']}',
          leagueId: leagueId,
          roundLabel: '${league['name'] ?? 'Ao Vivo'} • API-Football v3',
          dayOffset: 0,
          kickoffTime: 'LIVE',
          status: shortStatus == 'HT' ? MatchStatus.halftime : MatchStatus.live,
          minute: elapsed,
          homeClubId: homeClub.id,
          awayClubId: awayClub.id,
          homeScore: (goals['home'] as num?)?.toInt() ?? 0,
          awayScore: (goals['away'] as num?)?.toInt() ?? 0,
          stadium:
              (fixture['venue'] as Map<String, Object?>?)?['name'] as String? ??
              'Estádio',
          referee: fixture['referee'] as String? ?? 'Arbitragem oficial',
          homeFormation: '4-3-3',
          awayFormation: '4-2-3-1',
          momentum: const [],
          events: const [],
          stats: const [],
          homeLineup: const [],
          awayLineup: const [],
          h2hSummary: const ['Dados ao vivo via API-Football v3 (api-sports.io)'],
        ),
      );
    }

    return FootballApiPayload(
      leagues: leagues.values.toList(),
      clubs: clubs,
      matches: matches,
      standingsByLeague: const {},
      providerLabel: 'API-Football v3',
      syncedDate: DateTime.now(),
    );
  }

  List<LineupPlayer> _layoutStartersOnPitch(
    List<Map<String, Object?>> starters, {
    required bool isHome,
  }) {
    if (starters.isEmpty) return const [];

    // Sort by formationPlace (1=GK, 2..5=DEF, 6..9=MID, 10..11=FWD)
    starters.sort((a, b) {
      final pa = int.tryParse('${a['formationPlace'] ?? 99}') ?? 99;
      final pb = int.tryParse('${b['formationPlace'] ?? 99}') ?? 99;
      return pa.compareTo(pb);
    });

    final rows = <List<Map<String, Object?>>>[
      starters.take(1).toList(), // GK
      starters.skip(1).take(4).toList(), // DEF
      starters.skip(5).take(3).toList(), // MID
      starters.skip(8).take(3).toList(), // FWD
    ];

    final yHome = [0.08, 0.21, 0.33, 0.44];
    final yAway = [0.92, 0.82, 0.70, 0.58];
    final result = <LineupPlayer>[];

    for (var r = 0; r < rows.length; r++) {
      final row = rows[r];
      if (row.isEmpty) continue;
      final y = isHome ? yHome[r] : yAway[r];
      for (var c = 0; c < row.length; c++) {
        final p = row[c];
        final athlete = p['athlete'] as Map<String, Object?>? ?? const {};
        final fullName = (athlete['shortName'] as String? ??
                athlete['displayName'] as String? ??
                'Jogador')
            .trim();
        final jersey = int.tryParse('${p['jersey'] ?? 0}') ?? (c + 1);
        final x = (c + 1) / (row.length + 1);

        result.add(
          LineupPlayer(
            name: fullName,
            shirtNumber: jersey,
            rating: 0,
            x: x,
            y: y,
          ),
        );
      }
    }
    return result;
  }

  /// IDs de liga da ESPN, presentes no `uid` do evento (`s:600~l:775~e:...`).
  /// O slug da temporada não basta: na Champions ele vem só "league-phase".
  static const Map<String, String> _espnLeagueIds = {
    '700': 'premier-league-eng',
    '740': 'laliga',
    '630': 'brasileiro-serie-a',
    '775': 'uefa-champions',
  };

  League _resolveLeague(String uid, String seasonSlug) {
    final leagueId = RegExp(r'l:(\d+)').firstMatch(uid)?.group(1);
    final slug = _espnLeagueIds[leagueId] ?? seasonSlug;
    if (slug == 'premier-league-eng' || slug.contains('english-premier-league')) {
      return const League(
        id: 'epl',
        name: 'Premier League',
        country: 'Inglaterra',
        flag: '🏴󠁧󠁢󠁥󠁮󠁧󠁿',
        accentColor: Color(0xFF9333EA),
        season: '2026/27',
      );
    }
    if (slug.endsWith('laliga') || slug.endsWith('spanish-primera-division')) {
      return const League(
        id: 'laliga',
        name: 'LaLiga EA Sports',
        country: 'Espanha',
        flag: '🇪🇸',
        accentColor: Color(0xFFEF4444),
        season: '2026/27',
      );
    }
    if (slug.contains('brasileiro-serie-a')) {
      return const League(
        id: 'bra',
        name: 'Brasileirão Betano',
        country: 'Brasil',
        flag: '🇧🇷',
        accentColor: Color(0xFF00C853),
        season: '2026',
      );
    }
    if (slug.contains('italian-serie-a')) {
      return const League(
        id: 'seriea',
        name: 'Serie A Enilive',
        country: 'Itália',
        flag: '🇮🇹',
        accentColor: Color(0xFF0EA5E9),
        season: '2026/27',
      );
    }
    if (slug.contains('german-bundesliga')) {
      return const League(
        id: 'bundesliga',
        name: 'Bundesliga',
        country: 'Alemanha',
        flag: '🇩🇪',
        accentColor: Color(0xFFDC2626),
        season: '2026/27',
      );
    }
    if (slug.contains('portuguese-primeira-liga') ||
        slug.contains('portuguese-liga')) {
      return const League(
        id: 'primeira',
        name: 'Liga Portugal',
        country: 'Portugal',
        flag: '🇵🇹',
        accentColor: Color(0xFF16A34A),
        season: '2026/27',
      );
    }
    if (slug.contains('uefa-champions')) {
      return const League(
        id: 'ucl',
        name: 'UEFA Champions League',
        country: 'Europa',
        flag: '🇪🇺',
        accentColor: Color(0xFF374DF5),
        season: '2026/27',
      );
    }
    if (slug.contains('friendly')) {
      return const League(
        id: 'friendlies',
        name: 'Amistosos de Clubes',
        country: 'Internacional',
        flag: '🌍',
        accentColor: Color(0xFF38BDF8),
        season: '2026/27',
      );
    }
    final cleanId = leagueId == null
        ? slug.replaceAll(RegExp(r'[^a-z0-9]'), '_')
        : 'espn_league_$leagueId';
    final prettyName = slug
        .replaceAll(RegExp(r'^\d{4}(-\d{2})?-'), '')
        .replaceAll('-', ' ')
        .trim();
    return League(
      id: cleanId.isEmpty ? 'world' : cleanId,
      // Sem o ano, o slug é só a fase ("league-phase"), não a competição.
      name: prettyName.isEmpty || !RegExp(r'^\d{4}').hasMatch(slug)
          ? 'Futebol Internacional'
          : prettyName[0].toUpperCase() + prettyName.substring(1),
      country: 'Mundo',
      flag: '⚽',
      accentColor: const Color(0xFF374DF5),
      season: '2026/27',
    );
  }

  Club _parseEspnClub(Map<String, Object?> team, String leagueId) {
    final id = 'espn_team_${team['id'] ?? team['abbreviation'] ?? 'unk'}';
    final name =
        (team['displayName'] as String? ?? team['name'] as String? ?? 'Clube')
            .trim();
    final abbr =
        (team['abbreviation'] as String? ?? _abbrev(name)).toUpperCase();
    final colorHex = team['color'] as String?;
    final altHex = team['alternateColor'] as String?;

    return Club(
      id: id,
      name: name,
      shortName: abbr.length > 3 ? abbr.substring(0, 3) : abbr,
      leagueId: leagueId,
      country: leagueId == 'bra' ? 'Brasil' : 'Internacional',
      primaryColor: _parseHexColor(colorHex, const Color(0xFF2563EB)),
      secondaryColor: _parseHexColor(altHex, const Color(0xFFE2E8F0)),
      squadValueMillions: 0,
      logoUrl: _espnLogo(team),
    );
  }

  /// O placar traz `logo`; a tabela traz `logos[0].href`.
  static String? _espnLogo(Map<String, Object?> team) {
    final logo = team['logo'];
    if (logo is String && logo.isNotEmpty) return logo;
    final logos = team['logos'];
    if (logos is List && logos.isNotEmpty) {
      final first = logos.first;
      final href = first is Map ? first['href'] : null;
      if (href is String && href.isNotEmpty) return href;
    }
    return null;
  }

  List<MatchStatItem> _parseEspnStats(
    Map<String, Object?> homeComp,
    Map<String, Object?> awayComp,
  ) {
    final hStats = (homeComp['statistics'] as List<Object?>?) ?? const [];
    final aStats = (awayComp['statistics'] as List<Object?>?) ?? const [];
    if (hStats.isEmpty || aStats.isEmpty) {
      return const [];
    }

    String? findStat(List<Object?> list, String name) {
      for (final item in list) {
        final m = item as Map<String, Object?>?;
        if (m != null && m['name'] == name) {
          return m['displayValue'] as String?;
        }
      }
      return null;
    }

    final result = <MatchStatItem>[];
    const pairs = [
      ('possessionPct', 'Posse de bola', '%'),
      ('totalShots', 'Finalizações', ''),
      ('shotsOnTarget', 'No gol', ''),
      ('wonCorners', 'Escanteios', ''),
    ];

    for (final (key, label, suffix) in pairs) {
      final hv = findStat(hStats, key);
      final av = findStat(aStats, key);
      if (hv != null && av != null) {
        final hNum = double.tryParse(hv.replaceAll('%', '')) ?? 0;
        final aNum = double.tryParse(av.replaceAll('%', '')) ?? 0;
        result.add(
          MatchStatItem(
            label: label,
            homeValue: hNum,
            awayValue: aNum,
            homeDisplay: suffix.isEmpty ? hv : '$hv$suffix',
            awayDisplay: suffix.isEmpty ? av : '$av$suffix',
          ),
        );
      }
    }
    return result;
  }

  Color _parseHexColor(String? hex, Color fallback) {
    if (hex == null || hex.isEmpty) return fallback;
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length != 6) return fallback;
    final parsed = int.tryParse('FF$clean', radix: 16);
    return parsed == null ? fallback : Color(parsed);
  }

  String _formatIsoTime(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '20:00';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String? _mapApiFootballLeagueId(int? apiLeagueId) => switch (apiLeagueId) {
    71 => 'bra',
    39 => 'epl',
    140 => 'laliga',
    2 => 'ucl',
    135 => 'seriea',
    78 => 'bundesliga',
    _ => null,
  };

  String _abbrev(String name) {
    final clean = name.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
    if (clean.length >= 3) return clean.substring(0, 3);
    return clean.padRight(3, 'X');
  }
}
