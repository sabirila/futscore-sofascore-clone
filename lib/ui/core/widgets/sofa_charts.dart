import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:sofascore_clone/domain/models/football_models.dart';
import 'package:sofascore_clone/ui/core/theme/sofa_theme.dart';

/// Compact sparkline used inside Market Value ranking rows.
class MarketValueSparkline extends StatelessWidget {
  const MarketValueSparkline({
    super.key,
    required this.points,
    required this.isPositive,
    this.width = 64,
    this.height = 28,
  });

  final List<MarketValuePoint> points;
  final bool isPositive;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _SparklinePainter(
          values: points.map((p) => p.valueMillions).toList(),
          color: isPositive ? SofaColors.liveGreen : SofaColors.ratingLow,
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final range = (maxVal - minVal).abs() < 0.01 ? 1.0 : (maxVal - minVal);

    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = (i / (values.length - 1)) * size.width;
      final norm = (values[i] - minVal) / range;
      final y = size.height - (norm * (size.height - 6)) - 3;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, stroke);

    final lastNorm = (values.last - minVal) / range;
    final lastY = size.height - (lastNorm * (size.height - 6)) - 3;
    canvas.drawCircle(Offset(size.width, lastY), 2.8, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}

/// Interactive Market Value history line chart for Player Profile.
class MarketValueHistoryChart extends StatefulWidget {
  const MarketValueHistoryChart({
    super.key,
    required this.points,
    this.accentColor = SofaColors.primary,
  });

  final List<MarketValuePoint> points;
  final Color accentColor;

  @override
  State<MarketValueHistoryChart> createState() =>
      _MarketValueHistoryChartState();
}

class _MarketValueHistoryChartState extends State<MarketValueHistoryChart> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.points.isEmpty ? 0 : widget.points.length - 1;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) {
      return const SizedBox.shrink();
    }
    final active = widget.points[_selectedIndex.clamp(0, widget.points.length - 1)];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  SofaColors.formatEuroMillions(active.valueMillions),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: SofaColors.textPrimary,
                  ),
                ),
                Text(
                  'Período ${active.label} • Clube: ${active.clubShortName}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: SofaColors.textSecondary,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: widget.accentColor.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Toque nos anos',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: widget.accentColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 150,
          width: double.infinity,
          child: CustomPaint(
            painter: _MarketChartPainter(
              points: widget.points,
              selectedIndex: _selectedIndex,
              color: widget.accentColor,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(widget.points.length, (i) {
            final point = widget.points[i];
            final selected = i == _selectedIndex;
            return InkWell(
              onTap: () => setState(() => _selectedIndex = i),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: selected
                      ? widget.accentColor.withValues(alpha: 0.22)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selected ? widget.accentColor : Colors.transparent,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      point.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w500,
                        color: selected
                            ? SofaColors.textPrimary
                            : SofaColors.textSecondary,
                      ),
                    ),
                    Text(
                      point.clubShortName,
                      style: const TextStyle(
                        fontSize: 9,
                        color: SofaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _MarketChartPainter extends CustomPainter {
  const _MarketChartPainter({
    required this.points,
    required this.selectedIndex,
    required this.color,
  });

  final List<MarketValuePoint> points;
  final int selectedIndex;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final values = points.map((p) => p.valueMillions).toList();
    final minVal = math.max(0.0, values.reduce(math.min) * 0.8);
    final maxVal = values.reduce(math.max) * 1.12;
    final range = (maxVal - minVal).abs() < 1 ? 1.0 : maxVal - minVal;

    const topPad = 14.0;
    const bottomPad = 14.0;
    const horizPad = 16.0;
    final drawW = size.width - horizPad * 2;
    final drawH = size.height - topPad - bottomPad;

    // Horizontal gridlines
    final gridPaint = Paint()
      ..color = SofaColors.border.withValues(alpha: 0.65)
      ..strokeWidth = 1;
    for (var g = 0; g <= 3; g++) {
      final y = topPad + (drawH * g / 3);
      canvas.drawLine(Offset(horizPad, y), Offset(size.width - horizPad, y), gridPaint);
    }

    final offsets = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = horizPad + (i / (points.length - 1)) * drawW;
      final norm = (values[i] - minVal) / range;
      final y = topPad + drawH - (norm * drawH);
      offsets.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 1; i < offsets.length; i++) {
      final prev = offsets[i - 1];
      final curr = offsets[i];
      final midX = (prev.dx + curr.dx) / 2;
      linePath.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(offsets.last.dx, topPad + drawH)
      ..lineTo(offsets.first.dx, topPad + drawH)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.34),
          color.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, topPad, size.width, drawH));
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, strokePaint);

    for (var i = 0; i < offsets.length; i++) {
      final pt = offsets[i];
      final isSel = i == selectedIndex;
      if (isSel) {
        canvas.drawLine(
          Offset(pt.dx, topPad),
          Offset(pt.dx, topPad + drawH),
          Paint()
            ..color = color.withValues(alpha: 0.4)
            ..strokeWidth = 1.2,
        );
        canvas.drawCircle(
          pt,
          8,
          Paint()..color = color.withValues(alpha: 0.28),
        );
      }
      canvas.drawCircle(
        pt,
        isSel ? 5 : 3.5,
        Paint()..color = isSel ? Colors.white : color,
      );
      if (isSel) {
        canvas.drawCircle(
          pt,
          3.2,
          Paint()..color = color,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MarketChartPainter oldDelegate) =>
      oldDelegate.selectedIndex != selectedIndex || oldDelegate.points != points;
}

/// Iconic SofaScore Attack Momentum bar chart.
class AttackMomentumChart extends StatelessWidget {
  const AttackMomentumChart({
    super.key,
    required this.momentum,
    required this.homeColor,
    required this.awayColor,
    required this.homeShortName,
    required this.awayShortName,
  });

  final List<double> momentum;
  final Color homeColor;
  final Color awayColor;
  final String homeShortName;
  final String awayShortName;

  @override
  Widget build(BuildContext context) {
    if (momentum.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            'Gráfico de pressão disponível quando a bola rolar',
            style: TextStyle(color: SofaColors.textSecondary, fontSize: 12),
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _legendDot(homeShortName, homeColor),
            const Text(
              'PRESSÃO DE ATAQUE (SOFASCORE)',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: SofaColors.textSecondary,
                letterSpacing: 0.6,
              ),
            ),
            _legendDot(awayShortName, awayColor),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 86,
          width: double.infinity,
          child: CustomPaint(
            painter: _MomentumPainter(
              momentum: momentum,
              homeColor: homeColor,
              awayColor: awayColor,
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('0\'', style: TextStyle(fontSize: 10, color: SofaColors.textMuted)),
            Text('INT', style: TextStyle(fontSize: 10, color: SofaColors.textMuted)),
            Text('90\'', style: TextStyle(fontSize: 10, color: SofaColors.textMuted)),
          ],
        ),
      ],
    );
  }

  Widget _legendDot(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: SofaColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _MomentumPainter extends CustomPainter {
  const _MomentumPainter({
    required this.momentum,
    required this.homeColor,
    required this.awayColor,
  });

  final List<double> momentum;
  final Color homeColor;
  final Color awayColor;

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    canvas.drawLine(
      Offset(0, midY),
      Offset(size.width, midY),
      Paint()
        ..color = SofaColors.border
        ..strokeWidth = 1.2,
    );

    final slotW = size.width / momentum.length;
    final barW = math.max(2.0, slotW * 0.68);
    for (var i = 0; i < momentum.length; i++) {
      final val = momentum[i].clamp(-100.0, 100.0);
      final barH = (val.abs() / 100.0) * (midY - 4);
      final x = i * slotW + (slotW - barW) / 2;
      final isHome = val >= 0;
      final rect = isHome
          ? Rect.fromLTWH(x, midY - barH, barW, barH)
          : Rect.fromLTWH(x, midY, barW, barH);
      final paint = Paint()..color = isHome ? homeColor : awayColor;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MomentumPainter oldDelegate) =>
      oldDelegate.momentum != momentum;
}

/// Iconic SofaScore 5-axis Attribute Pentagon (supports 1 or 2 players).
class AttributeRadarChart extends StatelessWidget {
  const AttributeRadarChart({
    super.key,
    required this.primary,
    this.secondary,
    this.primaryColor = SofaColors.ratingElite,
    this.secondaryColor = SofaColors.rumorAmber,
    this.size = 210,
  });

  final PlayerAttributes primary;
  final PlayerAttributes? secondary;
  final Color primaryColor;
  final Color secondaryColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RadarPainter(
          primary: primary,
          secondary: secondary,
          primaryColor: primaryColor,
          secondaryColor: secondaryColor,
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  const _RadarPainter({
    required this.primary,
    required this.secondary,
    required this.primaryColor,
    required this.secondaryColor,
  });

  final PlayerAttributes primary;
  final PlayerAttributes? secondary;
  final Color primaryColor;
  final Color secondaryColor;

  static const _labels = ['ATA', 'TEC', 'TAT', 'DEF', 'CRI'];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.34;

    final gridPaint = Paint()
      ..color = SofaColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (var ring = 1; ring <= 4; ring++) {
      final r = radius * (ring / 4);
      final path = Path();
      for (var i = 0; i < 5; i++) {
        final angle = -math.pi / 2 + i * (2 * math.pi / 5);
        final pt = Offset(
          center.dx + r * math.cos(angle),
          center.dy + r * math.sin(angle),
        );
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    for (var i = 0; i < 5; i++) {
      final angle = -math.pi / 2 + i * (2 * math.pi / 5);
      final outer = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      canvas.drawLine(center, outer, gridPaint);

      final labelPt = Offset(
        center.dx + (radius + 22) * math.cos(angle),
        center.dy + (radius + 18) * math.sin(angle),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: _labels[i],
          style: const TextStyle(
            color: SofaColors.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(labelPt.dx - tp.width / 2, labelPt.dy - tp.height / 2));
    }

    void drawPolygon(PlayerAttributes attrs, Color c) {
      final vals = [
        attrs.attacking,
        attrs.technical,
        attrs.tactical,
        attrs.defending,
        attrs.creativity,
      ];
      final path = Path();
      for (var i = 0; i < 5; i++) {
        final angle = -math.pi / 2 + i * (2 * math.pi / 5);
        final r = radius * (vals[i] / 100.0);
        final pt = Offset(
          center.dx + r * math.cos(angle),
          center.dy + r * math.sin(angle),
        );
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, Paint()..color = c.withValues(alpha: 0.25));
      canvas.drawPath(
        path,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    if (secondary != null) {
      drawPolygon(secondary!, secondaryColor);
    }
    drawPolygon(primary, primaryColor);
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.secondary != secondary;
}

/// SofaScore-style Tactical Football Pitch with clickable player ratings.
class TacticalPitchView extends StatelessWidget {
  const TacticalPitchView({
    super.key,
    required this.homeClub,
    required this.awayClub,
    required this.homeLineup,
    required this.awayLineup,
    required this.onPlayerTap,
  });

  final Club homeClub;
  final Club awayClub;
  final List<LineupPlayer> homeLineup;
  final List<LineupPlayer> awayLineup;
  final void Function(String playerId) onPlayerTap;

  @override
  Widget build(BuildContext context) {
    if (homeLineup.isEmpty && awayLineup.isEmpty) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: SofaColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: SofaColors.border),
        ),
        child: const Center(
          child: Text(
            'Escalações oficiais divulgadas 1 hora antes da partida.',
            style: TextStyle(color: SofaColors.textSecondary, fontSize: 13),
          ),
        ),
      );
    }

    return AspectRatio(
      aspectRatio: 0.62,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _PitchPainter()),
                ),
                ...homeLineup.map(
                  (p) => _buildNode(p, homeClub, w, h),
                ),
                ...awayLineup.map(
                  (p) => _buildNode(p, awayClub, w, h),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildNode(LineupPlayer p, Club club, double w, double h) {
    final left = (p.x * w - 34).clamp(2.0, w - 68);
    final top = (p.y * h - 24).clamp(4.0, h - 48);
    final brightness = ThemeData.estimateBrightnessForColor(club.primaryColor);
    final numColor =
        brightness == Brightness.dark ? Colors.white : const Color(0xFF0F172A);

    return Positioned(
      left: left,
      top: top,
      width: 68,
      child: GestureDetector(
        onTap: p.playerId == null ? null : () => onPlayerTap(p.playerId!),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: club.primaryColor,
                    border: Border.all(
                      color: p.playerId != null
                          ? Colors.white
                          : club.secondaryColor,
                      width: p.playerId != null ? 2 : 1.4,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black45,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      '${p.shirtNumber}',
                      style: TextStyle(
                        color: numColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                if (p.rating > 0) Positioned(
                  right: -12,
                  top: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: SofaColors.ratingColor(p.rating),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      p.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        color: Color(0xFF090D12),
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                if (p.goals > 0)
                  Positioned(
                    left: -8,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.sports_soccer,
                        size: 10,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                if (p.hasYellow)
                  Positioned(
                    left: -6,
                    bottom: -2,
                    child: Container(
                      width: 7,
                      height: 10,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFACC15),
                        borderRadius: BorderRadius.circular(1.5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                p.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Striped grass pitch
    const stripeCount = 10;
    final stripeH = size.height / stripeCount;
    for (var i = 0; i < stripeCount; i++) {
      final paint = Paint()
        ..color = i.isEven
            ? const Color(0xFF155E34)
            : const Color(0xFF186A3B);
      canvas.drawRect(
        Rect.fromLTWH(0, i * stripeH, size.width, stripeH + 1),
        paint,
      );
    }

    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    const pad = 10.0;
    final pitchRect = Rect.fromLTWH(
      pad,
      pad,
      size.width - pad * 2,
      size.height - pad * 2,
    );
    canvas.drawRect(pitchRect, linePaint);

    // Halfway line & center circle
    canvas.drawLine(
      Offset(pad, size.height / 2),
      Offset(size.width - pad, size.height / 2),
      linePaint,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.14,
      linePaint,
    );

    // Top & bottom penalty boxes
    final boxW = size.width * 0.52;
    final boxH = size.height * 0.13;
    canvas.drawRect(
      Rect.fromLTWH((size.width - boxW) / 2, pad, boxW, boxH),
      linePaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        (size.width - boxW) / 2,
        size.height - pad - boxH,
        boxW,
        boxH,
      ),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
