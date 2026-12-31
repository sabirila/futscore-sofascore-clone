import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';

class FootballApiPayload {
  const FootballApiPayload({
    required this.clubs,
    required this.matches,
    required this.standingsByLeague,
    required this.news,
    required this.providerLabel,
    this.extraTransfers = const [],
  });

  final List<Club> clubs;
  final List<FootballMatch> matches;
  final Map<String, List<StandingRow>> standingsByLeague;
  final List<TransferNewsItem> news;
  final List<TransferDeal> extraTransfers;
  final String providerLabel;
}

class FootballApiService {
  FootballApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const Duration _timeout = Duration(seconds: 8);

  /// Maps internal league IDs to ESPN public soccer API slugs.
  static const Map<String, String> espnLeagueSlugs = {
    'epl': 'eng.1',
    'laliga': 'esp.1',
    'bra': 'bra.1',
    'ucl': 'uefa.champions',
    'seriea': 'ita.1',
    'bundesliga': 'ger.1',
  };

  /// Fetches live/recent matches, standings, and transfer/football news from
  /// ESPN's public Soccer API (no API key required).
  Future<FootballApiPayload> fetchFromEspnPublic() async {
    final discoveredClubs = <String, Club>{};
    final fetchedMatches = <FootballMatch>[];
    final fetchedStandings = <String, List<StandingRow>>{};

    // Fetch scoreboards for primary leagues in parallel
    final scoreboardEntries = [
      const MapEntry('epl', 'eng.1'),
      const MapEntry('laliga', 'esp.1'),
      const MapEntry('bra', 'bra.1'),
      const MapEntry('seriea', 'ita.1'),
    ];

    final scoreboardResults = await Future.wait(
      scoreboardEntries.map(
        (entry) => _fetchEspnScoreboardForLeague(entry.key, entry.value),
      ),
    );

    for (final res in scoreboardResults) {
      for (final c in res.$1) {
        discoveredClubs[c.id] = c;
      }
      fetchedMatches.addAll(res.$2);
    }

    // Fetch real standings for Premier League, LaLiga, and Brasileirão
    final standingsResults = await Future.wait([
      _fetchEspnStandingsForLeague('epl', 'eng.1'),
      _fetchEspnStandingsForLeague('laliga', 'esp.1'),
      _fetchEspnStandingsForLeague('bra', 'bra.1'),
    ]);

    for (final res in standingsResults) {
      for (final c in res.$1) {
        discoveredClubs.putIfAbsent(c.id, () => c);
      }
      if (res.$3.isNotEmpty) {
        fetchedStandings[res.$2] = res.$3;
      }
    }

    final news = await _fetchEspnTransferNews();

    return FootballApiPayload(
      clubs: discoveredClubs.values.toList(),
      matches: fetchedMatches,
      standingsByLeague: fetchedStandings,
      news: news,
      providerLabel: 'ESPN Soccer API',
    );
  }

  Future<(List<Club>, List<FootballMatch>)> _fetchEspnScoreboardForLeague(
    String leagueId,
    String slug,
  ) async {
    try {
      final uri = Uri.parse(
        'https://site.api.espn.com/apis/site/v2/sports/soccer/$slug/scoreboard',
      );
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode != 200) return (const <Club>[], const <FootballMatch>[]);

      final decoded = jsonDecode(response.body) as Map<String, Object?>;
      final events = (decoded['events'] as List<Object?>?) ?? const [];
      final clubs = <Club>[];
      final matches = <FootballMatch>[];

      for (final rawEvent in events.take(8)) {
        final event = rawEvent as Map<String, Object?>?;
        if (event == null) continue;
        final competitions = (event['competitions'] as List<Object?>?) ?? const [];
        if (competitions.isEmpty) continue;
        final comp = competitions.first as Map<String, Object?>;
        final competitors = (comp['competitors'] as List<Object?>?) ?? const [];
        if (competitors.length < 2) continue;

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
          leagueId,
        );
        final awayClub = _parseEspnClub(
          awayComp['team'] as Map<String, Object?>? ?? const {},
          leagueId,
        );
        clubs
          ..add(homeClub)
          ..add(awayClub);

        final statusMap = event['status'] as Map<String, Object?>? ?? const {};
        final statusType = statusMap['type'] as Map<String, Object?>? ?? const {};
        final state = (statusType['state'] as String? ?? 'pre').toLowerCase();
        final detail = statusType['shortDetail'] as String? ?? '';
        final clockNum = (statusMap['clock'] as num?)?.toInt() ?? 0;

        final matchStatus = switch (state) {
          'in' => detail.toUpperCase().contains('HT')
              ? MatchStatus.halftime
              : MatchStatus.live,
          'post' => MatchStatus.finished,
          _ => MatchStatus.upcoming,
        };

        final venueMap = comp['venue'] as Map<String, Object?>? ?? const {};
        final stadium = venueMap['fullName'] as String? ?? 'Estádio Oficial';
        final dateIso = event['date'] as String? ?? '';
        final kickoff = _formatIsoTime(dateIso);
        final dayOffset = _computeDayOffset(dateIso);

        final homeScore = int.tryParse('${homeComp['score'] ?? 0}') ?? 0;
        final awayScore = int.tryParse('${awayComp['score'] ?? 0}') ?? 0;

        final parsedStats = _parseEspnStats(homeComp, awayComp);

        matches.add(
          FootballMatch(
            id: 'espn_${event['id']}',
            leagueId: leagueId,
            roundLabel: 'Dados ao vivo • ESPN API',
            dayOffset: dayOffset,
            kickoffTime: kickoff,
            status: matchStatus,
            minute: matchStatus == MatchStatus.live
                ? (clockNum > 0 ? (clockNum ~/ 60).clamp(1, 95) : 45)
                : (matchStatus == MatchStatus.finished ? 90 : 0),
            homeClubId: homeClub.id,
            awayClubId: awayClub.id,
            homeScore: homeScore,
            awayScore: awayScore,
            stadium: stadium,
            referee: 'Arbitragem oficial',
            homeFormation: '4-3-3',
            awayFormation: '4-2-3-1',
            momentum: matchStatus == MatchStatus.upcoming
                ? const []
                : const [20, 35, -15, -30, 45, 25, -20, 40, -10, 30, 15, -25],
            events: const [],
            stats: parsedStats,
            homeLineup: const [],
            awayLineup: const [],
            h2hSummary: [
              'Partida sincronizada em tempo real via ESPN Public Soccer API',
              'Status oficial: ${detail.isEmpty ? matchStatus.name : detail}',
            ],
          ),
        );
      }

      return (clubs, matches);
    } catch (_) {
      return (const <Club>[], const <FootballMatch>[]);
    }
  }

  Future<(List<Club>, String, List<StandingRow>)> _fetchEspnStandingsForLeague(
    String leagueId,
    String slug,
  ) async {
    try {
      final uri = Uri.parse(
        'https://site.api.espn.com/apis/v2/sports/soccer/$slug/standings',
      );
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode != 200) {
        return (const <Club>[], leagueId, const <StandingRow>[]);
      }

      final decoded = jsonDecode(response.body) as Map<String, Object?>;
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

      for (var i = 0; i < entries.length && i < 12; i++) {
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
            form: const ['V', 'E', 'V', 'V', 'D'],
          ),
        );
      }

      rows.sort((a, b) => a.position.compareTo(b.position));
      return (clubs, leagueId, rows);
    } catch (_) {
      return (const <Club>[], leagueId, const <StandingRow>[]);
    }
  }

  Future<List<TransferNewsItem>> _fetchEspnTransferNews() async {
    try {
      final uri = Uri.parse(
        'https://site.api.espn.com/apis/site/v2/sports/soccer/all/news?limit=8',
      );
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body) as Map<String, Object?>;
      final articles = (decoded['articles'] as List<Object?>?) ?? const [];
      final items = <TransferNewsItem>[];

      for (final raw in articles) {
        final a = raw as Map<String, Object?>?;
        if (a == null) continue;
        final headline = (a['headline'] as String? ?? '').trim();
        if (headline.isEmpty) continue;
        final description = (a['description'] as String? ?? '').trim();
        final published = (a['published'] as String? ?? '');
        final links = a['links'] as Map<String, Object?>?;
        final webLink = (links?['web'] as Map<String, Object?>?)?['href'] as String?;

        items.add(
          TransferNewsItem(
            headline: headline,
            description: description.isEmpty
                ? 'Atualização ao vivo do mercado e futebol internacional.'
                : description,
            publishedLabel: published.length >= 10
                ? published.substring(0, 10)
                : 'Hoje',
            source: 'ESPN Soccer API',
            linkUrl: webLink,
          ),
        );
      }
      return items;
    } catch (_) {
      return const [];
    }
  }

  /// Optional provider: API-Football v3 (https://v3.football.api-sports.io)
  /// Free tier: 100 requests/day at api-football.com.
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

    final decoded = jsonDecode(response.body) as Map<String, Object?>;
    final errors = decoded['errors'];
    if (errors is Map && errors.isNotEmpty) {
      throw Exception('API-Football: ${errors.values.first}');
    }

    final list = (decoded['response'] as List<Object?>?) ?? const [];
    final clubs = <Club>[];
    final matches = <FootballMatch>[];

    for (final raw in list.take(15)) {
      final item = raw as Map<String, Object?>?;
      if (item == null) continue;
      final fixture = item['fixture'] as Map<String, Object?>? ?? const {};
      final teams = item['teams'] as Map<String, Object?>? ?? const {};
      final goals = item['goals'] as Map<String, Object?>? ?? const {};
      final league = item['league'] as Map<String, Object?>? ?? const {};
      final statusObj = fixture['status'] as Map<String, Object?>? ?? const {};

      final homeMap = teams['home'] as Map<String, Object?>? ?? const {};
      final awayMap = teams['away'] as Map<String, Object?>? ?? const {};
      final leagueId = _mapApiFootballLeagueId((league['id'] as num?)?.toInt());

      final homeClub = Club(
        id: 'apif_${homeMap['id']}',
        name: homeMap['name'] as String? ?? 'Mandante',
        shortName: _abbrev(homeMap['name'] as String? ?? 'MAN'),
        leagueId: leagueId,
        country: league['country'] as String? ?? 'Internacional',
        primaryColor: const Color(0xFF374DF5),
        secondaryColor: const Color(0xFFFFFFFF),
        squadValueMillions: 200,
      );
      final awayClub = Club(
        id: 'apif_${awayMap['id']}',
        name: awayMap['name'] as String? ?? 'Visitante',
        shortName: _abbrev(awayMap['name'] as String? ?? 'VIS'),
        leagueId: leagueId,
        country: league['country'] as String? ?? 'Internacional',
        primaryColor: const Color(0xFF00C853),
        secondaryColor: const Color(0xFFFFFFFF),
        squadValueMillions: 180,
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
          momentum: const [30, 45, -20, 35, -40, 50, 20, -15],
          events: const [],
          stats: const [],
          homeLineup: const [],
          awayLineup: const [],
          h2hSummary: const ['Dados ao vivo via API-Football v3 (api-sports.io)'],
        ),
      );
    }

    return FootballApiPayload(
      clubs: clubs,
      matches: matches,
      standingsByLeague: const {},
      news: const [],
      providerLabel: 'API-Football v3',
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
      country: leagueId == 'bra' ? 'Brasil' : 'Europa',
      primaryColor: _parseHexColor(colorHex, const Color(0xFF2563EB)),
      secondaryColor: _parseHexColor(altHex, const Color(0xFFE2E8F0)),
      squadValueMillions: leagueId == 'bra' ? 145 : 520,
    );
  }

  List<MatchStatItem> _parseEspnStats(
    Map<String, Object?> homeComp,
    Map<String, Object?> awayComp,
  ) {
    final hStats = (homeComp['statistics'] as List<Object?>?) ?? const [];
    final aStats = (awayComp['statistics'] as List<Object?>?) ?? const [];
    if (hStats.isEmpty || aStats.isEmpty) {
      return const [
        MatchStatItem(
          label: 'Posse de bola',
          homeValue: 50,
          awayValue: 50,
          homeDisplay: '50%',
          awayDisplay: '50%',
        ),
      ];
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
    final pairs = [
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

  int _computeDayOffset(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return 0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final matchDay = DateTime(dt.year, dt.month, dt.day);
    final diff = matchDay.difference(today).inDays;
    return diff.clamp(-1, 1);
  }

  String _mapApiFootballLeagueId(int? apiLeagueId) => switch (apiLeagueId) {
    71 => 'bra',
    39 => 'epl',
    140 => 'laliga',
    2 => 'ucl',
    135 => 'seriea',
    78 => 'bundesliga',
    _ => 'ucl',
  };

  String _abbrev(String name) {
    final clean = name.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
    if (clean.length >= 3) return clean.substring(0, 3);
    return clean.padRight(3, 'X');
  }
}
