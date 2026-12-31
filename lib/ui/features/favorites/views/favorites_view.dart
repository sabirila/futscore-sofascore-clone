import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';
import 'package:sofascore_clone/ui/core/theme/sofa_theme.dart';
import 'package:sofascore_clone/ui/core/widgets/sofa_widgets.dart';
import 'package:sofascore_clone/ui/features/shell/view_models/app_view_model.dart';

class FavoritesView extends StatelessWidget {
  const FavoritesView({
    super.key,
    required this.viewModel,
    required this.onMatchTap,
    required this.onPlayerTap,
  });

  final AppViewModel viewModel;
  final void Function(FootballMatch match) onMatchTap;
  final void Function(Player player) onPlayerTap;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final favMatches = viewModel.favoriteMatches;
        final favPlayers = viewModel.allPlayers
            .where((p) => viewModel.isPlayerFavorite(p.id))
            .toList();
        final favClubs = viewModel.clubs
            .where((c) => viewModel.isClubFavorite(c.id))
            .toList();
        final suggestedClubs = [
          ...favClubs,
          ...viewModel.clubs.where((c) => !viewModel.isClubFavorite(c.id)),
        ].take(12);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            _sectionTitle('JOGADORES MONITORADOS (VALOR & MERCADO)', favPlayers.length),
            const SizedBox(height: 8),
            if (favPlayers.isEmpty)
              _emptyHint('Toque na estrela no perfil de um jogador para monitorar seu valor.')
            else
              ...favPlayers.map((player) {
                final club = viewModel.clubById(player.clubId);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () => onPlayerTap(player),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: SofaColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: SofaColors.border),
                      ),
                      child: Row(
                        children: [
                          PlayerAvatar(player: player, club: club, size: 42),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${player.flag} ${player.name}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: SofaColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                MarketDeltaChip(
                                  deltaMillions: player.valueDeltaMillions,
                                  deltaPercent: player.valueDeltaPercent,
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                SofaColors.formatEuroMillions(
                                  player.marketValueMillions,
                                ),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: SofaColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              RatingPill(
                                rating: player.sofascoreRating,
                                compact: true,
                              ),
                            ],
                          ),
                          IconButton(
                            onPressed: () =>
                                viewModel.toggleFavoritePlayer(player.id),
                            icon: const Icon(
                              Icons.star_rounded,
                              color: SofaColors.rumorAmber,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 16),
            _sectionTitle('PARTIDAS FAVORITAS', favMatches.length),
            const SizedBox(height: 8),
            if (favMatches.isEmpty)
              _emptyHint('Favorite partidas na aba Jogos para acompanhar rapidamente.')
            else
              ...favMatches.map((match) {
                final home = viewModel.clubById(match.homeClubId);
                final away = viewModel.clubById(match.awayClubId);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () => onMatchTap(match),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: SofaColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: SofaColors.border),
                      ),
                      child: Row(
                        children: [
                          ClubBadge(club: home, size: 28),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${home.shortName} ${match.homeScore} - ${match.awayScore} ${away.shortName}',
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: SofaColors.textPrimary,
                              ),
                            ),
                          ),
                          ClubBadge(club: away, size: 28),
                          const SizedBox(width: 10),
                          if (match.isLive)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: SofaColors.liveGreen.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                "${match.minute}'",
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: SofaColors.liveGreen,
                                ),
                              ),
                            ),
                          IconButton(
                            onPressed: () =>
                                viewModel.toggleFavoriteMatch(match.id),
                            icon: const Icon(
                              Icons.star_rounded,
                              color: SofaColors.rumorAmber,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 16),
            _sectionTitle('CLUBES SEGUIDOS', favClubs.length),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: suggestedClubs.map((club) {
                final isFav = viewModel.isClubFavorite(club.id);
                return InkWell(
                  onTap: () => viewModel.toggleFavoriteClub(club.id),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isFav
                          ? SofaColors.primary.withValues(alpha: 0.2)
                          : SofaColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isFav ? SofaColors.primary : SofaColors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ClubBadge(club: club, size: 22),
                        const SizedBox(width: 7),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              club.name,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: SofaColors.textPrimary,
                              ),
                            ),
                            if (club.squadValueMillions > 0) Text(
                              SofaColors.formatEuroMillions(
                                club.squadValueMillions,
                              ),
                              style: const TextStyle(
                                fontSize: 10,
                                color: SofaColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }

  Widget _sectionTitle(String title, int count) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            color: SofaColors.textSecondary,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: SofaColors.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: SofaColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _emptyHint(String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SofaColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SofaColors.border),
      ),
      child: Text(
        text,
        style: const TextStyle(color: SofaColors.textSecondary, fontSize: 12.5),
      ),
    );
  }
}
