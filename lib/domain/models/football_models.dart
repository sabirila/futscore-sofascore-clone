import 'package:material_ui/material_ui.dart';

enum MatchStatus { live, halftime, finished, upcoming }

enum TransferStatus { confirmed, rumor, loan, freeAgent }

enum PlayerPosition { gk, def, mid, fwd }

extension PlayerPositionX on PlayerPosition {
  String get shortLabel => switch (this) {
    PlayerPosition.gk => 'GOL',
    PlayerPosition.def => 'DEF',
    PlayerPosition.mid => 'MEI',
    PlayerPosition.fwd => 'ATA',
  };

  String get fullLabel => switch (this) {
    PlayerPosition.gk => 'Goleiro',
    PlayerPosition.def => 'Defensor',
    PlayerPosition.mid => 'Meio-campista',
    PlayerPosition.fwd => 'Atacante',
  };
}

extension TransferStatusX on TransferStatus {
  String get label => switch (this) {
    TransferStatus.confirmed => 'Confirmada',
    TransferStatus.rumor => 'Rumor',
    TransferStatus.loan => 'Empréstimo',
    TransferStatus.freeAgent => 'Livre',
  };
}

@immutable
class Club {
  const Club({
    required this.id,
    required this.name,
    required this.shortName,
    required this.leagueId,
    required this.country,
    required this.primaryColor,
    required this.secondaryColor,
    required this.squadValueMillions,
    this.logoUrl,
  });

  final String id;
  final String name;
  final String shortName;
  final String leagueId;
  final String country;
  final Color primaryColor;
  final Color secondaryColor;
  /// 0 = valor desconhecido (clubes vindos das APIs, que não o informam).
  final double squadValueMillions;

  /// Endereço do escudo, quando a API informa.
  final String? logoUrl;
}

@immutable
class League {
  const League({
    required this.id,
    required this.name,
    required this.country,
    required this.flag,
    required this.accentColor,
    required this.season,
  });

  final String id;
  final String name;
  final String country;
  final String flag;
  final Color accentColor;
  final String season;
}

@immutable
class MarketValuePoint {
  const MarketValuePoint({
    required this.label,
    required this.valueMillions,
    required this.clubShortName,
  });

  final String label;
  final double valueMillions;
  final String clubShortName;
}

@immutable
class PlayerAttributes {
  const PlayerAttributes({
    required this.attacking,
    required this.technical,
    required this.tactical,
    required this.defending,
    required this.creativity,
  });

  final int attacking;
  final int technical;
  final int tactical;
  final int defending;
  final int creativity;
}

@immutable
class PlayerSeasonStats {
  const PlayerSeasonStats({
    required this.appearances,
    required this.goals,
    required this.assists,
    required this.minutesPlayed,
    required this.expectedGoals,
    required this.keyPassesPerGame,
    required this.passAccuracy,
  });

  final int appearances;
  final int goals;
  final int assists;
  final int minutesPlayed;
  final double expectedGoals;
  final double keyPassesPerGame;
  final int passAccuracy;
}

@immutable
class PlayerTransferHistoryItem {
  const PlayerTransferHistoryItem({
    required this.dateLabel,
    required this.fromClubName,
    required this.toClubName,
    required this.feeLabel,
    required this.marketValueAtTransferMillions,
    required this.type,
  });

  final String dateLabel;
  final String fromClubName;
  final String toClubName;
  final String feeLabel;
  final double marketValueAtTransferMillions;
  final TransferStatus type;
}

@immutable
class Player {
  const Player({
    required this.id,
    required this.name,
    required this.shortName,
    required this.clubId,
    required this.leagueId,
    required this.nationality,
    required this.flag,
    required this.age,
    required this.shirtNumber,
    required this.position,
    required this.preferredFoot,
    required this.heightCm,
    required this.contractUntil,
    required this.sofascoreRating,
    required this.marketValueMillions,
    required this.previousMarketValueMillions,
    required this.attributes,
    required this.seasonStats,
    required this.valueHistory,
    required this.transferHistory,
    this.valueCheckedAt,
    this.valueReferenceUrl,
  });

  final String id;
  final String name;
  final String shortName;
  final String clubId;
  final String leagueId;
  final String nationality;
  final String flag;
  final int age;
  final int shirtNumber;
  final PlayerPosition position;
  final String preferredFoot;
  final int heightCm;
  final String contractUntil;
  final double sofascoreRating;
  final double marketValueMillions;
  final double previousMarketValueMillions;
  final PlayerAttributes attributes;
  final PlayerSeasonStats seasonStats;
  final List<MarketValuePoint> valueHistory;
  final List<PlayerTransferHistoryItem> transferHistory;

  /// Data em que o valor foi conferido em fonte pública. `null` = valor de
  /// demonstração, não conferido.
  final DateTime? valueCheckedAt;
  final String? valueReferenceUrl;

  bool get hasVerifiedValue => valueCheckedAt != null;

  /// Cópia com valor de mercado conferido.
  Player withVerifiedValue({
    required double valueMillions,
    required DateTime checkedAt,
    double? previousValueMillions,
    String? referenceUrl,
  }) => Player(
    id: id,
    name: name,
    shortName: shortName,
    clubId: clubId,
    leagueId: leagueId,
    nationality: nationality,
    flag: flag,
    age: age,
    shirtNumber: shirtNumber,
    position: position,
    preferredFoot: preferredFoot,
    heightCm: heightCm,
    contractUntil: contractUntil,
    sofascoreRating: sofascoreRating,
    marketValueMillions: valueMillions,
    // Sem valor anterior conferido, não se inventa variação.
    previousMarketValueMillions: previousValueMillions ?? valueMillions,
    attributes: attributes,
    seasonStats: seasonStats,
    valueHistory: valueHistory,
    transferHistory: transferHistory,
    valueCheckedAt: checkedAt,
    valueReferenceUrl: referenceUrl,
  );

  double get valueDeltaMillions =>
      marketValueMillions - previousMarketValueMillions;

  double get valueDeltaPercent => previousMarketValueMillions == 0
      ? 0
      : (valueDeltaMillions / previousMarketValueMillions) * 100;

  double get peakMarketValueMillions => valueHistory.fold<double>(
    marketValueMillions,
    (maxVal, point) => point.valueMillions > maxVal ? point.valueMillions : maxVal,
  );
}

@immutable
class TransferDeal {
  const TransferDeal({
    required this.id,
    required this.playerId,
    required this.fromClubId,
    required this.toClubId,
    required this.status,
    required this.feeMillions,
    required this.feeLabel,
    required this.dateLabel,
    required this.windowLabel,
    required this.probabilityPercent,
    required this.source,
    required this.headline,
    required this.contractYears,
  });

  final String id;
  final String playerId;
  final String fromClubId;
  final String toClubId;
  final TransferStatus status;
  final double feeMillions;
  final String feeLabel;
  final String dateLabel;
  final String windowLabel;
  final int probabilityPercent;
  final String source;
  final String headline;
  final int contractYears;
}

@immutable
class MatchEvent {
  const MatchEvent({
    required this.minute,
    required this.isHome,
    required this.type,
    required this.playerName,
    this.detail,
  });

  final int minute;
  final bool isHome;
  final String type; // goal, yellow, red, sub, var
  final String playerName;
  final String? detail;
}

@immutable
class MatchStatItem {
  const MatchStatItem({
    required this.label,
    required this.homeValue,
    required this.awayValue,
    this.homeDisplay,
    this.awayDisplay,
  });

  final String label;
  final double homeValue;
  final double awayValue;
  final String? homeDisplay;
  final String? awayDisplay;

  String get homeText => homeDisplay ?? homeValue.toInt().toString();
  String get awayText => awayDisplay ?? awayValue.toInt().toString();
}

@immutable
class LineupPlayer {
  const LineupPlayer({
    required this.name,
    required this.shirtNumber,
    required this.rating,
    required this.x,
    required this.y,
    this.playerId,
    this.goals = 0,
    this.hasYellow = false,
  });

  final String name;
  final int shirtNumber;
  /// 0 = nota indisponível.
  final double rating;
  final double x; // 0.0 (left) .. 1.0 (right)
  final double y; // 0.0 (top) .. 1.0 (bottom)
  final String? playerId;
  final int goals;
  final bool hasYellow;
}

@immutable
class FootballMatch {
  const FootballMatch({
    required this.id,
    required this.leagueId,
    required this.roundLabel,
    required this.dayOffset, // -1 yesterday, 0 today, 1 tomorrow
    required this.kickoffTime,
    required this.status,
    required this.minute,
    required this.homeClubId,
    required this.awayClubId,
    required this.homeScore,
    required this.awayScore,
    required this.stadium,
    required this.referee,
    required this.homeFormation,
    required this.awayFormation,
    required this.momentum,
    required this.events,
    required this.stats,
    required this.homeLineup,
    required this.awayLineup,
    required this.h2hSummary,
    this.mvpPlayerId,
  });

  final String id;
  final String leagueId;
  final String roundLabel;
  final int dayOffset;
  final String kickoffTime;
  final MatchStatus status;
  final int minute;
  final String homeClubId;
  final String awayClubId;
  final int homeScore;
  final int awayScore;
  final String stadium;
  final String referee;
  final String homeFormation;
  final String awayFormation;
  final List<double> momentum; // positive = home, negative = away (-100..100)
  final List<MatchEvent> events;
  final List<MatchStatItem> stats;
  final List<LineupPlayer> homeLineup;
  final List<LineupPlayer> awayLineup;
  final List<String> h2hSummary;
  final String? mvpPlayerId;

  bool get isLive =>
      status == MatchStatus.live || status == MatchStatus.halftime;

  FootballMatch copyWith({
    MatchStatus? status,
    int? minute,
    String? homeFormation,
    String? awayFormation,
    List<MatchEvent>? events,
    List<MatchStatItem>? stats,
    List<LineupPlayer>? homeLineup,
    List<LineupPlayer>? awayLineup,
  }) => FootballMatch(
    id: id,
    leagueId: leagueId,
    roundLabel: roundLabel,
    dayOffset: dayOffset,
    kickoffTime: kickoffTime,
    status: status ?? this.status,
    minute: minute ?? this.minute,
    homeClubId: homeClubId,
    awayClubId: awayClubId,
    homeScore: homeScore,
    awayScore: awayScore,
    stadium: stadium,
    referee: referee,
    homeFormation: homeFormation ?? this.homeFormation,
    awayFormation: awayFormation ?? this.awayFormation,
    momentum: momentum,
    events: events ?? this.events,
    stats: stats ?? this.stats,
    homeLineup: homeLineup ?? this.homeLineup,
    awayLineup: awayLineup ?? this.awayLineup,
    h2hSummary: h2hSummary,
    mvpPlayerId: mvpPlayerId,
  );
}

@immutable
class StandingRow {
  const StandingRow({
    required this.position,
    required this.clubId,
    required this.played,
    required this.won,
    required this.drawn,
    required this.lost,
    required this.goalsFor,
    required this.goalsAgainst,
    required this.form,
  });

  final int position;
  final String clubId;
  final int played;
  final int won;
  final int drawn;
  final int lost;
  final int goalsFor;
  final int goalsAgainst;
  final List<String> form; // 'V', 'E', 'D'

  int get points => won * 3 + drawn;
  int get goalDifference => goalsFor - goalsAgainst;
}

enum ApiProviderMode { espnPublic, apiFootballV3, offlineOnly }

extension ApiProviderModeX on ApiProviderMode {
  String get label => switch (this) {
    ApiProviderMode.espnPublic => 'ESPN PT-BR + TheSportsDB (Grátis)',
    ApiProviderMode.apiFootballV3 => 'API-Football v3 (api-sports.io)',
    ApiProviderMode.offlineOnly => 'Apenas Base Offline',
  };
}
