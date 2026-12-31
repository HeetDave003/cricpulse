import 'package:flutter/material.dart';
import '../../core/theme.dart';

class TeamCrest extends StatelessWidget {
  const TeamCrest({
    super.key,
    required this.shortName,
    required this.colorHex,
    this.size = 54,
  });

  final String shortName;
  final String colorHex;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = CricColors.fromHex(colorHex);
    final fg = CricColors.contrastOn(color);
    final label = shortName.length > 3 ? shortName.substring(0, 3) : shortName;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.30),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, 0.25) ?? color,
            color,
            Color.lerp(color, const Color(0xFF050608), 0.42) ?? color,
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.22),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.44),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: CricText.display(
          size * 0.35,
          color: fg,
          letterSpacing: 0.9,
        ),
      ),
    );
  }
}

class PulsingLiveBadge extends StatefulWidget {
  const PulsingLiveBadge({super.key, this.label = 'LIVE'});

  final String label;

  @override
  State<PulsingLiveBadge> createState() => _PulsingLiveBadgeState();
}

class _PulsingLiveBadgeState extends State<PulsingLiveBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: CricColors.liveRed.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: CricColors.liveRed.withValues(alpha: 0.72)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final scale = 0.8 + (_ctrl.value * 0.4);
              return Container(
                width: 8,
                height: 8,
                transformAlignment: Alignment.center,
                transform: Matrix4.diagonal3Values(scale, scale, 1),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: CricColors.liveRed,
                  boxShadow: [
                    BoxShadow(
                      color: CricColors.liveRed
                          .withValues(alpha: 0.4 + _ctrl.value * 0.5),
                      blurRadius: 10,
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(width: 6),
          Text(
            widget.label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
              color: Color(0xFFFFCFD6),
            ),
          ),
        ],
      ),
    );
  }
}

class BallSphere extends StatelessWidget {
  const BallSphere({
    super.key,
    required this.badge,
    required this.category,
    this.size = 38,
  });

  final String badge;
  final dynamic category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final name = category.toString().split('.').last;
    final (List<Color> grad, Color border, Color fg) = switch (name) {
      'four' => (
          [const Color(0xFF00D4FF), const Color(0xFF0284C7)],
          const Color(0xFF7CE8FF),
          const Color(0xFF031922),
        ),
      'six' => (
          [const Color(0xFFB4FF39), const Color(0xFF00C853)],
          const Color(0xFFE0FF99),
          CricColors.onPrimary,
        ),
      'wicket' => (
          [const Color(0xFFFF4D63), const Color(0xFFB91C2E)],
          const Color(0xFFFFA1AD),
          Colors.white,
        ),
      'extra' => (
          [const Color(0xFFB06EFF), const Color(0xFF6D28D9)],
          const Color(0xFFDEC2FF),
          const Color(0xFF190633),
        ),
      'dot' => (
          [const Color(0xFF2A2F38), const Color(0xFF1A1D22)],
          const Color(0xFF47505E),
          CricColors.textMuted,
        ),
      _ => (
          [const Color(0xFF2F3540), const Color(0xFF1D2128)],
          CricColors.emerald.withValues(alpha: 0.45),
          CricColors.textPrimary,
        ),
    };

    return Container(
      constraints: BoxConstraints(minWidth: size, minHeight: size),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: grad,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border, width: 1.4),
        boxShadow: name == 'four' || name == 'six' || name == 'wicket'
            ? [
                BoxShadow(
                  color: border.withValues(alpha: 0.45),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        badge,
        style: CricText.display(
          badge.length > 2 ? 12 : 16,
          color: fg,
          weight: FontWeight.w900,
        ),
      ),
    );
  }
}
