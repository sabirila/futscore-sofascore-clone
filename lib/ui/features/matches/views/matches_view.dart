import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';
import 'package:sofascore_clone/ui/core/theme/sofa_theme.dart';
import 'package:sofascore_clone/ui/core/widgets/sofa_widgets.dart';
import 'package:sofascore_clone/ui/features/shell/view_models/app_view_model.dart';

class MatchesView extends StatelessWidget {
  const MatchesView({
    super.key,
    required this.viewModel,
    required this.onMatchTap,
  });

  final AppViewModel viewModel;
  final void Function(FootballMatch match) onMatchTap;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final matches = viewModel.filteredMatches;
        final grouped = <String, List<FootballMatch>>{};
        for (final m in matches) {
          grouped.putIfAbsent(m.leagueId, () => []).add(m);
        }

        return RefreshIndicator(
          onRefresh: () => viewModel.syncFromApi(includeStandings: false),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    children: [
                      // Date selector + LIVE toggle pill + Calendar picker
                      Row(
                        children: [
                          _LivePillButton(
                            isActive: viewModel.onlyLiveMatches,
                            liveCount: viewModel.liveMatchesCount,
                            onTap: viewModel.toggleOnlyLive,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Row(
                              children: [
                                _DayChip(
                                  label: 'Ontem',
                                  selected: !viewModel.onlyLiveMatches &&
                                      viewModel.selectedDayOffset == -1,
                                  onTap: () => viewModel.setDayOffset(-1),
                                ),
                                const SizedBox(width: 5),
                                _DayChip(
                                  label: 'Hoje',
                                  selected: !viewModel.onlyLiveMatches &&
                                      viewModel.selectedDayOffset == 0,
                                  onTap: () => viewModel.setDayOffset(0),
                                ),
                                const SizedBox(width: 5),
                                _DayChip(
                                  label: 'Amanhã',
                                  selected: !viewModel.onlyLiveMatches &&
                                      viewModel.selectedDayOffset == 1,
                                  onTap: () => viewModel.setDayOffset(1),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Tooltip(
                            message: 'Escolher data no calendário',
                            child: InkWell(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: viewModel.selectedDate,
                                  firstDate: DateTime(2024),
                                  lastDate: DateTime(2028),
                                );
                                if (picked != null) {
                                  viewModel.setCustomDate(picked);
                                }
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                height: 34,
                                width: 34,
                                decoration: BoxDecoration(
                                  color: SofaColors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: SofaColors.border),
                                ),
                                child: const Icon(
                                  Icons.calendar_month_rounded,
                                  size: 18,
                                  color: SofaColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Live API freshness strip
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: SofaColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: SofaColors.border),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              viewModel.isApiConnected
                                  ? Icons.wifi_tethering_rounded
                                  : Icons.cloud_off_rounded,
                              size: 14,
                              color: viewModel.isApiConnected
                                  ? SofaColors.liveGreen
                                  : SofaColors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${viewModel.formattedSelectedDate} • ${viewModel.apiStatusMessage}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: SofaColors.textSecondary,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => viewModel.syncFromApi(),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 4),
                                child: Text(
                                  'Atualizar',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: SofaColors.primary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Quick Search + Live simulation button
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              onChanged: viewModel.setMatchSearchQuery,
                              decoration: const InputDecoration(
                                hintText: 'Buscar time ou competição...',
                                prefixIcon: Icon(
                                  Icons.search,
                                  size: 20,
                                  color: SofaColors.textSecondary,
                                ),
                                isDense: true,
                              ),
                            ),
                          ),
                          // Só para jogos de demonstração: nunca altera um real.
                          if (!viewModel.hasRemoteMatches) Tooltip(
                            message: 'Simular +1 minuto ao vivo',
                            child: InkWell(
                              onTap: viewModel.advanceLiveClock,
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                height: 44,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: SofaColors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: SofaColors.border),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.timer_outlined,
                                      size: 18,
                                      color: SofaColors.liveGreen,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      '+1\'',
                                      style: TextStyle(
                                        color: SofaColors.liveGreen,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            if (grouped.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    'Nenhuma partida encontrada para este filtro.',
                    style: TextStyle(color: SofaColors.textSecondary),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                sliver: SliverList.builder(
                  itemCount: grouped.length,
                  itemBuilder: (context, index) {
                    final leagueId = grouped.keys.elementAt(index);
                    final league = viewModel.leagueById(leagueId);
                    final leagueMatches = grouped[leagueId]!;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Container(
                        decoration: BoxDecoration(
                          color: SofaColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: SofaColors.border),
                        ),
                        child: Column(
                          children: [
                            // Competition header
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    league.flag,
                                    style: const TextStyle(fontSize: 18),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          league.name,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: SofaColors.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          '${league.country} • ${league.season}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: SofaColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    width: 6,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: league.accentColor,
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1),
                            ...leagueMatches.map(
                              (match) => _MatchRow(
                                match: match,
                                homeClub: viewModel.clubById(match.homeClubId),
                                awayClub: viewModel.clubById(match.awayClubId),
                                isFavorite: viewModel.isMatchFavorite(match.id),
                                onTap: () => onMatchTap(match),
                                onFavoriteTap: () =>
                                    viewModel.toggleFavoriteMatch(match.id),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LivePillButton extends StatelessWidget {
  const _LivePillButton({
    required this.isActive,
    required this.liveCount,
    required this.onTap,
  });

  final bool isActive;
  final int liveCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? SofaColors.liveGreen
              : SofaColors.liveGreen.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: SofaColors.liveGreen.withValues(alpha: isActive ? 1 : 0.45),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: isActive ? const Color(0xFF062010) : SofaColors.liveGreen,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              'AO VIVO ($liveCount)',
              style: TextStyle(
                color: isActive ? const Color(0xFF062010) : SofaColors.liveGreen,
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? SofaColors.primary : SofaColors.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? SofaColors.primary : SofaColors.border,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected
                    ? Colors.white
                    : SofaColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MatchRow extends StatelessWidget {
  const _MatchRow({
    required this.match,
    required this.homeClub,
    required this.awayClub,
    required this.isFavorite,
    required this.onTap,
    required this.onFavoriteTap,
  });

  final FootballMatch match;
  final Club homeClub;
  final Club awayClub;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavoriteTap;

  @override
  Widget build(BuildContext context) {
    final statusLabel = switch (match.status) {
      MatchStatus.live => "${match.minute}'",
      MatchStatus.halftime => 'INT',
      MatchStatus.finished => 'FIM',
      MatchStatus.upcoming => match.kickoffTime,
    };

    final statusColor = match.isLive
        ? SofaColors.liveGreen
        : match.status == MatchStatus.finished
            ? SofaColors.textSecondary
            : SofaColors.textPrimary;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: SofaColors.border, width: 0.6),
          ),
        ),
        child: Row(
          children: [
            // Match time/status column
            SizedBox(
              width: 48,
              child: Column(
                children: [
                  Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                    ),
                  ),
                  if (match.isLive)
                    const Text(
                      'LIVE',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: SofaColors.liveGreen,
                      ),
                    ),
                ],
              ),
            ),
            Container(
              width: 1,
              height: 36,
              color: SofaColors.border,
              margin: const EdgeInsets.only(right: 10),
            ),
            // Home & Away teams
            Expanded(
              child: Column(
                children: [
                  _teamLine(
                    club: homeClub,
                    score: match.status == MatchStatus.upcoming
                        ? null
                        : match.homeScore,
                    isWinner: match.status == MatchStatus.finished &&
                        match.homeScore > match.awayScore,
                    isLive: match.isLive,
                  ),
                  const SizedBox(height: 6),
                  _teamLine(
                    club: awayClub,
                    score: match.status == MatchStatus.upcoming
                        ? null
                        : match.awayScore,
                    isWinner: match.status == MatchStatus.finished &&
                        match.awayScore > match.homeScore,
                    isLive: match.isLive,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: onFavoriteTap,
              icon: Icon(
                isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                color:
                    isFavorite ? SofaColors.rumorAmber : SofaColors.textMuted,
                size: 22,
              ),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }

  Widget _teamLine({
    required Club club,
    required int? score,
    required bool isWinner,
    required bool isLive,
  }) {
    return Row(
      children: [
        ClubBadge(club: club, size: 22),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            club.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: isWinner ? FontWeight.w800 : FontWeight.w600,
              color: SofaColors.textPrimary,
            ),
          ),
        ),
        if (score != null)
          Text(
            '$score',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: isLive
                  ? SofaColors.liveGreen
                  : isWinner
                      ? SofaColors.textPrimary
                      : SofaColors.textSecondary,
            ),
          ),
      ],
    );
  }
}
