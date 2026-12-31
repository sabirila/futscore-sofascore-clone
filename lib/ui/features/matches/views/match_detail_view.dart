import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';
import 'package:sofascore_clone/ui/core/theme/sofa_theme.dart';
import 'package:sofascore_clone/ui/core/widgets/sofa_charts.dart';
import 'package:sofascore_clone/ui/core/widgets/sofa_widgets.dart';
import 'package:sofascore_clone/ui/features/shell/view_models/app_view_model.dart';

class MatchDetailView extends StatefulWidget {
  const MatchDetailView({
    super.key,
    required this.matchId,
    required this.viewModel,
    required this.onPlayerTap,
  });

  final String matchId;
  final AppViewModel viewModel;
  final void Function(Player player) onPlayerTap;

  @override
  State<MatchDetailView> createState() => _MatchDetailViewState();
}

class _MatchDetailViewState extends State<MatchDetailView> {
  late final Timer _liveTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.viewModel.loadMatchDetails(widget.matchId);
    });
    _liveTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      final vm = widget.viewModel;
      if (!vm.isRealtimeActive) return;
      if (vm.matchById(widget.matchId)?.isLive ?? false) {
        vm.loadMatchDetails(widget.matchId, silent: true);
      }
    });
  }

  @override
  void dispose() {
    _liveTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final matchId = widget.matchId;
    final onPlayerTap = widget.onPlayerTap;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final match = viewModel.matchById(matchId);
        if (match == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Partida')),
            body: const Center(
              child: Text(
                'Partida não encontrada.',
                style: TextStyle(color: SofaColors.textSecondary),
              ),
            ),
          );
        }
        final league = viewModel.leagueById(match.leagueId);
        final home = viewModel.clubById(match.homeClubId);
        final away = viewModel.clubById(match.awayClubId);
        final isFav = viewModel.isMatchFavorite(match.id);
        final mvp = match.mvpPlayerId != null
            ? viewModel.playerById(match.mvpPlayerId!)
            : null;

        final statusText = switch (match.status) {
          MatchStatus.live => "AO VIVO • ${match.minute}'",
          MatchStatus.halftime => 'INTERVALO',
          MatchStatus.finished => 'ENCERRADO',
          MatchStatus.upcoming =>
            '${viewModel.formattedSelectedDate} • ${match.kickoffTime}',
        };

        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${league.flag} ${league.name}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    match.roundLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      color: SofaColors.textSecondary,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Atualizar detalhes da partida',
                  onPressed: () => viewModel.loadMatchDetails(match.id),
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
                IconButton(
                  onPressed: () => viewModel.toggleFavoriteMatch(match.id),
                  icon: Icon(
                    isFav ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: isFav
                        ? SofaColors.rumorAmber
                        : SofaColors.textSecondary,
                  ),
                ),
              ],
            ),
            body: Column(
              children: [
                if (viewModel.isLoadingMatchSummary)
                  const LinearProgressIndicator(
                    minHeight: 2.5,
                    color: SofaColors.liveGreen,
                  ),
                // Scoreboard header
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  color: SofaColors.surface,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                ClubBadge(club: home, size: 46),
                                const SizedBox(height: 8),
                                Text(
                                  home.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: SofaColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Column(
                              children: [
                                Text(
                                  match.status == MatchStatus.upcoming
                                      ? 'vs'
                                      : '${match.homeScore}  -  ${match.awayScore}',
                                  style: TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w900,
                                    color: match.isLive
                                        ? SofaColors.liveGreen
                                        : SofaColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: match.isLive
                                        ? SofaColors.liveGreen
                                            .withValues(alpha: 0.18)
                                        : SofaColors.surfaceElevated,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    statusText,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      color: match.isLive
                                          ? SofaColors.liveGreen
                                          : SofaColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                ClubBadge(club: away, size: 46),
                                const SizedBox(height: 8),
                                Text(
                                  away.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: SofaColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${match.stadium} • Árbitro: ${match.referee}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: SofaColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const ColoredBox(
                  color: SofaColors.surface,
                  child: TabBar(
                    indicatorColor: SofaColors.primary,
                    labelColor: SofaColors.textPrimary,
                    unselectedLabelColor: SofaColors.textSecondary,
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                    tabs: [
                      Tab(text: 'Resumo'),
                      Tab(text: 'Estatísticas'),
                      Tab(text: 'Escalações'),
                      Tab(text: 'H2H'),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _SummaryTab(
                        match: match,
                        home: home,
                        away: away,
                        mvp: mvp,
                        onPlayerTap: onPlayerTap,
                        clubById: viewModel.clubById,
                      ),
                      _StatsTab(match: match, home: home, away: away),
                      _LineupsTab(
                        match: match,
                        home: home,
                        away: away,
                        onPlayerIdTap: (id) {
                          final p = viewModel.playerById(id);
                          if (p != null) onPlayerTap(p);
                        },
                      ),
                      _H2HTab(match: match, home: home, away: away),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SummaryTab extends StatelessWidget {
  const _SummaryTab({
    required this.match,
    required this.home,
    required this.away,
    required this.mvp,
    required this.onPlayerTap,
    required this.clubById,
  });

  final FootballMatch match;
  final Club home;
  final Club away;
  final Player? mvp;
  final void Function(Player player) onPlayerTap;
  final Club Function(String id) clubById;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Attack Momentum card (as APIs reais não informam esse dado)
        if (match.momentum.isNotEmpty) Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SofaColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: SofaColors.border),
          ),
          child: AttackMomentumChart(
            momentum: match.momentum,
            homeColor: SofaColors.primary,
            awayColor: SofaColors.liveGreen,
            homeShortName: home.shortName,
            awayShortName: away.shortName,
          ),
        ),
        if (mvp != null) ...[
          const SizedBox(height: 14),
          InkWell(
            onTap: () => onPlayerTap(mvp!),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: SofaColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: SofaColors.ratingElite.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  PlayerAvatar(
                    player: mvp!,
                    club: clubById(mvp!.clubId),
                    size: 46,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DESTAQUE SOFASCORE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: SofaColors.ratingElite,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          mvp!.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: SofaColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Valor de mercado: ${SofaColors.formatEuroMillions(mvp!.marketValueMillions)} • Toque para ver perfil',
                          style: const TextStyle(
                            fontSize: 11,
                            color: SofaColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  RatingPill(rating: mvp!.sofascoreRating),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        // Events timeline
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SofaColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: SofaColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'LINHA DO TEMPO',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: SofaColors.textSecondary,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 12),
              if (match.events.isEmpty)
                const Text(
                  'Os lances principais aparecerão aqui em tempo real.',
                  style: TextStyle(
                    color: SofaColors.textSecondary,
                    fontSize: 12.5,
                  ),
                )
              else
                ...match.events.map((e) {
                  final icon = e.type == 'goal'
                      ? Icons.sports_soccer
                      : (e.type == 'yellow' || e.type == 'red')
                          ? Icons.style_rounded
                          : Icons.swap_vert_rounded;
                  final iconColor = e.type == 'goal'
                      ? SofaColors.liveGreen
                      : e.type == 'red'
                          ? SofaColors.ratingLow
                          : e.type == 'yellow'
                              ? const Color(0xFFFACC15)
                              : SofaColors.loanSky;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          decoration: BoxDecoration(
                            color: SofaColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            "${e.minute}'",
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: SofaColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Icon(icon, size: 18, color: iconColor),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${e.playerName} (${e.isHome ? home.shortName : away.shortName})',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: SofaColors.textPrimary,
                                ),
                              ),
                              if (e.detail != null)
                                Text(
                                  e.detail!,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: SofaColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatsTab extends StatelessWidget {
  const _StatsTab({
    required this.match,
    required this.home,
    required this.away,
  });

  final FootballMatch match;
  final Club home;
  final Club away;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: SofaColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: SofaColors.border),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    home.shortName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: SofaColors.primary,
                    ),
                  ),
                  const Text(
                    'ESTATÍSTICAS DA PARTIDA',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: SofaColors.textSecondary,
                    ),
                  ),
                  Text(
                    away.shortName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: SofaColors.liveGreen,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (match.stats.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Text(
                    'Estatísticas detalhadas serão disponibilizadas durante e após a partida.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: SofaColors.textSecondary,
                    ),
                  ),
                ),
              ...match.stats.map((s) {
                final total = s.homeValue + s.awayValue;
                final homeRatio = total == 0 ? 0.5 : s.homeValue / total;
                final awayRatio = total == 0 ? 0.5 : s.awayValue / total;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            s.homeText,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: s.homeValue >= s.awayValue
                                  ? SofaColors.textPrimary
                                  : SofaColors.textSecondary,
                            ),
                          ),
                          Text(
                            s.label,
                            style: const TextStyle(
                              fontSize: 12,
                              color: SofaColors.textSecondary,
                            ),
                          ),
                          Text(
                            s.awayText,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: s.awayValue >= s.homeValue
                                  ? SofaColors.textPrimary
                                  : SofaColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: const BorderRadius.horizontal(
                                left: Radius.circular(4),
                              ),
                              child: LinearProgressIndicator(
                                value: homeRatio,
                                minHeight: 6,
                                backgroundColor: SofaColors.surfaceElevated,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  SofaColors.primary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: const BorderRadius.horizontal(
                                right: Radius.circular(4),
                              ),
                              child: LinearProgressIndicator(
                                value: awayRatio,
                                minHeight: 6,
                                backgroundColor: SofaColors.surfaceElevated,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  SofaColors.liveGreen,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

class _LineupsTab extends StatelessWidget {
  const _LineupsTab({
    required this.match,
    required this.home,
    required this.away,
    required this.onPlayerIdTap,
  });

  final FootballMatch match;
  final Club home;
  final Club away;
  final void Function(String playerId) onPlayerIdTap;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${home.shortName} • ${match.homeFormation}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: SofaColors.textPrimary,
              ),
            ),
            const Text(
              'Toque nos craques destacados',
              style: TextStyle(fontSize: 11, color: SofaColors.textSecondary),
            ),
            Text(
              '${away.shortName} • ${match.awayFormation}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: SofaColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TacticalPitchView(
          homeClub: home,
          awayClub: away,
          homeLineup: match.homeLineup,
          awayLineup: match.awayLineup,
          onPlayerTap: onPlayerIdTap,
        ),
      ],
    );
  }
}

class _H2HTab extends StatelessWidget {
  const _H2HTab({
    required this.match,
    required this.home,
    required this.away,
  });

  final FootballMatch match;
  final Club home;
  final Club away;

  @override
  Widget build(BuildContext context) {
    final totalSquad = home.squadValueMillions + away.squadValueMillions;
    final hasValues =
        home.squadValueMillions > 0 && away.squadValueMillions > 0;
    final homeRatio = totalSquad == 0 ? 0.5 : home.squadValueMillions / totalSquad;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (hasValues) Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: SofaColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: SofaColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'VALOR DE MERCADO DOS ELENCOS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: SofaColors.textSecondary,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${home.shortName} • ${SofaColors.formatEuroMillions(home.squadValueMillions)}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: SofaColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${away.shortName} • ${SofaColors.formatEuroMillions(away.squadValueMillions)}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: SofaColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Row(
                  children: [
                    Expanded(
                      flex: (homeRatio * 100).round().clamp(10, 90),
                      child: Container(height: 10, color: SofaColors.primary),
                    ),
                    Expanded(
                      flex: ((1 - homeRatio) * 100).round().clamp(10, 90),
                      child: Container(height: 10, color: SofaColors.liveGreen),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: SofaColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: SofaColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'RAIO-X DO CONFRONTO',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: SofaColors.textSecondary,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 10),
              ...match.h2hSummary.map(
                (line) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.bolt_rounded,
                        size: 16,
                        color: SofaColors.rumorAmber,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          line,
                          style: const TextStyle(
                            fontSize: 13,
                            color: SofaColors.textPrimary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
