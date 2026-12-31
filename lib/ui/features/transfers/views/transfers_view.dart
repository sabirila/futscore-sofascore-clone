import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';
import 'package:sofascore_clone/ui/core/theme/sofa_theme.dart';
import 'package:sofascore_clone/ui/core/widgets/sofa_widgets.dart';
import 'package:sofascore_clone/ui/features/shell/view_models/app_view_model.dart';

class TransfersView extends StatelessWidget {
  const TransfersView({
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
        final transfers = viewModel.filteredTransfers;

        return RefreshIndicator(
          onRefresh: () => viewModel.syncFromApi(),
          child: CustomScrollView(
            slivers: [
              // Transfer window hero stats
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF1F2B6B),
                            Color(0xFF141A29),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: SofaColors.primary.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.swap_horiz_rounded,
                                    color: SofaColors.liveGreen,
                                    size: 20,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'CENTRAL DE TRANSFERÊNCIAS',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                      color: SofaColors.textPrimary,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () => _openSimulateSheet(context),
                                style: FilledButton.styleFrom(
                                  backgroundColor:
                                      SofaColors.primary.withValues(alpha: 0.25),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                icon: const Icon(Icons.add, size: 15),
                                label: const Text(
                                  'Simular',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _HeroStat(
                                label: 'Volume Fechado',
                                value: SofaColors.formatEuroMillions(
                                  viewModel.totalConfirmedTransferVolumeMillions,
                                ),
                                color: SofaColors.liveGreen,
                              ),
                              _HeroStat(
                                label: 'Rumores Ativos',
                                value: '${viewModel.activeRumorsCount}',
                                color: SofaColors.rumorAmber,
                              ),
                              _HeroStat(
                                label: 'Negócios no Radar',
                                value: '${viewModel.allTransfers.length}',
                                color: SofaColors.loanSky,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Search bar
                    TextField(
                      onChanged: viewModel.setTransferSearchQuery,
                      decoration: const InputDecoration(
                        hintText: 'Buscar jogador, clube de origem ou destino...',
                        prefixIcon: Icon(
                          Icons.search,
                          size: 20,
                          color: SofaColors.textSecondary,
                        ),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Status filters
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChipPill(
                            label: 'Todas',
                            selected: viewModel.transferFilter == null,
                            onTap: () => viewModel.setTransferFilter(null),
                          ),
                          ...TransferStatus.values.map(
                            (status) => Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: _FilterChipPill(
                                label: status.label,
                                selected: viewModel.transferFilter == status,
                                onTap: () =>
                                    viewModel.setTransferFilter(status),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (viewModel.liveNews.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(
                            Icons.rss_feed_rounded,
                            size: 15,
                            color: SofaColors.liveGreen,
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'PLANTÃO AO VIVO (API ESPN)',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: SofaColors.liveGreen,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 92,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: viewModel.liveNews.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, idx) {
                            final item = viewModel.liveNews[idx];
                            return InkWell(
                              onTap: () => _openNewsSheet(context, item),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: 245,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: SofaColors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: SofaColors.liveGreen
                                        .withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${item.source} • ${item.publishedLabel}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: SofaColors.ratingElite,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item.headline,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: SofaColors.textPrimary,
                                        height: 1.25,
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
                  ],
                ),
              ),
            ),
            if (transfers.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    'Nenhuma transferência encontrada.',
                    style: TextStyle(color: SofaColors.textSecondary),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                sliver: SliverList.separated(
                  itemCount: transfers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final deal = transfers[index];
                    final player = viewModel.playerById(deal.playerId);
                    if (player == null) return const SizedBox.shrink();
                    final fromClub = viewModel.clubById(deal.fromClubId);
                    final toClub = viewModel.clubById(deal.toClubId);

                    return _TransferCard(
                      deal: deal,
                      player: player,
                      fromClub: fromClub,
                      toClub: toClub,
                      onTap: () => onPlayerTap(player),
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

  void _openNewsSheet(BuildContext context, TransferNewsItem item) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: SofaColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${item.source} • ${item.publishedLabel}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: SofaColors.liveGreen,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.headline,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w900,
                color: SofaColors.textPrimary,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              item.description,
              style: const TextStyle(
                fontSize: 13.5,
                color: SofaColors.textSecondary,
                height: 1.45,
              ),
            ),
            if (item.linkUrl != null && item.linkUrl!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Fonte: ${item.linkUrl}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: SofaColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openSimulateSheet(BuildContext context) {
    final players = viewModel.allPlayers;
    final clubs = viewModel.clubs;
    var selectedPlayerId = players.first.id;
    var selectedToClubId = clubs.firstWhere((c) => c.id != players.first.clubId).id;
    var selectedStatus = TransferStatus.rumor;
    var feeMillions = 85.0;
    var probability = 70;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SofaColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Registrar / Simular Transferência',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: SofaColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: selectedPlayerId,
                    decoration: const InputDecoration(labelText: 'Jogador'),
                    dropdownColor: SofaColors.surfaceElevated,
                    items: players
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(
                              '${p.name} (${SofaColors.formatEuroMillions(p.marketValueMillions)})',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedPlayerId = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedToClubId,
                    decoration: const InputDecoration(labelText: 'Clube Destino'),
                    dropdownColor: SofaColors.surfaceElevated,
                    items: clubs
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text('${c.name} (${c.country})'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedToClubId = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<TransferStatus>(
                    initialValue: selectedStatus,
                    decoration: const InputDecoration(labelText: 'Status'),
                    dropdownColor: SofaColors.surfaceElevated,
                    items: TransferStatus.values
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text(s.label),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedStatus = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  if (selectedStatus != TransferStatus.freeAgent) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Valor da Negociação',
                          style: TextStyle(color: SofaColors.textSecondary),
                        ),
                        Text(
                          SofaColors.formatEuroMillions(feeMillions),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: SofaColors.liveGreen,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: feeMillions,
                      min: 5,
                      max: 250,
                      divisions: 49,
                      onChanged: (v) => setModalState(() => feeMillions = v),
                    ),
                  ],
                  if (selectedStatus == TransferStatus.rumor) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Probabilidade do Rumor',
                          style: TextStyle(color: SofaColors.textSecondary),
                        ),
                        Text(
                          '$probability%',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: SofaColors.rumorAmber,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: probability.toDouble(),
                      min: 10,
                      max: 95,
                      divisions: 17,
                      onChanged: (v) =>
                          setModalState(() => probability = v.round()),
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        viewModel.addTransferSimulation(
                          playerId: selectedPlayerId,
                          toClubId: selectedToClubId,
                          feeMillions: feeMillions,
                          status: selectedStatus,
                          probabilityPercent: probability,
                        );
                        Navigator.of(context).pop();
                      },
                      child: const Text('Adicionar à Central de Mercado'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: SofaColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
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
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? SofaColors.primary : SofaColors.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? SofaColors.primary : SofaColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? Colors.white : SofaColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _TransferCard extends StatelessWidget {
  const _TransferCard({
    required this.deal,
    required this.player,
    required this.fromClub,
    required this.toClub,
    required this.onTap,
  });

  final TransferDeal deal;
  final Player player;
  final Club fromClub;
  final Club toClub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final feeVsMarket = deal.feeMillions > 0
        ? deal.feeMillions - player.marketValueMillions
        : 0.0;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: SofaColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: SofaColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: status badge + date + source
            Row(
              children: [
                TransferStatusBadge(status: deal.status),
                const SizedBox(width: 8),
                Text(
                  deal.dateLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    color: SofaColors.textMuted,
                  ),
                ),
                const Spacer(),
                Text(
                  deal.source,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: SofaColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Player identity & rating
            Row(
              children: [
                PlayerAvatar(player: player, club: fromClub, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${player.flag} ${player.name}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: SofaColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${player.position.fullLabel} • ${player.age} anos • Valor: ${SofaColors.formatEuroMillions(player.marketValueMillions)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: SofaColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                RatingPill(rating: player.sofascoreRating),
              ],
            ),
            const SizedBox(height: 12),
            // Club Origin -> Arrow + Fee -> Club Destination
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: SofaColors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        ClubBadge(club: fromClub, size: 28),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            fromClub.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: SofaColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Column(
                      children: [
                        Text(
                          deal.feeLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: SofaColors.liveGreen,
                          ),
                        ),
                        const Icon(
                          Icons.east_rounded,
                          size: 18,
                          color: SofaColors.primary,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(
                            toClub.name,
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: SofaColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ClubBadge(club: toClub, size: 28),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              deal.headline,
              style: const TextStyle(
                fontSize: 12.5,
                color: SofaColors.textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 10),
            // Probability bar (for rumors/loans) or Market Value comparison
            if (deal.status == TransferStatus.rumor ||
                deal.probabilityPercent < 100) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Termômetro de Probabilidade',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: SofaColors.textSecondary,
                    ),
                  ),
                  Text(
                    '${deal.probabilityPercent}%',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      color: deal.probabilityPercent >= 70
                          ? SofaColors.liveGreen
                          : SofaColors.rumorAmber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: deal.probabilityPercent / 100,
                  minHeight: 6,
                  backgroundColor: SofaColors.border,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    deal.probabilityPercent >= 70
                        ? SofaColors.liveGreen
                        : SofaColors.rumorAmber,
                  ),
                ),
              ),
            ] else if (deal.feeMillions > 0) ...[
              Row(
                children: [
                  Icon(
                    feeVsMarket <= 0
                        ? Icons.verified_rounded
                        : Icons.local_fire_department_rounded,
                    size: 14,
                    color: feeVsMarket <= 0
                        ? SofaColors.liveGreen
                        : SofaColors.rumorAmber,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    feeVsMarket <= 0
                        ? 'Oportunidade: taxa ${SofaColors.formatEuroMillions(feeVsMarket.abs())} abaixo do valor de mercado atual'
                        : 'Ágio de ${SofaColors.formatEuroMillions(feeVsMarket)} sobre o valor de mercado atual',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: feeVsMarket <= 0
                          ? SofaColors.liveGreen
                          : SofaColors.rumorAmber,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
