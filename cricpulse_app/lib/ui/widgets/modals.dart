import 'package:flutter/material.dart';

import '../../core/cricket_engine.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import 'team_crest.dart';

List<String> _parsePlayers(String raw) => raw
    .split(RegExp(r'[\n,]+'))
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .map((s) => s.length > 45 ? s.substring(0, 45) : s)
    .take(15)
    .toList();

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title, required this.onClose});
  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ),
        IconButton(
          onPressed: onClose,
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    );
  }
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = true,
}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: CricColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: CricColors.borderStrong),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: Text(message, style: const TextStyle(color: CricColors.textMuted)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: destructive ? CricColors.crimson : CricColors.emerald,
            foregroundColor: destructive ? Colors.white : const Color(0xFF022C22),
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );
  return res == true;
}

class MatchFormResult {
  const MatchFormResult({
    required this.tournament,
    required this.venue,
    required this.format,
    required this.oversPerInnings,
    required this.wicketsPerInnings,
    required this.tossWinner,
    required this.tossDecision,
    required this.isPublic,
    required this.teamA,
    required this.teamB,
    required this.striker,
    required this.nonStriker,
    required this.bowler,
  });

  final String tournament;
  final String venue;
  final MatchFormat format;
  final int oversPerInnings;
  final int wicketsPerInnings;
  final TeamKey tossWinner;
  final TossDecision tossDecision;
  final bool isPublic;
  final TeamInfo teamA;
  final TeamInfo teamB;
  final String striker;
  final String nonStriker;
  final String bowler;
}

Future<MatchFormResult?> showMatchFormSheet(
  BuildContext context, {
  MatchDoc? editing,
  SavedTeam? presetTeamA,
  required List<SavedTeam> savedTeams,
}) {
  return showModalBottomSheet<MatchFormResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: CricColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _MatchFormSheet(
      editing: editing,
      presetTeamA: presetTeamA,
      savedTeams: savedTeams,
    ),
  );
}

class _MatchFormSheet extends StatefulWidget {
  const _MatchFormSheet({
    this.editing,
    this.presetTeamA,
    required this.savedTeams,
  });

  final MatchDoc? editing;
  final SavedTeam? presetTeamA;
  final List<SavedTeam> savedTeams;

  @override
  State<_MatchFormSheet> createState() => _MatchFormSheetState();
}

class _MatchFormSheetState extends State<_MatchFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameA;
  late final TextEditingController _shortA;
  late final TextEditingController _playersA;
  late final TextEditingController _nameB;
  late final TextEditingController _shortB;
  late final TextEditingController _playersB;
  late final TextEditingController _tourney;
  late final TextEditingController _venue;
  late final TextEditingController _overs;
  late final TextEditingController _wickets;
  late final TextEditingController _striker;
  late final TextEditingController _nonStriker;
  late final TextEditingController _bowler;

  late String _colorA;
  late String _colorB;
  late MatchFormat _format;
  late TeamKey _tossWinner;
  late TossDecision _tossDecision;
  late bool _isPublic;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    final p = widget.presetTeamA;
    _nameA = TextEditingController(text: e?.teamA.name ?? p?.name ?? '');
    _shortA = TextEditingController(text: e?.teamA.shortName ?? p?.shortName ?? '');
    _playersA = TextEditingController(
      text: e?.teamA.players.join(', ') ?? p?.players.join(', ') ?? '',
    );
    _colorA = e?.teamA.color ?? p?.color ?? '#2563EB';

    _nameB = TextEditingController(text: e?.teamB.name ?? '');
    _shortB = TextEditingController(text: e?.teamB.shortName ?? '');
    _playersB = TextEditingController(text: e?.teamB.players.join(', ') ?? '');
    _colorB = e?.teamB.color ?? '#DC2626';

    _tourney = TextEditingController(text: e?.tournament ?? 'Weekend Cricket Cup');
    _venue = TextEditingController(text: e?.venue ?? p?.homeGround ?? 'City Ground');
    _overs = TextEditingController(text: '${e?.oversPerInnings ?? 20}');
    _wickets = TextEditingController(text: '${e?.wicketsPerInnings ?? 10}');
    _striker = TextEditingController();
    _nonStriker = TextEditingController();
    _bowler = TextEditingController();

    _format = e?.format ?? MatchFormat.t20;
    _tossWinner = e?.tossWinner ?? TeamKey.a;
    _tossDecision = e?.tossDecision ?? TossDecision.bat;
    _isPublic = e?.isPublic ?? true;
  }

  @override
  void dispose() {
    for (final c in [
      _nameA,
      _shortA,
      _playersA,
      _nameB,
      _shortB,
      _playersB,
      _tourney,
      _venue,
      _overs,
      _wickets,
      _striker,
      _nonStriker,
      _bowler,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _colorPicker(String selected, ValueChanged<String> onPick) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: CricColors.teamPresets.take(8).map((preset) {
        final active = preset.hex.toLowerCase() == selected.toLowerCase();
        return GestureDetector(
          onTap: () => onPick(preset.hex),
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: CricColors.fromHex(preset.hex),
              border: Border.all(
                color: active ? Colors.white : Colors.transparent,
                width: 2.5,
              ),
              boxShadow: active
                  ? [BoxShadow(color: CricColors.emerald.withValues(alpha: 0.7), blurRadius: 8)]
                  : null,
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewInsets.bottom;
    final isEdit = widget.editing != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + inset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _SheetHeader(
                title: isEdit ? 'Edit Teams & Match' : 'Start New Live Match',
                onClose: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 8),

              // Team A box
              _TeamBox(
                label: 'TEAM A',
                savedTeams: widget.savedTeams,
                onPickSaved: (t) {
                  setState(() {
                    _nameA.text = t.name;
                    _shortA.text = t.shortName;
                    _colorA = t.color;
                    _playersA.text = t.players.join(', ');
                  });
                },
                children: [
                  TextFormField(
                    controller: _nameA,
                    decoration: const InputDecoration(labelText: 'Team A Name *'),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Enter Team A name' : null,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _shortA,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 5,
                    decoration: const InputDecoration(
                      labelText: 'Short Code (e.g. MUM)',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 8),
                  _colorPicker(_colorA, (hex) => setState(() => _colorA = hex)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _playersA,
                    decoration: const InputDecoration(
                      labelText: 'Players (comma separated, optional)',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Team B box
              _TeamBox(
                label: 'TEAM B',
                savedTeams: widget.savedTeams,
                onPickSaved: (t) {
                  setState(() {
                    _nameB.text = t.name;
                    _shortB.text = t.shortName;
                    _colorB = t.color;
                    _playersB.text = t.players.join(', ');
                  });
                },
                children: [
                  TextFormField(
                    controller: _nameB,
                    decoration: const InputDecoration(labelText: 'Team B Name *'),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Enter Team B name' : null,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _shortB,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 5,
                    decoration: const InputDecoration(
                      labelText: 'Short Code (e.g. BLR)',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 8),
                  _colorPicker(_colorB, (hex) => setState(() => _colorB = hex)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _playersB,
                    decoration: const InputDecoration(
                      labelText: 'Players (comma separated, optional)',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _tourney,
                      decoration: const InputDecoration(labelText: 'Tournament'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _venue,
                      decoration: const InputDecoration(labelText: 'Ground / Venue'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<MatchFormat>(
                      initialValue: _format,
                      dropdownColor: CricColors.surface2,
                      decoration: const InputDecoration(labelText: 'Format'),
                      items: const [
                        DropdownMenuItem(value: MatchFormat.t20, child: Text('T20')),
                        DropdownMenuItem(value: MatchFormat.t10, child: Text('T10')),
                        DropdownMenuItem(value: MatchFormat.odi, child: Text('ODI')),
                        DropdownMenuItem(value: MatchFormat.custom, child: Text('Custom')),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          _format = v;
                          if (v == MatchFormat.t20) _overs.text = '20';
                          if (v == MatchFormat.t10) _overs.text = '10';
                          if (v == MatchFormat.odi) _overs.text = '50';
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _overs,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Overs'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _wickets,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Wkts'),
                    ),
                  ),
                ],
              ),

              if (!isEdit) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<TeamKey>(
                        initialValue: _tossWinner,
                        dropdownColor: CricColors.surface2,
                        decoration: const InputDecoration(labelText: 'Toss Winner'),
                        items: const [
                          DropdownMenuItem(value: TeamKey.a, child: Text('Team A')),
                          DropdownMenuItem(value: TeamKey.b, child: Text('Team B')),
                        ],
                        onChanged: (v) => setState(() => _tossWinner = v ?? TeamKey.a),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<TossDecision>(
                        initialValue: _tossDecision,
                        dropdownColor: CricColors.surface2,
                        decoration: const InputDecoration(labelText: 'Decision'),
                        items: const [
                          DropdownMenuItem(value: TossDecision.bat, child: Text('Bat First')),
                          DropdownMenuItem(value: TossDecision.bowl, child: Text('Bowl First')),
                        ],
                        onChanged: (v) => setState(() => _tossDecision = v ?? TossDecision.bat),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _striker,
                        decoration: const InputDecoration(labelText: 'Striker'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _nonStriker,
                        decoration: const InputDecoration(labelText: 'Non-Striker'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _bowler,
                  decoration: const InputDecoration(labelText: 'Opening Bowler'),
                ),
              ],
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Public Live Scoreboard', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                subtitle: const Text('Allow viewers to watch live updates', style: TextStyle(fontSize: 12, color: CricColors.textMuted)),
                value: _isPublic,
                onChanged: (v) => setState(() => _isPublic = v),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: CricColors.emerald,
                  foregroundColor: const Color(0xFF022C22),
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  if (!(_formKey.currentState?.validate() ?? false)) return;
                  final nameA = _nameA.text.trim();
                  final nameB = _nameB.text.trim();
                  final shortA = _shortA.text.trim().isEmpty
                      ? CricketEngine.deriveShortName(nameA, 'TMA')
                      : _shortA.text.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
                  final shortB = _shortB.text.trim().isEmpty
                      ? CricketEngine.deriveShortName(nameB, 'TMB')
                      : _shortB.text.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

                  Navigator.of(context).pop(
                    MatchFormResult(
                      tournament: _tourney.text.trim(),
                      venue: _venue.text.trim(),
                      format: _format,
                      oversPerInnings: (int.tryParse(_overs.text) ?? 20).clamp(1, 50),
                      wicketsPerInnings: (int.tryParse(_wickets.text) ?? 10).clamp(1, 10),
                      tossWinner: _tossWinner,
                      tossDecision: _tossDecision,
                      isPublic: _isPublic,
                      teamA: TeamInfo(
                        name: nameA,
                        shortName: shortA.isEmpty ? 'TMA' : shortA,
                        color: _colorA,
                        players: _parsePlayers(_playersA.text),
                      ),
                      teamB: TeamInfo(
                        name: nameB,
                        shortName: shortB.isEmpty ? 'TMB' : shortB,
                        color: _colorB,
                        players: _parsePlayers(_playersB.text),
                      ),
                      striker: _striker.text.trim(),
                      nonStriker: _nonStriker.text.trim(),
                      bowler: _bowler.text.trim(),
                    ),
                  );
                },
                child: Text(
                  isEdit ? 'Save Team Changes' : 'Launch Live Match',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamBox extends StatelessWidget {
  const _TeamBox({
    required this.label,
    required this.savedTeams,
    required this.onPickSaved,
    required this.children,
  });

  final String label;
  final List<SavedTeam> savedTeams;
  final ValueChanged<SavedTeam> onPickSaved;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CricColors.surface2.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CricColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: CricColors.emeraldLight,
                ),
              ),
              const Spacer(),
              if (savedTeams.isNotEmpty)
                PopupMenuButton<SavedTeam>(
                  color: CricColors.surface2,
                  onSelected: onPickSaved,
                  itemBuilder: (_) => savedTeams
                      .map((t) => PopupMenuItem(value: t, child: Text('${t.name} (${t.shortName})')))
                      .toList(),
                  child: const Text(
                    'Load Saved ▾',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: CricColors.sky),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

Future<({WicketType type, String outPlayer, String fielder, String nextBatter, int runs})?>
    showWicketSheet(
  BuildContext context, {
  required String striker,
  required String nonStriker,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: CricColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _WicketSheet(striker: striker, nonStriker: nonStriker),
  );
}

class _WicketSheet extends StatefulWidget {
  const _WicketSheet({required this.striker, required this.nonStriker});
  final String striker;
  final String nonStriker;

  @override
  State<_WicketSheet> createState() => _WicketSheetState();
}

class _WicketSheetState extends State<_WicketSheet> {
  WicketType _type = WicketType.bowled;
  late String _out;
  final _fielder = TextEditingController();
  final _next = TextEditingController();
  final _runs = TextEditingController(text: '0');

  @override
  void initState() {
    super.initState();
    _out = widget.striker;
  }

  @override
  void dispose() {
    _fielder.dispose();
    _next.dispose();
    _runs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + inset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SheetHeader(title: 'Record Wicket', onClose: () => Navigator.of(context).pop()),
            const SizedBox(height: 8),
            DropdownButtonFormField<WicketType>(
              initialValue: _type,
              dropdownColor: CricColors.surface2,
              decoration: const InputDecoration(labelText: 'Dismissal Type'),
              items: const [
                WicketType.bowled,
                WicketType.caught,
                WicketType.lbw,
                WicketType.runOut,
                WicketType.stumped,
                WicketType.hitWicket,
                WicketType.retired,
              ]
                  .map((w) => DropdownMenuItem(value: w, child: Text(EnumCodec.wicketLabel(w))))
                  .toList(),
              onChanged: (v) => setState(() => _type = v ?? WicketType.bowled),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _out,
              dropdownColor: CricColors.surface2,
              decoration: const InputDecoration(labelText: 'Out Batter'),
              items: [
                DropdownMenuItem(value: widget.striker, child: Text('${widget.striker} (Striker)')),
                if (widget.nonStriker.isNotEmpty && widget.nonStriker != widget.striker)
                  DropdownMenuItem(
                    value: widget.nonStriker,
                    child: Text('${widget.nonStriker} (Non-Striker)'),
                  ),
              ],
              onChanged: (v) => setState(() => _out = v ?? widget.striker),
            ),
            if (_type == WicketType.caught || _type == WicketType.runOut || _type == WicketType.stumped) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _fielder,
                decoration: const InputDecoration(labelText: 'Fielder / Keeper (optional)'),
              ),
            ],
            if (_type == WicketType.runOut) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _runs,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Runs completed before out'),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _next,
              decoration: const InputDecoration(labelText: 'New Incoming Batter'),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: CricColors.crimson,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {
                Navigator.of(context).pop((
                  type: _type,
                  outPlayer: _out,
                  fielder: _fielder.text.trim(),
                  nextBatter: _next.text.trim(),
                  runs: (int.tryParse(_runs.text) ?? 0).clamp(0, 4),
                ));
              },
              child: const Text('Confirm Wicket', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}

Future<({String striker, String nonStriker, String bowler})?> showPlayersSheet(
  BuildContext context, {
  required String title,
  required String striker,
  required String nonStriker,
  required String bowler,
}) {
  final sCtrl = TextEditingController(text: striker);
  final nsCtrl = TextEditingController(text: nonStriker);
  final bwCtrl = TextEditingController(text: bowler);
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: CricColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHeader(title: title, onClose: () => Navigator.of(ctx).pop()),
          const SizedBox(height: 8),
          TextField(controller: sCtrl, decoration: const InputDecoration(labelText: 'Striker *')),
          const SizedBox(height: 10),
          TextField(controller: nsCtrl, decoration: const InputDecoration(labelText: 'Non-Striker *')),
          const SizedBox(height: 10),
          TextField(controller: bwCtrl, decoration: const InputDecoration(labelText: 'Bowler *')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: CricColors.emerald,
              foregroundColor: const Color(0xFF022C22),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () => Navigator.of(ctx).pop((
              striker: sCtrl.text.trim(),
              nonStriker: nsCtrl.text.trim(),
              bowler: bwCtrl.text.trim(),
            )),
            child: const Text('Save Players', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    ),
  );
}

Future<({int deltaRuns, int deltaWickets, int deltaBalls})?> showAdjustSheet(
  BuildContext context, {
  required int currentRuns,
  required int currentWickets,
  required int currentBalls,
}) {
  final rCtrl = TextEditingController(text: '$currentRuns');
  final wCtrl = TextEditingController(text: '$currentWickets');
  final bCtrl = TextEditingController(text: '$currentBalls');
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: CricColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetHeader(title: 'Manual Score Adjust', onClose: () => Navigator.of(ctx).pop()),
          const Text(
            'Jump directly to exact runs, wickets, and legal balls.',
            style: TextStyle(fontSize: 12.5, color: CricColors.textMuted),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: rCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Total Runs'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: wCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Wickets'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: bCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Legal Balls Bowled (e.g. 12 = 2.0 ov)'),
          ),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: CricColors.emerald,
              foregroundColor: const Color(0xFF022C22),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              final tr = (int.tryParse(rCtrl.text) ?? currentRuns).clamp(0, 999);
              final tw = (int.tryParse(wCtrl.text) ?? currentWickets).clamp(0, 10);
              final tb = (int.tryParse(bCtrl.text) ?? currentBalls).clamp(0, 350);
              Navigator.of(ctx).pop((
                deltaRuns: tr - currentRuns,
                deltaWickets: tw - currentWickets,
                deltaBalls: tb - currentBalls,
              ));
            },
            child: const Text('Apply Update', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    ),
  );
}

Future<({String name, String shortName, String color, String homeGround, List<String> players})?>
    showTeamFormSheet(
  BuildContext context, {
  SavedTeam? editing,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: CricColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _TeamFormSheet(editing: editing),
  );
}

class _TeamFormSheet extends StatefulWidget {
  const _TeamFormSheet({this.editing});
  final SavedTeam? editing;

  @override
  State<_TeamFormSheet> createState() => _TeamFormSheetState();
}

class _TeamFormSheetState extends State<_TeamFormSheet> {
  final _name = TextEditingController();
  final _short = TextEditingController();
  final _ground = TextEditingController();
  final _players = TextEditingController();
  String _color = '#2563EB';

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    if (e != null) {
      _name.text = e.name;
      _short.text = e.shortName;
      _ground.text = e.homeGround ?? '';
      _players.text = e.players.join(', ');
      _color = e.color;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _short.dispose();
    _ground.dispose();
    _players.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final previewShort = _short.text.trim().isNotEmpty
        ? _short.text.trim().toUpperCase()
        : CricketEngine.deriveShortName(_name.text, 'TM');
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SheetHeader(
              title: widget.editing == null ? 'Add Custom Team' : 'Edit Team',
              onClose: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TeamCrest(shortName: previewShort, colorHex: _color, size: 54),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _name.text.trim().isEmpty ? 'Team Preview' : _name.text.trim(),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        _ground.text.trim().isEmpty
                            ? 'Live scoreboard crest preview'
                            : _ground.text.trim(),
                        style: const TextStyle(fontSize: 12, color: CricColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Team Name *'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _short,
              onChanged: (_) => setState(() {}),
              maxLength: 5,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Short Code (2–5 chars)', counterText: ''),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _ground,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Home Ground (optional)'),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: CricColors.teamPresets.map((p) {
                final active = p.hex.toLowerCase() == _color.toLowerCase();
                return GestureDetector(
                  onTap: () => setState(() => _color = p.hex),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: CricColors.fromHex(p.hex),
                      border: Border.all(
                        color: active ? Colors.white : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _players,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Squad Players (comma separated)'),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: CricColors.emerald,
                foregroundColor: const Color(0xFF022C22),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {
                if (_name.text.trim().isEmpty) return;
                final code = _short.text.trim().isEmpty
                    ? CricketEngine.deriveShortName(_name.text, 'TM')
                    : _short.text.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
                Navigator.of(context).pop((
                  name: _name.text.trim(),
                  shortName: code.isEmpty ? 'TM' : code,
                  color: _color,
                  homeGround: _ground.text.trim(),
                  players: _parsePlayers(_players.text),
                ));
              },
              child: const Text('Save Team', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}
