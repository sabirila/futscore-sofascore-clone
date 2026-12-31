import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';
import 'package:sofascore_clone/ui/core/theme/sofa_theme.dart';
import 'package:sofascore_clone/ui/core/widgets/sofa_charts.dart';
import 'package:sofascore_clone/ui/core/widgets/sofa_widgets.dart';
import 'package:sofascore_clone/ui/features/shell/view_models/app_view_model.dart';

class MarketValueView extends StatelessWidget {
  const MarketValueView({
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
        final players = viewModel.filteredMarketPlayers;
        final totalValue = players.fold<double>(
          0,
          (sum, p) => sum + p.marketValueMillions,
        );

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Market Value Banner + Compare button
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF0E3B33),
                            Color(0xFF141B29),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: SofaColors.ratingElite.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'VALOR DE MERCADO • RANKING',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: SofaColors.ratingElite,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  SofaColors.formatEuroMillions(totalValue),
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: SofaColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  _valuesNote(viewModel, players.length),
                                  maxLines: 3,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: SofaColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () => _openCompareSheet(context),
                            style: FilledButton.styleFrom(
                              backgroundColor:
                                  SofaColors.ratingElite.withValues(alpha: 0.2),
                              foregroundColor: SofaColors.ratingElite,
                            ),
                            icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                            label: const Text(
                              'Comparar',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            onChanged: viewModel.setMarketSearchQuery,
                            onSubmitted: viewModel.searchGlobalPlayers,
                            decoration: const InputDecoration(
                              hintText: 'Buscar jogador, clube ou país...',
                              prefixIcon: Icon(
                                Icons.search,
                                size: 20,
                                color: SofaColors.textSecondary,
                              ),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonal(
                          onPressed: viewModel.isSearchingGlobalPlayers ||
                                  viewModel.marketSearchQuery.trim().length < 2
                              ? null
                              : () => viewModel.searchGlobalPlayers(
                                    viewModel.marketSearchQuery,
                                  ),
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                SofaColors.primary.withValues(alpha: 0.2),
                            foregroundColor: SofaColors.textPrimary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                          ),
                          child: viewModel.isSearchingGlobalPlayers
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'API Global',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ],
                    ),
                    if (viewModel.globalPlayerResults.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      const Text(
                        'RESULTADOS AO VIVO • THESPORTSDB API',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: SofaColors.liveGreen,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...viewModel.globalPlayerResults.map(
                        (gp) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: SofaColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  SofaColors.liveGreen.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      gp.name,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: SofaColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    gp.position,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: SofaColors.ratingElite,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${gp.teamName} • ${gp.nationality}${gp.signingFee.isNotEmpty ? ' • Taxa: ${gp.signingFee}' : ''}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: SofaColors.textSecondary,
                                ),
                              ),
                              if (gp.transferHistory.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: gp.transferHistory.take(4).map((h) {
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: SofaColors.surface,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '${h.fromClubName} (${h.dateLabel})',
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          color: SofaColors.textSecondary,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    // Sort modes
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: MarketSortMode.values.map((mode) {
                          final selected = viewModel.marketSortMode == mode;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(mode.label),
                              selected: selected,
                              onSelected: (_) =>
                                  viewModel.setMarketSortMode(mode),
                              selectedColor: SofaColors.primary,
                              backgroundColor: SofaColors.surfaceElevated,
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: selected
                                    ? Colors.white
                                    : SofaColors.textSecondary,
                              ),
                              side: BorderSide(
                                color: selected
                                    ? SofaColors.primary
                                    : SofaColors.border,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Position + Brasileirão quick filter
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _MiniFilterTag(
                            label: 'Todas Pos.',
                            selected: viewModel.marketPositionFilter == null,
                            onTap: () => viewModel.setMarketPositionFilter(null),
                          ),
                          ...PlayerPosition.values.map(
                            (pos) => Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: _MiniFilterTag(
                                label: pos.shortLabel,
                                selected: viewModel.marketPositionFilter == pos,
                                onTap: () =>
                                    viewModel.setMarketPositionFilter(pos),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          _MiniFilterTag(
                            label: '🇧🇷 Só Brasileirão',
                            selected: viewModel.marketLeagueFilter == 'bra',
                            onTap: () => viewModel.setMarketLeagueFilter(
                              viewModel.marketLeagueFilter == 'bra'
                                  ? null
                                  : 'bra',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (players.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    'Nenhum jogador encontrado.',
                    style: TextStyle(color: SofaColors.textSecondary),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                sliver: SliverList.separated(
                  itemCount: players.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final player = players[index];
                    final club = viewModel.clubById(player.clubId);
                    return _MarketPlayerRow(
                      rank: index + 1,
                      player: player,
                      club: club,
                      onTap: () => onPlayerTap(player),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  void _openCompareSheet(BuildContext context) {
    final players = viewModel.allPlayers;
    if (players.length < 2) return;
    var p1Id = players[0].id;
    var p2Id = players[players.length > 2 ? 2 : 1].id;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SofaColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final p1 = viewModel.playerById(p1Id) ?? players[0];
            final p2 = viewModel.playerById(p2Id) ?? players[1];
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Comparar Valor de Mercado & Atributos',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: SofaColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: p1.id,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Jogador 1',
                              isDense: true,
                            ),
                            dropdownColor: SofaColors.surfaceElevated,
                            items: players
                                .map(
                                  (p) => DropdownMenuItem(
                                    value: p.id,
                                    child: Text(
                                      p.shortName,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setModalState(() => p1Id = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: p2.id,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Jogador 2',
                              isDense: true,
                            ),
                            dropdownColor: SofaColors.surfaceElevated,
                            items: players
                                .map(
                                  (p) => DropdownMenuItem(
                                    value: p.id,
                                    child: Text(
                                      p.shortName,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setModalState(() => p2Id = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AttributeRadarChart(
                      primary: p1.attributes,
                      secondary: p2.attributes,
                      size: 200,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _LegendItem(
                          label: p1.shortName,
                          color: SofaColors.ratingElite,
                        ),
                        const SizedBox(width: 20),
                        _LegendItem(
                          label: p2.shortName,
                          color: SofaColors.rumorAmber,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _CompareRow(
                      label: 'Valor de Mercado',
                      left: SofaColors.formatEuroMillions(p1.marketValueMillions),
                      right: SofaColors.formatEuroMillions(p2.marketValueMillions),
                      leftBetter: p1.marketValueMillions >= p2.marketValueMillions,
                    ),
                    _CompareRow(
                      label: 'Nota SofaScore',
                      left: p1.sofascoreRating.toStringAsFixed(2),
                      right: p2.sofascoreRating.toStringAsFixed(2),
                      leftBetter: p1.sofascoreRating >= p2.sofascoreRating,
                    ),
                    _CompareRow(
                      label: 'Gols na Temporada',
                      left: '${p1.seasonStats.goals}',
                      right: '${p2.seasonStats.goals}',
                      leftBetter: p1.seasonStats.goals >= p2.seasonStats.goals,
                    ),
                    _CompareRow(
                      label: 'Assistências',
                      left: '${p1.seasonStats.assists}',
                      right: '${p2.seasonStats.assists}',
                      leftBetter:
                          p1.seasonStats.assists >= p2.seasonStats.assists,
                    ),
                    _CompareRow(
                      label: 'Idade',
                      left: '${p1.age} anos',
                      right: '${p2.age} anos',
                      leftBetter: p1.age <= p2.age,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _MiniFilterTag extends StatelessWidget {
  const _MiniFilterTag({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? SofaColors.ratingElite.withValues(alpha: 0.2)
              : SofaColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? SofaColors.ratingElite : SofaColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? SofaColors.ratingElite : SofaColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _MarketPlayerRow extends StatelessWidget {
  const _MarketPlayerRow({
    required this.rank,
    required this.player,
    required this.club,
    required this.onTap,
  });

  final int rank;
  final Player player;
  final Club club;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: SofaColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: SofaColors.border),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              child: Text(
                '$rank',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: rank <= 3
                      ? SofaColors.rumorAmber
                      : SofaColors.textMuted,
                ),
              ),
            ),
            const SizedBox(width: 8),
            PlayerAvatar(player: player, club: club, size: 42),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          player.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: SofaColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      RatingPill(rating: player.sofascoreRating, compact: true),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      ClubBadge(club: club, size: 16),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          '${club.shortName} • ${player.position.shortLabel} • ${player.age}a ${player.flag}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: SofaColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            MarketValueSparkline(
              points: player.valueHistory,
              isPositive: player.valueDeltaMillions >= 0,
              width: 48,
              height: 24,
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  SofaColors.formatEuroMillions(player.marketValueMillions),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: SofaColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                // Só mostra variação quando há valor anterior conferido.
                if (player.hasVerifiedValue && player.valueDeltaMillions == 0)
                  Text(
                    'conferido ${_shortDate(player.valueCheckedAt!)}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: SofaColors.liveGreen,
                    ),
                  )
                else if (player.hasVerifiedValue)
                  MarketDeltaChip(
                    deltaMillions: player.valueDeltaMillions,
                    deltaPercent: player.valueDeltaPercent,
                    compact: true,
                  )
                else
                  const Text(
                    'não conferido',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: SofaColors.rumorAmber,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: SofaColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.label,
    required this.left,
    required this.right,
    required this.leftBetter,
  });

  final String label;
  final String left;
  final String right;
  final bool leftBetter;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              left,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: leftBetter
                    ? SofaColors.ratingElite
                    : SofaColors.textSecondary,
              ),
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: SofaColors.textMuted,
            ),
          ),
          Expanded(
            child: Text(
              right,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: !leftBetter
                    ? SofaColors.rumorAmber
                    : SofaColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _shortDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';

String _valuesNote(AppViewModel vm, int listed) {
  final updated = vm.valuesUpdatedAt;
  if (updated == null) {
    return '$listed atletas • valores de demonstração, não conferidos';
  }
  return '$listed atletas • ${vm.verifiedValuesCount} com valor conferido • '
      '${vm.valuesSource ?? 'fontes públicas'} • base de '
      '${_shortDate(updated)}/${updated.year}';
}
