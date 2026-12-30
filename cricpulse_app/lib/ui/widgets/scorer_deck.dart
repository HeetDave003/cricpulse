import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../data/models.dart';

class ScorerDeck extends StatefulWidget {
  const ScorerDeck({
    super.key,
    required this.match,
    required this.isOwner,
    required this.isSignedIn,
    required this.busy,
    required this.canUndo,
    required this.onScoreBall,
    required this.onWicket,
    required this.onUndo,
    required this.onSwapStrike,
    required this.onPlayers,
    required this.onAdjust,
    required this.onStartInnings2,
    required this.onEndMatch,
    required this.onReopen,
    required this.onSignIn,
    required this.onCreateMatch,
  });

  final MatchDoc match;
  final bool isOwner;
  final bool isSignedIn;
  final bool busy;
  final bool canUndo;
  final void Function(int runs, ExtraType extra, int extraRuns) onScoreBall;
  final VoidCallback onWicket;
  final VoidCallback onUndo;
  final VoidCallback onSwapStrike;
  final VoidCallback onPlayers;
  final VoidCallback onAdjust;
  final VoidCallback onStartInnings2;
  final VoidCallback onEndMatch;
  final VoidCallback onReopen;
  final VoidCallback onSignIn;
  final VoidCallback onCreateMatch;

  @override
  State<ScorerDeck> createState() => _ScorerDeckState();
}

class _ScorerDeckState extends State<ScorerDeck> {
  ExtraType? _pendingExtra;

  void _tapRun(int runs) {
    HapticFeedback.lightImpact();
    widget.onScoreBall(runs, ExtraType.none, 0);
  }

  void _commitExtra(ExtraType extra, int extraAmt) {
    HapticFeedback.selectionClick();
    setState(() => _pendingExtra = null);
    if (extra == ExtraType.wd) {
      widget.onScoreBall(0, ExtraType.wd, 1 + extraAmt);
    } else if (extra == ExtraType.nb) {
      widget.onScoreBall(extraAmt, ExtraType.nb, 1);
    } else {
      widget.onScoreBall(0, extra, extraAmt < 1 ? 1 : extraAmt);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isOwner) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: CricColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: CricColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: CricColors.saffron.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.bolt_rounded, color: CricColors.saffronBright, size: 22),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                widget.isSignedIn
                    ? 'Watching live • Only the match creator can update this score.'
                    : 'Watching live! Sign in to create & score your own match.',
                style: const TextStyle(fontSize: 12.5, color: CricColors.textMuted, height: 1.3),
              ),
            ),
            const SizedBox(width: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: CricColors.goldGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: const Color(0xFF1A0F00),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: widget.isSignedIn ? widget.onCreateMatch : widget.onSignIn,
                child: Text(
                  widget.isSignedIn ? 'New Match' : 'Sign In',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final showStart2 =
        widget.match.currentInnings == 1 && widget.match.status == MatchStatus.inningsBreak;
    final done = widget.match.status == MatchStatus.completed;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            CricColors.saffron.withValues(alpha: 0.14),
            CricColors.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: CricColors.saffronBright.withValues(alpha: 0.45), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.sensors_rounded, color: CricColors.saffronBright, size: 18),
              const SizedBox(width: 7),
              Text(
                'SCORER DECK • INNINGS ${widget.match.currentInnings}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                  color: CricColors.saffronBright,
                ),
              ),
              const Spacer(),
              if (widget.busy)
                const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(strokeWidth: 2, color: CricColors.saffronBright),
                ),
            ],
          ),
          const SizedBox(height: 12),

          if (showStart2)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: CricColors.goldGradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: const Color(0xFF1A0F00),
                  minimumSize: const Size.fromHeight(50),
                ),
                onPressed: widget.busy ? null : widget.onStartInnings2,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(
                  'Start 2nd Innings (Target ${widget.match.target})',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
                ),
              ),
            )
          else if (done)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.busy ? null : widget.onReopen,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Reopen Live'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: (widget.busy || !widget.canUndo) ? null : widget.onUndo,
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    label: const Text('Undo Ball'),
                  ),
                ),
              ],
            )
          else ...[
            Row(
              children: [
                Expanded(child: _KeyBtn(label: '0', sub: 'DOT', onTap: widget.busy ? null : () => _tapRun(0))),
                const SizedBox(width: 8),
                Expanded(child: _KeyBtn(label: '1', sub: 'RUN', onTap: widget.busy ? null : () => _tapRun(1))),
                const SizedBox(width: 8),
                Expanded(child: _KeyBtn(label: '2', sub: 'RUNS', onTap: widget.busy ? null : () => _tapRun(2))),
                const SizedBox(width: 8),
                Expanded(child: _KeyBtn(label: '3', sub: 'RUNS', onTap: widget.busy ? null : () => _tapRun(3))),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _KeyBtn(
                    label: '4',
                    sub: 'FOUR',
                    gradient: const [Color(0xFF0E7490), Color(0xFF155E75)],
                    border: CricColors.sky,
                    textColor: const Color(0xFFE0F7FA),
                    onTap: widget.busy ? null : () {
                      HapticFeedback.mediumImpact();
                      widget.onScoreBall(4, ExtraType.none, 0);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _KeyBtn(
                    label: '6',
                    sub: 'SIX',
                    gradient: const [Color(0xFFFFC42E), Color(0xFFFF8A00)],
                    border: const Color(0xFFFFE082),
                    textColor: const Color(0xFF1F0F00),
                    onTap: widget.busy ? null : () {
                      HapticFeedback.heavyImpact();
                      widget.onScoreBall(6, ExtraType.none, 0);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: _KeyBtn(
                    label: 'WICKET',
                    sub: 'OUT!',
                    gradient: const [Color(0xFFFF3B5C), Color(0xFFB91C3C)],
                    border: const Color(0xFFFF8FA3),
                    textColor: Colors.white,
                    smallText: true,
                    onTap: widget.busy ? null : () {
                      HapticFeedback.heavyImpact();
                      widget.onWicket();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _ExtraBtn(
                    label: 'WD',
                    active: _pendingExtra == ExtraType.wd,
                    onTap: () => setState(() =>
                        _pendingExtra = _pendingExtra == ExtraType.wd ? null : ExtraType.wd),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _ExtraBtn(
                    label: 'NB',
                    active: _pendingExtra == ExtraType.nb,
                    onTap: () => setState(() =>
                        _pendingExtra = _pendingExtra == ExtraType.nb ? null : ExtraType.nb),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _ExtraBtn(
                    label: 'BYE',
                    active: _pendingExtra == ExtraType.b,
                    onTap: () => setState(() =>
                        _pendingExtra = _pendingExtra == ExtraType.b ? null : ExtraType.b),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _ExtraBtn(
                    label: 'LB',
                    active: _pendingExtra == ExtraType.lb,
                    onTap: () => setState(() =>
                        _pendingExtra = _pendingExtra == ExtraType.lb ? null : ExtraType.lb),
                  ),
                ),
              ],
            ),

            if (_pendingExtra != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: CricColors.surface2,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: CricColors.violet.withValues(alpha: 0.7)),
                ),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: ((_pendingExtra == ExtraType.wd || _pendingExtra == ExtraType.nb)
                          ? [0, 1, 2, 3, 4, 6]
                          : [1, 2, 3, 4])
                      .map(
                        (r) => ActionChip(
                          backgroundColor: CricColors.surface3,
                          side: const BorderSide(color: CricColors.violet),
                          label: Text(
                            _pendingExtra == ExtraType.wd
                                ? (r == 0 ? 'WD' : 'WD+$r')
                                : _pendingExtra == ExtraType.nb
                                    ? (r == 0 ? 'NB' : 'NB+$r')
                                    : '${EnumCodec.extraToWire(_pendingExtra!)} $r',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                          ),
                          onPressed: widget.busy ? null : () => _commitExtra(_pendingExtra!, r),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],

            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _ToolPill(icon: Icons.swap_horiz_rounded, label: 'Swap', onTap: widget.busy ? null : widget.onSwapStrike),
                  const SizedBox(width: 7),
                  _ToolPill(icon: Icons.undo_rounded, label: 'Undo', onTap: (widget.busy || !widget.canUndo) ? null : widget.onUndo),
                  const SizedBox(width: 7),
                  _ToolPill(icon: Icons.people_outline_rounded, label: 'Players', onTap: widget.busy ? null : widget.onPlayers),
                  const SizedBox(width: 7),
                  _ToolPill(icon: Icons.tune_rounded, label: 'Adjust', onTap: widget.busy ? null : widget.onAdjust),
                  if (widget.match.currentInnings == 1) ...[
                    const SizedBox(width: 7),
                    _ToolPill(icon: Icons.play_circle_outline, label: '2nd Inn', onTap: widget.busy ? null : widget.onStartInnings2),
                  ],
                  const SizedBox(width: 7),
                  _ToolPill(
                    icon: Icons.flag_outlined,
                    label: 'End',
                    danger: true,
                    onTap: widget.busy ? null : widget.onEndMatch,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _KeyBtn extends StatelessWidget {
  const _KeyBtn({
    required this.label,
    required this.sub,
    this.gradient,
    this.border,
    this.textColor,
    this.smallText = false,
    this.onTap,
  });

  final String label;
  final String sub;
  final List<Color>? gradient;
  final Color? border;
  final Color? textColor;
  final bool smallText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = textColor ?? CricColors.textPrimary;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Ink(
          height: 60,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            gradient: gradient != null
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradient!,
                  )
                : const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF23283A), Color(0xFF161924)],
                  ),
            border: Border.all(
              color: border ?? Colors.white.withValues(alpha: 0.14),
              width: border != null ? 1.5 : 1,
            ),
            boxShadow: border != null
                ? [
                    BoxShadow(
                      color: border!.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: CricText.display(
                  smallText ? 21 : 27,
                  color: fg,
                  weight: FontWeight.w900,
                  letterSpacing: smallText ? 1.4 : 0.2,
                ),
              ),
              Text(
                sub,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                  color: fg.withValues(alpha: textColor != null ? 0.85 : 0.58),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExtraBtn extends StatelessWidget {
  const _ExtraBtn({required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active
          ? CricColors.violet.withValues(alpha: 0.32)
          : CricColors.violet.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? CricColors.violet : CricColors.violet.withValues(alpha: 0.55),
              width: active ? 1.8 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: CricText.display(16, color: const Color(0xFFF3E8FF), letterSpacing: 0.8),
          ),
        ),
      ),
    );
  }
}

class _ToolPill extends StatelessWidget {
  const _ToolPill({
    required this.icon,
    required this.label,
    this.danger = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool danger;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: danger ? CricColors.crimson : CricColors.textPrimary,
        backgroundColor: danger ? CricColors.crimson.withValues(alpha: 0.1) : CricColors.surface2,
        side: BorderSide(
          color: danger
              ? CricColors.crimson.withValues(alpha: 0.6)
              : CricColors.borderNeutral,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 15),
      label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}
