import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models.dart';

class BroadcastChartsCard extends StatelessWidget {
  const BroadcastChartsCard({
    super.key,
    required this.match,
    required this.inn1,
    required this.inn2,
  });

  final MatchDoc match;
  final ComputedInnings inn1;
  final ComputedInnings inn2;

  @override
  Widget build(BuildContext context) {
    final t1 = match.teamByKey(match.innings1.battingTeam);
    final t2 = match.teamByKey(match.innings2.battingTeam);
    final c1 = CricColors.fromHex(t1.color);
    final c2 = CricColors.fromHex(t2.color);

    return Column(
      children: [
        _ChartContainer(
          title: 'RUN WORM COMPARISON',
          legend1: t1.shortName,
          color1: c1,
          legend2: inn2.overs.isNotEmpty ? t2.shortName : null,
          color2: c2,
          subtitle: 'Cumulative score per over • Red dots mark wickets',
          child: SizedBox(
            height: 175,
            width: double.infinity,
            child: CustomPaint(
              painter: _WormPainter(
                inn1: inn1.overs,
                inn2: inn2.overs,
                c1: c1,
                c2: c2,
                maxOvers: math.max(
                  1,
                  math.max(match.oversPerInnings, math.max(inn1.overs.length, inn2.overs.length)),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ChartContainer(
          title: 'MANHATTAN OVER RUNS',
          legend1: t1.shortName,
          color1: c1,
          legend2: inn2.overs.isNotEmpty ? t2.shortName : null,
          color2: c2,
          subtitle: 'Runs scored each over across innings',
          child: SizedBox(
            height: 175,
            width: double.infinity,
            child: CustomPaint(
              painter: _ManhattanPainter(
                inn1: inn1.overs,
                inn2: inn2.overs,
                c1: c1,
                c2: c2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChartContainer extends StatelessWidget {
  const _ChartContainer({
    required this.title,
    required this.legend1,
    required this.color1,
    this.legend2,
    required this.color2,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String legend1;
  final Color color1;
  final String? legend2;
  final Color color2;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CricColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CricColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: CricColors.textPrimary,
                  ),
                ),
              ),
              _LegendDot(label: legend1, color: color1),
              if (legend2 != null) ...[
                const SizedBox(width: 10),
                _LegendDot(label: legend2!, color: color2),
              ],
            ],
          ),
          const SizedBox(height: 10),
          child,
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 11, color: CricColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 4,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: CricColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _WormPainter extends CustomPainter {
  _WormPainter({
    required this.inn1,
    required this.inn2,
    required this.c1,
    required this.c2,
    required this.maxOvers,
  });

  final List<OverSummary> inn1;
  final List<OverSummary> inn2;
  final Color c1;
  final Color c2;
  final int maxOvers;

  @override
  void paint(Canvas canvas, Size size) {
    const padL = 34.0;
    const padR = 10.0;
    const padT = 10.0;
    const padB = 22.0;
    final iw = size.width - padL - padR;
    final ih = size.height - padT - padB;

    var maxR = 20;
    for (final o in inn1) {
      if (o.cumulativeRuns > maxR) maxR = o.cumulativeRuns;
    }
    for (final o in inn2) {
      if (o.cumulativeRuns > maxR) maxR = o.cumulativeRuns;
    }
    final ceilR = ((maxR + 9) ~/ 10) * 10;

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1;

    for (var i = 0; i <= 4; i++) {
      final y = padT + ih - (i / 4.0) * ih;
      canvas.drawLine(Offset(padL, y), Offset(size.width - padR, y), gridPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: '${(ceilR * i / 4).round()}',
          style: const TextStyle(color: CricColors.textMuted, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(padL - tp.width - 6, y - tp.height / 2));
    }

    Offset pt(int ov, int runs) => Offset(
          padL + (ov / maxOvers) * iw,
          padT + ih - (runs / ceilR) * ih,
        );

    void drawSeries(List<OverSummary> overs, Color color) {
      if (overs.isEmpty) return;
      final path = Path()..moveTo(pt(0, 0).dx, pt(0, 0).dy);
      for (final o in overs) {
        final p = pt(o.overNumber, o.cumulativeRuns);
        path.lineTo(p.dx, p.dy);
      }

      final area = Path.from(path)
        ..lineTo(pt(overs.last.overNumber, 0).dx, padT + ih)
        ..lineTo(padL, padT + ih)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.25),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(padL, padT, iw, ih));
      canvas.drawPath(area, fillPaint);

      final linePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, linePaint);

      for (final o in overs) {
        final p = pt(o.overNumber, o.cumulativeRuns);
        canvas.drawCircle(
          p,
          o.wickets > 0 ? 4.8 : 2.8,
          Paint()..color = o.wickets > 0 ? CricColors.crimson : color,
        );
        if (o.wickets > 0) {
          canvas.drawCircle(
            p,
            4.8,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4
              ..color = CricColors.bg,
          );
        }
      }
    }

    drawSeries(inn1, c1);
    drawSeries(inn2, c2);

    for (var ov = 1; ov <= maxOvers; ov++) {
      if (maxOvers > 10 && ov % (maxOvers ~/ 5) != 0 && ov != maxOvers) continue;
      final x = pt(ov, 0).dx;
      final tp = TextPainter(
        text: TextSpan(
          text: '$ov',
          style: const TextStyle(color: CricColors.textMuted, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, size.height - 15));
    }
  }

  @override
  bool shouldRepaint(covariant _WormPainter old) => true;
}

class _ManhattanPainter extends CustomPainter {
  _ManhattanPainter({
    required this.inn1,
    required this.inn2,
    required this.c1,
    required this.c2,
  });

  final List<OverSummary> inn1;
  final List<OverSummary> inn2;
  final Color c1;
  final Color c2;

  @override
  void paint(Canvas canvas, Size size) {
    const padL = 30.0;
    const padR = 8.0;
    const padT = 14.0;
    const padB = 22.0;
    final iw = size.width - padL - padR;
    final ih = size.height - padT - padB;

    final slots = math.max(1, math.max(inn1.length, inn2.length));
    var maxRuns = 12;
    for (final o in inn1) {
      if (o.runs > maxRuns) maxRuns = o.runs;
    }
    for (final o in inn2) {
      if (o.runs > maxRuns) maxRuns = o.runs;
    }
    final ceil = ((maxRuns + 3) ~/ 4) * 4;

    final gridPaint = Paint()..color = Colors.white.withValues(alpha: 0.08);
    for (var i = 0; i <= 4; i++) {
      final y = padT + ih - (i / 4.0) * ih;
      canvas.drawLine(Offset(padL, y), Offset(size.width - padR, y), gridPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: '${(ceil * i / 4).round()}',
          style: const TextStyle(color: CricColors.textMuted, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(padL - tp.width - 5, y - tp.height / 2));
    }

    final slotW = iw / slots;
    final has2 = inn2.isNotEmpty;
    final barW = (has2 ? slotW * 0.35 : slotW * 0.56).clamp(6.0, 22.0);
    final baseY = padT + ih;

    for (var idx = 0; idx < slots; idx++) {
      final ovNo = idx + 1;
      OverSummary? o1;
      for (final o in inn1) {
        if (o.overNumber == ovNo) o1 = o;
      }
      OverSummary? o2;
      for (final o in inn2) {
        if (o.overNumber == ovNo) o2 = o;
      }
      final cx = padL + idx * slotW + slotW / 2;

      if (o1 != null) {
        final h = math.max(3.0, (o1.runs / ceil) * ih);
        final rect = RRect.fromRectAndCorners(
          Rect.fromLTWH(has2 ? cx - barW - 1 : cx - barW / 2, baseY - h, barW, h),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        );
        canvas.drawRRect(
          rect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color.lerp(c1, Colors.white, 0.2) ?? c1, c1],
            ).createShader(rect.outerRect),
        );
        if (o1.wickets > 0) {
          canvas.drawCircle(
            Offset(rect.center.dx, baseY - h - 6),
            3.6,
            Paint()..color = CricColors.crimson,
          );
        }
      }

      if (o2 != null) {
        final h = math.max(3.0, (o2.runs / ceil) * ih);
        final rect = RRect.fromRectAndCorners(
          Rect.fromLTWH(cx + 1, baseY - h, barW, h),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        );
        canvas.drawRRect(
          rect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color.lerp(c2, Colors.white, 0.2) ?? c2, c2],
            ).createShader(rect.outerRect),
        );
        if (o2.wickets > 0) {
          canvas.drawCircle(
            Offset(rect.center.dx, baseY - h - 6),
            3.6,
            Paint()..color = CricColors.crimson,
          );
        }
      }

      final tp = TextPainter(
        text: TextSpan(
          text: '$ovNo',
          style: const TextStyle(color: CricColors.textMuted, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, size.height - 15));
    }
  }

  @override
  bool shouldRepaint(covariant _ManhattanPainter old) => true;
}
