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
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, 0.22) ?? color,
            color,
            Color.lerp(color, Colors.black, 0.28) ?? color,
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.34),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.45),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: CricText.display(
          size * 0.34,
          color: fg,
          letterSpacing: 0.8,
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
      duration: const Duration(milliseconds: 1400),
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
        color: CricColors.liveRed.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: CricColors.liveRed.withValues(alpha: 0.65)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final scale = 0.82 + (_ctrl.value * 0.35);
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
                          .withValues(alpha: 0.35 + _ctrl.value * 0.45),
                      blurRadius: 8,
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
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: Color(0xFFFCA5A5),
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
    this.size = 36,
  });

  final String badge;
  final dynamic category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final name = category.toString().split('.').last;
    final (Color bg, Color border, Color fg) = switch (name) {
      'four' => (
          const Color(0xFF0C4A6E),
          CricColors.sky,
          const Color(0xFFE0F2FE),
        ),
      'six' => (
          const Color(0xFF78350F),
          CricColors.gold,
          const Color(0xFFFEF3C7),
        ),
      'wicket' => (
          const Color(0xFF881337),
          CricColors.crimson,
          const Color(0xFFFFE4E6),
        ),
      'extra' => (
          const Color(0xFF4C1D95),
          CricColors.violet,
          const Color(0xFFEDE9FE),
        ),
      'dot' => (
          CricColors.surface3,
          CricColors.border,
          CricColors.textMuted,
        ),
      _ => (
          const Color(0xFF064E3B),
          CricColors.emerald.withValues(alpha: 0.7),
          const Color(0xFFD1FAE5),
        ),
    };

    return Container(
      constraints: BoxConstraints(minWidth: size, minHeight: size),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border, width: 1.4),
        boxShadow: name == 'four' || name == 'six' || name == 'wicket'
            ? [
                BoxShadow(
                  color: border.withValues(alpha: 0.42),
                  blurRadius: 10,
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
        ),
      ),
    );
  }
}
