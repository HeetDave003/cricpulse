import 'package:flutter/material.dart';

import '../../core/cricket_engine.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import 'team_crest.dart';

class HeroScoreboardCard extends StatelessWidget {
  const HeroScoreboardCard({
    super.key,
    required this.match,
    required this.inn1,
    required this.inn2,
    required this.isOwner,
    this.flashLabel,
    this.flashColor,
    required this.onShare,
    required this.onEditTeams,
    required this.onEditPlayers,
  });

  final MatchDoc match;
  final ComputedInnings inn1;
  final ComputedInnings inn2;
  final bool isOwner;
  final String? flashLabel;
  final Color? flashColor;
  final VoidCallback onShare;
  final VoidCallback onEditTeams;
  final VoidCallback onEditPlayers;

  @override
  Widget build(BuildContext context) {
    final t1 = match.teamByKey(match.innings1.battingTeam);
    final t2 = match.teamByKey(match.innings2.battingTeam);
    final c1 = CricColors.fromHex(t1.color);
    final c2 = CricColors.fromHex(t2.color);

    final activeInn = match.currentInnings == 2 ? inn2 : inn1;
    final activeData = match.activeInnings;
    final target = inn1.totalRuns + 1;
    final rrr = match.currentInnings == 2
        ? CricketEngine.requiredRunRate(target, inn2, match.oversPerInnings)
        : 0.0;
    final prob = CricketEngine.winProbability(match, inn1, inn2);
    final t1Prob = match.currentInnings == 1 ? prob.battingPct : prob.bowlingPct;
    final t2Prob = 100 - t1Prob;

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(c1, const Color(0xFF0D1528), 0.78) ?? CricColors.surface,
                const Color(0xFF080E1D),
                Color.lerp(c2, const Color(0xFF0D1528), 0.80) ?? CricColors.surface,
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.16),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: c1.withValues(alpha: 0.22),
                blurRadius: 28,
                offset: const Offset(-10, 12),
              ),
              BoxShadow(
                color: c2.withValues(alpha: 0.2),
                blurRadius: 28,
                offset: const Offset(10, 12),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Split jersey accent bar
              SizedBox(
                height: 4,
                child: Row(
                  children: [
                    Expanded(child: Container(color: c1)),
                    Expanded(child: Container(color: c2)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Meta row
                    Row(
                      children: [
                        if (match.status == MatchStatus.live)
                          const PulsingLiveBadge()
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: (match.status == MatchStatus.completed
                                      ? CricColors.emerald
                                      : CricColors.gold)
                                  .withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: (match.status == MatchStatus.completed
                                        ? CricColors.emerald
                                        : CricColors.gold)
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                            child: Text(
                              match.status == MatchStatus.completed ? 'FINAL' : 'BREAK',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                                color: match.status == MatchStatus.completed
                                    ? CricColors.emeraldLight
                                    : CricColors.goldLight,
                              ),
                            ),
                          ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            match.tournament,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: CricColors.textMuted,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Copy live link',
                          onPressed: onShare,
                          icon: const Icon(Icons.share_rounded, size: 19, color: CricColors.sky),
                        ),
                        if (isOwner)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Edit teams',
                            onPressed: onEditTeams,
                            icon: const Icon(Icons.edit_rounded, size: 19, color: CricColors.textPrimary),
                          ),
                      ],
                    ),
                    Text(
                      '${match.venue} • ${match.oversPerInnings} Overs',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: CricColors.textMuted),
                    ),
                    const SizedBox(height: 16),

                    // Team 1 row
                    _TeamScoreRow(
                      team: t1,
                      score: '${inn1.totalRuns}/${inn1.totalWickets}',
                      overs: '(${inn1.oversText} ov)',
                      isBatting: match.currentInnings == 1 && match.status == MatchStatus.live,
                      dimmed: false,
                    ),
                    const SizedBox(height: 12),

                    // Team 2 row
                    _TeamScoreRow(
                      team: t2,
                      score: match.currentInnings == 1
                          ? '—'
                          : '${inn2.totalRuns}/${inn2.totalWickets}',
                      overs: match.currentInnings == 1
                          ? 'Yet to bat'
                          : '(${inn2.oversText} ov)',
                      isBatting: match.currentInnings == 2 && match.status == MatchStatus.live,
                      dimmed: match.currentInnings == 1,
                    ),
                    const SizedBox(height: 14),

                    // Key Metrics strip
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _MetricTile(label: 'CRR', value: activeInn.crr.toStringAsFixed(2)),
                          if (match.currentInnings == 2) ...[
                            _MetricTile(label: 'TARGET', value: '$target', valueColor: CricColors.sky),
                            _MetricTile(
                              label: 'RRR',
                              value: match.status == MatchStatus.completed
                                  ? '—'
                                  : (rrr >= 99 ? '∞' : rrr.toStringAsFixed(2)),
                              valueColor: rrr > 12
                                  ? CricColors.crimson
                                  : rrr > 9
                                      ? CricColors.goldLight
                                      : CricColors.emeraldLight,
                            ),
                          ] else ...[
                            _MetricTile(
                              label: 'PROJ',
                              value: inn1.projectedScore > 0 ? '${inn1.projectedScore}' : '—',
                              valueColor: CricColors.sky,
                            ),
                            _MetricTile(label: 'EXTRAS', value: '${activeInn.totalExtras}'),
                          ],
                          _MetricTile(
                            label: 'PARTNER',
                            value: '${activeInn.partnershipRuns}(${activeInn.partnershipBalls})',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Chase equation / result banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: CricColors.emerald.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: CricColors.emerald.withValues(alpha: 0.38)),
                      ),
                      child: Text(
                        match.resultText,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: CricColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Momentum bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${t1.shortName} $t1Prob%',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: CricColors.textMuted,
                          ),
                        ),
                        const Text(
                          'WIN MOMENTUM',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                            color: CricColors.textMuted,
                          ),
                        ),
                        Text(
                          '$t2Prob% ${t2.shortName}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: CricColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: SizedBox(
                        height: 8,
                        child: Row(
                          children: [
                            Expanded(
                              flex: t1Prob.clamp(1, 99),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 350),
                                color: c1,
                              ),
                            ),
                            Expanded(
                              flex: t2Prob.clamp(1, 99),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 350),
                                color: c2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Crease matchup row
                    Row(
                      children: [
                        Expanded(
                          child: _CreaseChip(
                            role: 'STRIKER *',
                            name: activeData.striker.isEmpty ? '—' : activeData.striker,
                            stat: activeInn.strikerStat != null
                                ? '${activeInn.strikerStat!.runs}(${activeInn.strikerStat!.balls})'
                                : '0(0)',
                            highlight: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _CreaseChip(
                            role: 'NON-STRIKER',
                            name: activeData.nonStriker.isEmpty ? '—' : activeData.nonStriker,
                            stat: activeInn.nonStrikerStat != null
                                ? '${activeInn.nonStrikerStat!.runs}(${activeInn.nonStrikerStat!.balls})'
                                : '0(0)',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _CreaseChip(
                            role: 'BOWLER',
                            name: activeData.bowler.isEmpty ? '—' : activeData.bowler,
                            stat: activeInn.bowlerStat != null
                                ? '${activeInn.bowlerStat!.wickets}-${activeInn.bowlerStat!.runs}'
                                : '0-0',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // This Over tape
                    Row(
                      children: [
                        const Text(
                          'THIS OVER',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                            color: CricColors.textMuted,
                          ),
                        ),
                        const Spacer(),
                        if (isOwner)
                          GestureDetector(
                            onTap: onEditPlayers,
                            child: const Text(
                              'Change Players',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: CricColors.sky,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: activeInn.currentOverBalls.isEmpty
                            ? [
                                const Text(
                                  'Waiting for first delivery...',
                                  style: TextStyle(fontSize: 12, color: CricColors.textMuted),
                                ),
                              ]
                            : activeInn.currentOverBalls
                                .map(
                                  (b) => Padding(
                                    padding: const EdgeInsets.only(right: 7),
                                    child: BallSphere(
                                      badge: b.badge,
                                      category: b.category,
                                      size: 36,
                                    ),
                                  ),
                                )
                                .toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Animated 4 / 6 / WICKET celebration banner
        if (flashLabel != null && flashColor != null)
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.72, end: 1.0),
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.elasticOut,
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xEE050914),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: flashColor!, width: 2.5),
                      boxShadow: [
                        BoxShadow(
                          color: flashColor!.withValues(alpha: 0.55),
                          blurRadius: 34,
                        ),
                      ],
                    ),
                    child: Text(
                      flashLabel!,
                      style: CricText.display(44, color: flashColor!, letterSpacing: 3),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _TeamScoreRow extends StatelessWidget {
  const _TeamScoreRow({
    required this.team,
    required this.score,
    required this.overs,
    required this.isBatting,
    required this.dimmed,
  });

  final TeamInfo team;
  final String score;
  final String overs;
  final bool isBatting;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        TeamCrest(shortName: team.shortName, colorHex: team.color, size: 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      team.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: dimmed ? CricColors.textMuted : CricColors.textPrimary,
                      ),
                    ),
                  ),
                  if (isBatting) ...[
                    const SizedBox(width: 6),
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: CricColors.emerald,
                      ),
                    ),
                  ],
                ],
              ),
              Text(
                overs,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: CricColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        Text(
          score,
          style: CricText.display(
            dimmed ? 28 : 42,
            color: dimmed ? CricColors.textMuted : CricColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    this.valueColor = CricColors.textPrimary,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.9,
            color: CricColors.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: CricText.display(20, color: valueColor),
        ),
      ],
    );
  }
}

class _CreaseChip extends StatelessWidget {
  const _CreaseChip({
    required this.role,
    required this.name,
    required this.stat,
    this.highlight = false,
  });

  final String role;
  final String name;
  final String stat;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: BoxDecoration(
        color: CricColors.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlight
              ? CricColors.emerald.withValues(alpha: 0.65)
              : CricColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            role,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: highlight ? CricColors.emeraldLight : CricColors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
          Text(stat, style: CricText.display(17)),
        ],
      ),
    );
  }
}
