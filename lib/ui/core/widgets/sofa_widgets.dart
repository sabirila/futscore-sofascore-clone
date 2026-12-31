import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/data/services/media_lookup.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';
import 'package:sofascore_clone/ui/core/theme/sofa_theme.dart';

class ClubBadge extends StatelessWidget {
  const ClubBadge({
    super.key,
    required this.club,
    this.size = 32,
  });

  final Club club;
  final double size;

  @override
  Widget build(BuildContext context) {
    final brightness = ThemeData.estimateBrightnessForColor(club.primaryColor);
    final textColor =
        brightness == Brightness.dark ? Colors.white : const Color(0xFF0F172A);

    final painted = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ShieldPainter(
          primary: club.primaryColor,
          secondary: club.secondaryColor,
        ),
        child: Center(
          child: Padding(
            padding: EdgeInsets.only(bottom: size * 0.08),
            child: Text(
              club.shortName,
              style: TextStyle(
                color: textColor,
                fontSize: size * 0.27,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ),
      ),
    );

    // Escudo oficial quando disponível; o desenhado fica como reserva.
    return ListenableBuilder(
      listenable: MediaLookup.instance,
      builder: (context, _) {
        final url = club.logoUrl ?? MediaLookup.instance.clubLogo(club.name);
        if (url == null) return painted;
        return Image.network(
          url,
          width: size,
          height: size,
          fit: BoxFit.contain,
          cacheWidth: (size * 3).round(),
          errorBuilder: (_, _, _) => painted,
          frameBuilder: (_, child, frame, _) => frame == null ? painted : child,
        );
      },
    );
  }
}

class _ShieldPainter extends CustomPainter {
  const _ShieldPainter({required this.primary, required this.secondary});

  final Color primary;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.5, size.height * 0.04)
      ..lineTo(size.width * 0.92, size.height * 0.20)
      ..lineTo(size.width * 0.86, size.height * 0.64)
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 0.88,
        size.width * 0.5,
        size.height * 0.96,
      )
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.88,
        size.width * 0.14,
        size.height * 0.64,
      )
      ..lineTo(size.width * 0.08, size.height * 0.20)
      ..close();

    final fillPaint = Paint()..color = primary;
    canvas.drawPath(path, fillPaint);

    // Subtle diagonal accent stripe inside shield
    canvas.save();
    canvas.clipPath(path);
    final stripePaint = Paint()..color = secondary.withValues(alpha: 0.28);
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.52, 0, size.width * 0.5, size.height),
      stripePaint,
    );
    canvas.restore();

    final borderPaint = Paint()
      ..color = secondary.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.06;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _ShieldPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.secondary != secondary;
}

class RatingPill extends StatelessWidget {
  const RatingPill({
    super.key,
    required this.rating,
    this.compact = false,
  });

  final double rating;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bg = SofaColors.ratingColor(rating);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        rating.toStringAsFixed(1),
        style: TextStyle(
          color: const Color(0xFF0A0D12),
          fontSize: compact ? 11 : 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class TransferStatusBadge extends StatelessWidget {
  const TransferStatusBadge({super.key, required this.status});

  final TransferStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      TransferStatus.confirmed => SofaColors.liveGreen,
      TransferStatus.rumor => SofaColors.rumorAmber,
      TransferStatus.loan => SofaColors.loanSky,
      TransferStatus.freeAgent => SofaColors.freePurple,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        status.label.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class MarketDeltaChip extends StatelessWidget {
  const MarketDeltaChip({
    super.key,
    required this.deltaMillions,
    required this.deltaPercent,
    this.compact = false,
  });

  final double deltaMillions;
  final double deltaPercent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isUp = deltaMillions > 0;
    final isFlat = deltaMillions == 0;
    final color = isFlat
        ? SofaColors.textSecondary
        : isUp
            ? SofaColors.liveGreen
            : SofaColors.ratingLow;

    final sign = isUp ? '+' : '';
    final label = isFlat
        ? 'Estável (0%)'
        : compact
            ? '$sign${deltaPercent.toStringAsFixed(0)}%'
            : '$sign€ ${deltaMillions.toStringAsFixed(deltaMillions % 1 == 0 ? 0 : 1)}M ($sign${deltaPercent.toStringAsFixed(1)}%)';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isFlat
              ? Icons.remove
              : isUp
                  ? Icons.trending_up_rounded
                  : Icons.trending_down_rounded,
          size: compact ? 13 : 15,
          color: color,
        ),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: compact ? 11 : 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.player,
    required this.club,
    this.size = 44,
  });

  final Player player;
  final Club club;
  final double size;

  @override
  Widget build(BuildContext context) {
    final parts = player.name.split(' ');
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
        : player.name.substring(0, 2).toUpperCase();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                club.primaryColor.withValues(alpha: 0.9),
                club.secondaryColor.withValues(alpha: 0.85),
              ],
            ),
            border: Border.all(
              color: SofaColors.border,
              width: 1.5,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListenableBuilder(
            listenable: MediaLookup.instance,
            builder: (context, _) {
              final fallback = Center(
                child: Text(
                  initials,
                  style: TextStyle(
                    color:
                        ThemeData.estimateBrightnessForColor(
                              club.primaryColor,
                            ) ==
                            Brightness.dark
                        ? Colors.white
                        : const Color(0xFF0F172A),
                    fontSize: size * 0.34,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              );
              final url = MediaLookup.instance.playerPhoto(
                playerId: player.id,
                name: player.name,
                team: club.name,
              );
              if (url == null) return fallback;
              // Foto do cadastro do TheSportsDB; iniciais como reserva.
              return Image.network(
                '$url/small',
                width: size,
                height: size,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                errorBuilder: (_, _, _) => fallback,
                frameBuilder: (_, child, frame, _) =>
                    frame == null ? fallback : child,
              );
            },
          ),
        ),
        Positioned(
          right: -3,
          bottom: -2,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: SofaColors.surfaceElevated,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: SofaColors.border),
            ),
            child: Text(
              '#${player.shirtNumber}',
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: SofaColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
