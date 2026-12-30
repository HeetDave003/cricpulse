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
            borderRadius: BorderRadius.circular(26),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(c1, const Color(0xFF151722), 0.78) ?? CricColors.surface,
                const Color(0xFF0C0D14),
                Color.lerp(CricColors.saffron, const Color(0xFF141118), 0.85) ?? CricColors.surface,
              ],
            ),
            border: Border.all(
              color: CricColors.saffronBright.withValues(alpha: 0.36),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: CricColors.saffron.withValues(alpha: 0.16),
                blurRadius: 34,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: c1.withValues(alpha: 0.22),
                blurRadius: 26,
                offset: const Offset(-10, 8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Split gold-team championship top ribbon
              SizedBox(
                height: 5,
                child: Row(
                  children: [
                    Expanded(child: Container(color: c1)),
                    Container(
                      width: 64,
                      decoration: const BoxDecoration(gradient: CricColors.goldGradient),
                    ),
                    Expanded(child: Container(color: c2)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (match.status == MatchStatus.live)
                          const PulsingLiveBadge()
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              gradient: match.status == MatchStatus.completed
                                  ? CricColors.goldGradient
                                  : null,
                              color: match.status == MatchStatus.completed
                                  ? null
                                  : CricColors.saffron.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: CricColors.saffronBright.withValues(alpha: 0.7),
                              ),
                            ),
                            child: Text(
                              match.status == MatchStatus.completed ? 'FINAL' : 'BREAK',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.0,
                                color: match.status == MatchStatus.completed
                                    ? const Color(0xFF1A0F00)
                                    : CricColors.saffronBright,
                              ),
                            ),
                          ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            match.tournament.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: CricColors.saffronBright,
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
                            icon: const Icon(Icons.edit_rounded, size: 19, color: CricColors.saffronBright),
                          ),
                      ],
                    ),
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded, size: 13, color: CricColors.textMuted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${match.venue} • ${match.oversPerInnings} Overs',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: CricColors.textMuted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    _TeamScoreRow(
                      team: t1,
                      runs: '${inn1.totalRuns}',
                      wickets: '/${inn1.totalWickets}',
                      overs: '${inn1.oversText} ov',
                      isBatting: match.currentInnings == 1 && match.status == MatchStatus.live,
                      dimmed: false,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(height: 1, color: Color(0x1FFFB800)),
                    ),
                    _TeamScoreRow(
                      team: t2,
                      runs: match.currentInnings == 1 ? '—' : '${inn2.totalRuns}',
                      wickets: match.currentInnings == 1 ? '' : '/${inn2.totalWickets}',
                      overs: match.currentInnings == 1 ? 'Yet to bat' : '${inn2.oversText} ov',
                      isBatting: match.currentInnings == 2 && match.status == MatchStatus.live,
                      dimmed: match.currentInnings == 1,
                    ),
                    const SizedBox(height: 14),

                    // Glass KPI Bar
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.05),
                            CricColors.saffron.withValues(alpha: 0.06),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _MetricTile(label: 'CRR', value: activeInn.crr.toStringAsFixed(2)),
                          if (match.currentInnings == 2) ...[
                            _MetricTile(
                              label: 'TARGET',
                              value: '$target',
                              valueColor: CricColors.saffronBright,
                            ),
                            _MetricTile(
                              label: 'RRR',
                              value: match.status == MatchStatus.completed
                                  ? '—'
                                  : (rrr >= 99 ? '∞' : rrr.toStringAsFixed(2)),
                              valueColor: rrr > 12
                                  ? CricColors.crimson
                                  : rrr > 9
                                      ? CricColors.goldLight
                                      : CricColors.sky,
                            ),
                          ] else ...[
                            _MetricTile(
                              label: 'PROJ',
                              value: inn1.projectedScore > 0 ? '${inn1.projectedScore}' : '—',
                              valueColor: CricColors.saffronBright,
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

                    // Golden status callout strip
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            CricColors.saffron.withValues(alpha: 0.22),
                            CricColors.saffron.withValues(alpha: 0.08),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: CricColors.saffronBright.withValues(alpha: 0.48)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.bolt_rounded, size: 17, color: CricColors.saffronBright),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              match.resultText,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: CricColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Momentum bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${t1.shortName} $t1Prob%',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: CricColors.textMuted),
                        ),
                        const Text(
                          'WIN METER',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            color: CricColors.saffronBright,
                          ),
                        ),
                        Text(
                          '$t2Prob% ${t2.shortName}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: CricColors.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: SizedBox(
                        height: 9,
                        child: Row(
                          children: [
                            Expanded(
                              flex: t1Prob.clamp(1, 99),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 350),
                                color: c1,
                              ),
                            ),
                            Container(width: 2, color: CricColors.saffronBright),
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
                            icon: Icons.sports_cricket_rounded,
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
                            icon: Icons.person_outline_rounded,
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
                            icon: Icons.sports_baseball_rounded,
                            name: activeData.bowler.isEmpty ? '—' : activeData.bowler,
                            stat: activeInn.bowlerStat != null
                                ? '${activeInn.bowlerStat!.wickets}-${activeInn.bowlerStat!.runs}'
                                : '0-0',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        const Text(
                          'THIS OVER',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                            color: CricColors.saffronBright,
                          ),
                        ),
                        const Spacer(),
                        if (isOwner)
                          GestureDetector(
                            onTap: onEditPlayers,
                            child: const Text(
                              'Change Players ›',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: CricColors.sky,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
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
                                    padding: const EdgeInsets.only(right: 8),
                                    child: BallSphere(
                                      badge: b.badge,
                                      category: b.category,
                                      size: 38,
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
                    padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xF208090D),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: flashColor!, width: 2.8),
                      boxShadow: [
                        BoxShadow(
                          color: flashColor!.withValues(alpha: 0.65),
                          blurRadius: 38,
                        ),
                      ],
                    ),
                    child: Text(
                      flashLabel!,
                      style: CricText.display(46, color: flashColor!, letterSpacing: 3.5),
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
    required this.runs,
    required this.wickets,
    required this.overs,
    required this.isBatting,
    required this.dimmed,
  });

  final TeamInfo team;
  final String runs;
  final String wickets;
  final String overs;
  final bool isBatting;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        TeamCrest(shortName: team.shortName, colorHex: team.color, size: 50),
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
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: dimmed ? CricColors.textMuted : CricColors.textPrimary,
                      ),
                    ),
                  ),
                  if (isBatting) ...[
                    const SizedBox(width: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        gradient: CricColors.goldGradient,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'BAT',
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1A0F00),
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 2),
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
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              runs,
              style: CricText.display(
                dimmed ? 28 : 46,
                color: dimmed ? CricColors.textMuted : CricColors.textPrimary,
              ),
            ),
            if (wickets.isNotEmpty)
              Text(
                wickets,
                style: CricText.display(
                  dimmed ? 22 : 30,
                  color: CricColors.saffronBright,
                ),
              ),
          ],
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
            letterSpacing: 1.0,
            color: CricColors.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(value, style: CricText.display(22, color: valueColor)),
      ],
    );
  }
}

class _CreaseChip extends StatelessWidget {
  const _CreaseChip({
    required this.role,
    required this.icon,
    required this.name,
    required this.stat,
    this.highlight = false,
  });

  final String role;
  final IconData icon;
  final String name;
  final String stat;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
      decoration: BoxDecoration(
        gradient: highlight
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  CricColors.saffron.withValues(alpha: 0.2),
                  CricColors.surface,
                ],
              )
            : null,
        color: highlight ? null : CricColors.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: highlight
              ? CricColors.saffronBright.withValues(alpha: 0.72)
              : CricColors.borderNeutral,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 11,
                color: highlight ? CricColors.saffronBright : CricColors.textMuted,
              ),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  role,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 8.8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: highlight ? CricColors.saffronBright : CricColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
          Text(stat, style: CricText.display(18)),
        ],
      ),
    );
  }
}
