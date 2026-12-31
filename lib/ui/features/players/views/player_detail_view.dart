import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';
import 'package:sofascore_clone/ui/core/theme/sofa_theme.dart';
import 'package:sofascore_clone/ui/core/widgets/sofa_charts.dart';
import 'package:sofascore_clone/ui/core/widgets/sofa_widgets.dart';
import 'package:sofascore_clone/ui/features/shell/view_models/app_view_model.dart';

class PlayerDetailView extends StatelessWidget {
  const PlayerDetailView({
    super.key,
    required this.playerId,
    required this.viewModel,
  });

  final String playerId;
  final AppViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final player = viewModel.playerById(playerId);
        if (player == null) {
          return const Scaffold(
            body: Center(child: Text('Jogador não encontrado')),
          );
        }
        final club = viewModel.clubById(player.clubId);
        final isFav = viewModel.isPlayerFavorite(player.id);
        final relatedDeals = viewModel.allTransfers
            .where((t) => t.playerId == player.id)
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(
              player.name,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            actions: [
              IconButton(
                onPressed: () => viewModel.toggleFavoritePlayer(player.id),
                icon: Icon(
                  isFav ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: isFav ? SofaColors.rumorAmber : SofaColors.textSecondary,
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
            children: [
              // Hero Profile Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SofaColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SofaColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        PlayerAvatar(player: player, club: club, size: 60),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${player.flag} ${player.name}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: SofaColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  ClubBadge(club: club, size: 18),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${club.name} • ${player.position.fullLabel}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: SofaColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Contrato até ${player.contractUntil}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: SofaColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            const Text(
                              'NOTA',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: SofaColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            RatingPill(rating: player.sofascoreRating),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _BioMetric(label: 'Idade', value: '${player.age} anos'),
                        _BioMetric(label: 'Altura', value: '${player.heightCm} cm'),
                        _BioMetric(label: 'Pé Pref.', value: player.preferredFoot),
                        _BioMetric(
                          label: 'Pico Mercado',
                          value: SofaColors.formatEuroMillions(
                            player.peakMarketValueMillions,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Market Value Evolution Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SofaColors.surface,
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
                        const Text(
                          'EVOLUÇÃO DO VALOR DE MERCADO',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: SofaColors.textSecondary,
                            letterSpacing: 0.6,
                          ),
                        ),
                        MarketDeltaChip(
                          deltaMillions: player.valueDeltaMillions,
                          deltaPercent: player.valueDeltaPercent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    MarketValueHistoryChart(
                      points: player.valueHistory,
                      accentColor: player.valueDeltaMillions >= 0
                          ? SofaColors.liveGreen
                          : SofaColors.ratingLow,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      player.hasVerifiedValue
                          ? 'Valor atual conferido em fonte pública. '
                                'O histórico do gráfico é ilustrativo.'
                          : 'Valor e histórico de demonstração, não conferidos.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: SofaColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // SofaScore Attribute Radar + Season Stats
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SofaColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SofaColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ATRIBUTOS SOFASCORE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: SofaColors.textSecondary,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: AttributeRadarChart(
                        primary: player.attributes,
                        size: 200,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _AttrBadge('ATA', player.attributes.attacking),
                        _AttrBadge('TEC', player.attributes.technical),
                        _AttrBadge('TAT', player.attributes.tactical),
                        _AttrBadge('DEF', player.attributes.defending),
                        _AttrBadge('CRI', player.attributes.creativity),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Season stats card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SofaColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SofaColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ESTATÍSTICAS NA TEMPORADA',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: SofaColors.textSecondary,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 1.7,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      children: [
                        _StatTile('Jogos', '${player.seasonStats.appearances}'),
                        _StatTile('Gols', '${player.seasonStats.goals}'),
                        _StatTile('Assist.', '${player.seasonStats.assists}'),
                        _StatTile(
                          'xG',
                          player.seasonStats.expectedGoals.toStringAsFixed(1),
                        ),
                        _StatTile(
                          'Passes Dec.',
                          '${player.seasonStats.keyPassesPerGame}/j',
                        ),
                        _StatTile(
                          'Acerto Passe',
                          '${player.seasonStats.passAccuracy}%',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (relatedDeals.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: SofaColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: SofaColors.rumorAmber.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'RADAR DA JANELA DE TRANSFERÊNCIAS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: SofaColors.rumorAmber,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...relatedDeals.map((deal) {
                        final fromC = viewModel.clubById(deal.fromClubId);
                        final toC = viewModel.clubById(deal.toClubId);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  TransferStatusBadge(status: deal.status),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${fromC.shortName} → ${toC.shortName} • ${deal.feeLabel}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      color: SofaColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                deal.headline,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: SofaColors.textSecondary,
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
              const SizedBox(height: 14),
              // Career Transfer History
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SofaColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SofaColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'HISTÓRICO DE TRANSFERÊNCIAS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: SofaColors.textSecondary,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...player.transferHistory.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 64,
                              child: Text(
                                item.dateLabel,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: SofaColors.textMuted,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${item.fromClubName} → ${item.toClubName}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: SofaColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'Valor na época: ${SofaColors.formatEuroMillions(item.marketValueAtTransferMillions)}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: SofaColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: SofaColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                item.feeLabel,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: SofaColors.liveGreen,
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
          ),
        );
      },
    );
  }
}

class _BioMetric extends StatelessWidget {
  const _BioMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: SofaColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 10.5, color: SofaColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _AttrBadge extends StatelessWidget {
  const _AttrBadge(this.label, this.value);

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: value >= 85
                ? SofaColors.ratingElite
                : value >= 70
                    ? SofaColors.ratingGood
                    : SofaColors.textSecondary,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: SofaColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SofaColors.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: SofaColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: SofaColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
