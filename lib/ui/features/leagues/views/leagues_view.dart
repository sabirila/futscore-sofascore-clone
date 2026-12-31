import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';
import 'package:sofascore_clone/ui/core/theme/sofa_theme.dart';
import 'package:sofascore_clone/ui/core/widgets/sofa_widgets.dart';
import 'package:sofascore_clone/ui/features/shell/view_models/app_view_model.dart';

class LeaguesView extends StatelessWidget {
  const LeaguesView({
    super.key,
    required this.viewModel,
    required this.onPlayerTap,
  });

  final AppViewModel viewModel;
  final void Function(Player player) onPlayerTap;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final leagues = viewModel.leagues
            .where((l) => viewModel.standingsFor(l.id).isNotEmpty)
            .toList();
        final selectedLeague = viewModel.leagueById(viewModel.selectedLeagueId);
        final standings = viewModel.standingsFor(selectedLeague.id);

        final leaguePlayers = viewModel.allPlayers
            .where((p) =>
                selectedLeague.id == 'ucl' || p.leagueId == selectedLeague.id)
            .toList()
          ..sort((a, b) => b.sofascoreRating.compareTo(a.sofascoreRating));

        return RefreshIndicator(
          onRefresh: () => viewModel.syncFromApi(),
          child: CustomScrollView(
            slivers: [
              // League selector chips
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: leagues.map((league) {
                          final selected = league.id == selectedLeague.id;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: InkWell(
                              onTap: () =>
                                  viewModel.setSelectedLeagueId(league.id),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? SofaColors.primary
                                      : SofaColors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selected
                                        ? SofaColors.primary
                                        : SofaColors.border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Text(league.flag),
                                    const SizedBox(width: 6),
                                    Text(
                                      league.name,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: selected
                                            ? Colors.white
                                            : SofaColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Standings table card
                    Container(
                      decoration: BoxDecoration(
                        color: SofaColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: SofaColors.border),
                      ),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                const SizedBox(
                                  width: 24,
                                  child: Text(
                                    '#',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: SofaColors.textMuted,
                                    ),
                                  ),
                                ),
                                const Expanded(
                                  child: Text(
                                    'CLUBE',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: SofaColors.textMuted,
                                    ),
                                  ),
                                ),
                                _headerCell('J'),
                                _headerCell('SG'),
                                _headerCell('PTS', width: 34),
                                const SizedBox(
                                  width: 78,
                                  child: Text(
                                    'FORMA',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: SofaColors.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1),
                          ...standings.map((row) {
                            final club = viewModel.clubById(row.clubId);
                            final zoneColor = row.position <= 4
                                ? SofaColors.liveGreen
                                : SofaColors.loanSky;
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: const BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: SofaColors.border,
                                    width: 0.5,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 24,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: zoneColor.withValues(alpha: 0.18),
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: Text(
                                        '${row.position}',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w900,
                                          color: zoneColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ClubBadge(club: club, size: 22),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          club.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: SofaColors.textPrimary,
                                          ),
                                        ),
                                        if (club.squadValueMillions > 0) Text(
                                          'Elenco ${SofaColors.formatEuroMillions(club.squadValueMillions)}',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: SofaColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  _valueCell('${row.played}'),
                                  _valueCell(
                                    row.goalDifference >= 0
                                        ? '+${row.goalDifference}'
                                        : '${row.goalDifference}',
                                  ),
                                  SizedBox(
                                    width: 34,
                                    child: Text(
                                      '${row.points}',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w900,
                                        color: SofaColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 78,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: row.form.map((f) {
                                        final c = f == 'V'
                                            ? SofaColors.liveGreen
                                            : f == 'E'
                                                ? SofaColors.rumorAmber
                                                : SofaColors.ratingLow;
                                        return Container(
                                          width: 13,
                                          height: 13,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: c,
                                            borderRadius:
                                                BorderRadius.circular(3),
                                          ),
                                          child: Center(
                                            child: Text(
                                              f,
                                              style: const TextStyle(
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w900,
                                                color: Color(0xFF0A0D12),
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'MELHORES NOTAS SOFASCORE NA LIGA',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: SofaColors.textSecondary,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...leaguePlayers.take(5).map((player) {
                      final club = viewModel.clubById(player.clubId);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: () => onPlayerTap(player),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: SofaColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: SofaColors.border),
                            ),
                            child: Row(
                              children: [
                                PlayerAvatar(
                                  player: player,
                                  club: club,
                                  size: 38,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        player.name,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: SofaColors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        '${club.name} • ${player.seasonStats.goals}G ${player.seasonStats.assists}A • ${SofaColors.formatEuroMillions(player.marketValueMillions)}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: SofaColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                RatingPill(rating: player.sofascoreRating),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            ],
          ),
        );
      },
    );
  }

  Widget _headerCell(String text, {double width = 28}) {
    return SizedBox(
      width: width,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: SofaColors.textMuted,
        ),
      ),
    );
  }

  Widget _valueCell(String text) {
    return SizedBox(
      width: 28,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: SofaColors.textSecondary,
        ),
      ),
    );
  }
}
