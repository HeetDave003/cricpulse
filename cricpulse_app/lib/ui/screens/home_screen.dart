import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/cricket_engine.dart';
import '../../core/theme.dart';
import '../../data/firestore_repository.dart';
import '../../data/models.dart';
import '../widgets/charts.dart';
import '../widgets/hero_scoreboard.dart';
import '../widgets/modals.dart';
import '../widgets/scorer_deck.dart';
import '../widgets/team_crest.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.repo});

  final CricPulseRepository repo;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  StreamSubscription<User?>? _authSub;
  StreamSubscription<List<MatchDoc>>? _pubSub;
  StreamSubscription<List<MatchDoc>>? _ownSub;
  StreamSubscription<List<SavedTeam>>? _teamSub;
  StreamSubscription<List<StoredBallEvent>>? _ballSub;

  User? _user;
  List<MatchDoc> _publicMatches = [];
  List<MatchDoc> _ownerMatches = [];
  List<SavedTeam> _savedTeams = [];
  List<StoredBallEvent> _activeBalls = [];
  bool _loading = true;
  bool _busy = false;

  String? _selectedMatchId;
  String? _subscribedBallsMatchId;
  int _navIndex = 0;
  String _commFilter = 'ALL';
  String _searchQuery = '';
  String? _authError;

  String? _flashLabel;
  Color? _flashColor;
  String _lastBallSig = '';
  Timer? _flashTimer;

  @override
  void initState() {
    super.initState();
    _pubSub = widget.repo.watchPublicMatches().listen(
      (list) {
        if (!mounted) return;
        setState(() {
          _publicMatches = list;
          _loading = false;
        });
        _syncBallSubscription();
      },
      onError: (_) {
        if (mounted) setState(() => _loading = false);
      },
    );

    _authSub = widget.repo.authChanges().listen((u) {
      if (!mounted) return;
      _ownSub?.cancel();
      _teamSub?.cancel();
      setState(() {
        _user = u;
        if (u == null) {
          _ownerMatches = [];
          _savedTeams = [];
        } else {
          _authError = null;
        }
      });
      if (u != null) {
        _ownSub = widget.repo.watchOwnerMatches(u.uid).listen((list) {
          if (!mounted) return;
          setState(() => _ownerMatches = list);
          _syncBallSubscription();
        });
        _teamSub = widget.repo.watchOwnerTeams(u.uid).listen((list) {
          if (!mounted) return;
          setState(() => _savedTeams = list);
        });
      }
      _syncBallSubscription();
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _pubSub?.cancel();
    _ownSub?.cancel();
    _teamSub?.cancel();
    _ballSub?.cancel();
    _flashTimer?.cancel();
    super.dispose();
  }

  List<MatchDoc> get _allMatches {
    final map = <String, MatchDoc>{};
    for (final m in _publicMatches) {
      map[m.id] = m;
    }
    for (final m in _ownerMatches) {
      map[m.id] = m;
    }
    final list = map.values.toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  MatchDoc? get _activeMatch {
    final all = _allMatches;
    if (all.isEmpty) return null;
    if (_selectedMatchId != null) {
      for (final m in all) {
        if (m.id == _selectedMatchId) return m;
      }
    }
    for (final m in all) {
      if (m.status == MatchStatus.live) return m;
    }
    return all.first;
  }

  void _syncBallSubscription() {
    final targetId = _activeMatch?.id;
    if (targetId == _subscribedBallsMatchId) return;
    _ballSub?.cancel();
    _ballSub = null;
    _subscribedBallsMatchId = targetId;
    if (targetId == null) {
      setState(() => _activeBalls = []);
      return;
    }
    _ballSub = widget.repo.watchMatchBalls(targetId).listen((balls) {
      if (!mounted) return;
      _maybeTriggerFlash(targetId, balls);
      setState(() => _activeBalls = balls);
    });
  }

  void _maybeTriggerFlash(String matchId, List<StoredBallEvent> balls) {
    if (balls.isEmpty) {
      _lastBallSig = '$matchId:empty';
      return;
    }
    final last = balls.last;
    final sig = '$matchId:${last.innings}:${last.seq}:${last.ts}';
    if (_lastBallSig.startsWith('$matchId:') && _lastBallSig != sig) {
      if (last.isWicket) {
        _triggerFlash('WICKET!', CricColors.crimson);
      } else if (last.extra == ExtraType.none && last.runs == 6) {
        _triggerFlash('SIX!', CricColors.gold);
      } else if (last.extra == ExtraType.none && last.runs == 4) {
        _triggerFlash('FOUR!', CricColors.sky);
      }
    }
    _lastBallSig = sig;
  }

  void _triggerFlash(String label, Color color) {
    _flashTimer?.cancel();
    setState(() {
      _flashLabel = label;
      _flashColor = color;
    });
    _flashTimer = Timer(const Duration(milliseconds: 1350), () {
      if (!mounted) return;
      setState(() {
        _flashLabel = null;
        _flashColor = null;
      });
    });
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  Future<User?> _ensureSignedIn() async {
    if (widget.repo.currentUser != null) return widget.repo.currentUser;
    final res = await widget.repo.signInWithGoogle();
    if (res.user != null) {
      _toast('Signed in as ${res.user!.displayName ?? "Scorer"}');
      return res.user;
    }
    if (res.error != null) {
      setState(() => _authError = res.error);
      _toast(res.error!);
    }
    return null;
  }

  Future<void> _scoreBall(
    MatchDoc match,
    List<StoredBallEvent> inn1Balls,
    List<StoredBallEvent> inn2Balls,
    int runs,
    ExtraType extra,
    int extraRuns, {
    bool isWicket = false,
    WicketType wicketType = WicketType.none,
    String? outPlayer,
    String? fielder,
    String? nextBatter,
  }) async {
    setState(() => _busy = true);
    try {
      final res = CricketEngine.applyBall(
        match: match,
        inn1Balls: inn1Balls,
        inn2Balls: inn2Balls,
        runs: runs,
        extra: extra,
        extraRuns: extraRuns,
        isWicket: isWicket,
        wicketType: wicketType,
        outPlayer: outPlayer,
        fielder: fielder,
        nextBatter: nextBatter,
      );
      await widget.repo.recordBall(res.updatedMatch, res.newBall);
      if (res.updatedMatch.status == MatchStatus.inningsBreak) {
        _toast('Innings complete! Target ${res.updatedMatch.target}');
      } else if (res.updatedMatch.status == MatchStatus.completed) {
        _toast(res.updatedMatch.resultText);
      }
    } catch (e) {
      _toast('Update failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleUndo(
    MatchDoc match,
    List<StoredBallEvent> inn1Balls,
    List<StoredBallEvent> inn2Balls,
  ) async {
    final res = CricketEngine.undoLast(
      match: match,
      inn1Balls: inn1Balls,
      inn2Balls: inn2Balls,
    );
    if (res.removed == null) return;
    setState(() => _busy = true);
    try {
      await widget.repo.undoBall(res.updatedMatch, res.removed!);
      _toast('Last ball undone');
    } catch (e) {
      _toast('Undo failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleCreateMatch({SavedTeam? presetTeam}) async {
    final u = await _ensureSignedIn();
    if (u == null || !mounted) return;
    final res = await showMatchFormSheet(
      context,
      presetTeamA: presetTeam,
      savedTeams: _savedTeams,
    );
    if (res == null) return;
    setState(() => _busy = true);
    try {
      final draft = CricketEngine.buildNewMatch(
        ownerId: u.uid,
        ownerName: u.displayName ?? 'Match Scorer',
        tournament: res.tournament,
        venue: res.venue,
        format: res.format,
        oversPerInnings: res.oversPerInnings,
        wicketsPerInnings: res.wicketsPerInnings,
        tossWinner: res.tossWinner,
        tossDecision: res.tossDecision,
        isPublic: res.isPublic,
        teamA: res.teamA,
        teamB: res.teamB,
        striker: res.striker,
        nonStriker: res.nonStriker,
        bowler: res.bowler,
      );
      final id = await widget.repo.createMatch(draft, []);
      setState(() {
        _selectedMatchId = id;
        _navIndex = 0;
      });
      _syncBallSubscription();
      _toast('Live match launched!');
    } catch (e) {
      _toast('Create failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleLoadSample() async {
    final u = await _ensureSignedIn();
    if (u == null) return;
    setState(() => _busy = true);
    try {
      final sample = CricketEngine.buildSampleMatch(
        ownerId: u.uid,
        ownerName: u.displayName ?? 'Match Scorer',
      );
      final id = await widget.repo.createMatch(sample.match, sample.balls);
      setState(() {
        _selectedMatchId = id;
        _navIndex = 0;
      });
      _syncBallSubscription();
      _toast('Sample T20 match loaded!');
    } catch (e) {
      _toast('Could not load sample: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleSaveTeam({SavedTeam? editing}) async {
    final u = await _ensureSignedIn();
    if (u == null || !mounted) return;
    final res = await showTeamFormSheet(context, editing: editing);
    if (res == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    try {
      if (editing != null) {
        await widget.repo.updateTeam(
          SavedTeam(
            id: editing.id,
            ownerId: editing.ownerId,
            name: res.name,
            shortName: res.shortName,
            color: res.color,
            homeGround: res.homeGround,
            players: res.players,
            createdAt: editing.createdAt,
            updatedAt: now,
          ),
        );
        _toast('Team updated');
      } else {
        await widget.repo.createTeam(
          SavedTeam(
            id: '',
            ownerId: u.uid,
            name: res.name,
            shortName: res.shortName,
            color: res.color,
            homeGround: res.homeGround,
            players: res.players,
            createdAt: now,
            updatedAt: now,
          ),
        );
        _toast('Team saved');
      }
    } catch (e) {
      _toast('Could not save team: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final matches = _allMatches;
    final active = _activeMatch;
    final inn1Balls = _activeBalls.where((b) => b.innings == 1).toList();
    final inn2Balls = _activeBalls.where((b) => b.innings == 2).toList();
    final inn1 = active != null
        ? CricketEngine.computeInnings(active.innings1, inn1Balls, active.oversPerInnings)
        : null;
    final inn2 = active != null
        ? CricketEngine.computeInnings(active.innings2, inn2Balls, active.oversPerInnings)
        : null;
    final isOwner = _user != null && active != null && active.ownerId == _user!.uid;
    final liveCount = matches.where((m) => m.status == MatchStatus.live).length;

    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(-0.85, -1.0),
          radius: 1.4,
          colors: [Color(0xFF0A2A27), CricColors.bg],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF064E3B), Color(0xFF0F172A)],
                  ),
                  border: Border.all(color: CricColors.emerald.withValues(alpha: 0.6)),
                ),
                child: const Icon(Icons.sports_cricket_rounded,
                    color: CricColors.emeraldLight, size: 19),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('CRICPULSE', style: CricText.display(20, letterSpacing: 1.2)),
                  const Text(
                    'LIVE STADIUM DESK',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                      color: CricColors.emeraldLight,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            if (liveCount > 0)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: PulsingLiveBadge(label: '$liveCount LIVE'),
              ),
            if (_user != null)
              IconButton(
                tooltip: 'Sign out (${_user!.displayName ?? "Scorer"})',
                onPressed: () async {
                  await widget.repo.signOut();
                  _toast('Signed out');
                },
                icon: CircleAvatar(
                  radius: 14,
                  backgroundColor: CricColors.surface3,
                  child: Text(
                    (_user!.displayName ?? 'S').substring(0, 1).toUpperCase(),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
              )
            else
              TextButton.icon(
                onPressed: _ensureSignedIn,
                icon: const Icon(Icons.login_rounded, size: 18, color: CricColors.sky),
                label: const Text('Sign In', style: TextStyle(color: CricColors.sky, fontWeight: FontWeight.w700)),
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (_authError != null && _user == null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: CricColors.gold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: CricColors.gold.withValues(alpha: 0.55)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _authError!,
                          style: const TextStyle(fontSize: 12, color: CricColors.goldLight),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            TextButton.icon(
                              onPressed: () async {
                                await Clipboard.setData(
                                  const ClipboardData(text: CricPulseRepository.releaseSha1),
                                );
                                _toast('SHA-1 copied to clipboard');
                              },
                              icon: const Icon(Icons.copy_rounded, size: 15),
                              label: const Text('Copy SHA-1'),
                            ),
                            TextButton(
                              onPressed: () => setState(() => _authError = null),
                              child: const Text('Dismiss'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: IndexedStack(
                  index: _navIndex,
                  children: [
                    _buildLiveTab(matches, active, inn1, inn2, inn1Balls, inn2Balls, isOwner),
                    _buildScorecardTab(active, inn1, inn2),
                    _buildTeamsTab(),
                    _buildMatchesTab(matches, active),
                  ],
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: (_navIndex == 0 || _navIndex == 3)
            ? FloatingActionButton.extended(
                backgroundColor: CricColors.emerald,
                foregroundColor: const Color(0xFF022C22),
                onPressed: _busy ? null : () => _handleCreateMatch(),
                icon: const Icon(Icons.add_rounded),
                label: const Text('New Match', style: TextStyle(fontWeight: FontWeight.w800)),
              )
            : (_navIndex == 2
                ? FloatingActionButton.extended(
                    backgroundColor: CricColors.emerald,
                    foregroundColor: const Color(0xFF022C22),
                    onPressed: () => _handleSaveTeam(),
                    icon: const Icon(Icons.group_add_rounded),
                    label: const Text('Add Team', style: TextStyle(fontWeight: FontWeight.w800)),
                  )
                : null),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _navIndex,
          onDestinationSelected: (i) => setState(() => _navIndex = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.live_tv_rounded), label: 'Live'),
            NavigationDestination(icon: Icon(Icons.assessment_rounded), label: 'Scorecard'),
            NavigationDestination(icon: Icon(Icons.shield_rounded), label: 'Teams'),
            NavigationDestination(icon: Icon(Icons.sports_cricket_rounded), label: 'Matches'),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveTab(
    List<MatchDoc> matches,
    MatchDoc? active,
    ComputedInnings? inn1,
    ComputedInnings? inn2,
    List<StoredBallEvent> inn1Balls,
    List<StoredBallEvent> inn2Balls,
    bool isOwner,
  ) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: CricColors.emerald));
    }
    if (active == null || inn1 == null || inn2 == null) {
      return _EmptyHero(
        busy: _busy,
        onNewMatch: () => _handleCreateMatch(),
        onSampleMatch: _handleLoadSample,
      );
    }

    final activeBalls = active.currentInnings == 2 ? inn2Balls : inn1Balls;
    final recent = (active.currentInnings == 2 ? inn2 : inn1).enrichedBalls.reversed.take(10).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 96),
      children: [
        if (matches.length > 1) ...[
          SizedBox(
            height: 98,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: matches.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, idx) {
                final m = matches[idx];
                final selected = m.id == active.id;
                final t1 = m.teamByKey(m.innings1.battingTeam);
                final t2 = m.teamByKey(m.innings2.battingTeam);
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedMatchId = m.id);
                    _syncBallSubscription();
                  },
                  child: Container(
                    width: 215,
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: selected
                          ? CricColors.emerald.withValues(alpha: 0.14)
                          : CricColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected ? CricColors.emerald : CricColors.border,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                m.tournament,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10, color: CricColors.textMuted, fontWeight: FontWeight.w700),
                              ),
                            ),
                            Text(
                              m.status == MatchStatus.live ? '● LIVE' : 'FINAL',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: m.status == MatchStatus.live
                                    ? CricColors.liveRed
                                    : CricColors.emeraldLight,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(t1.shortName, style: const TextStyle(fontWeight: FontWeight.w800)),
                            Text(
                              '${m.innings1.runs}/${m.innings1.wickets} (${CricketEngine.formatOvers(m.innings1.legalBalls)})',
                              style: CricText.display(16),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(t2.shortName, style: const TextStyle(fontWeight: FontWeight.w800)),
                            Text(
                              m.currentInnings == 2
                                  ? '${m.innings2.runs}/${m.innings2.wickets} (${CricketEngine.formatOvers(m.innings2.legalBalls)})'
                                  : '—',
                              style: CricText.display(16, color: CricColors.textMuted),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],

        HeroScoreboardCard(
          match: active,
          inn1: inn1,
          inn2: inn2,
          isOwner: isOwner,
          flashLabel: _flashLabel,
          flashColor: _flashColor,
          onShare: () async {
            final link = '${CricPulseRepository.webShareBase}?match=${active.id}';
            await Clipboard.setData(ClipboardData(text: link));
            _toast('Live link copied! Viewers can also watch in real time.');
          },
          onEditTeams: () async {
            final res = await showMatchFormSheet(
              context,
              editing: active,
              savedTeams: _savedTeams,
            );
            if (res == null) return;
            var updated = active.copyWith(
              title: '${res.teamA.name} vs ${res.teamB.name}',
              tournament: res.tournament,
              venue: res.venue,
              format: res.format,
              oversPerInnings: res.oversPerInnings,
              wicketsPerInnings: res.wicketsPerInnings,
              isPublic: res.isPublic,
              teamA: res.teamA,
              teamB: res.teamB,
            );
            final i1 = CricketEngine.computeInnings(updated.innings1, inn1Balls, updated.oversPerInnings);
            final i2 = CricketEngine.computeInnings(updated.innings2, inn2Balls, updated.oversPerInnings);
            updated = updated.copyWith(resultText: CricketEngine.liveStatusText(updated, i1, i2));
            await widget.repo.saveMatch(updated);
            _toast('Teams updated');
          },
          onEditPlayers: () async {
            final cur = active.activeInnings;
            final res = await showPlayersSheet(
              context,
              title: 'Active Crease Players',
              striker: cur.striker,
              nonStriker: cur.nonStriker,
              bowler: cur.bowler,
            );
            if (res == null) return;
            final nextInn = cur.copyWith(
              striker: res.striker,
              nonStriker: res.nonStriker,
              bowler: res.bowler,
            );
            await widget.repo.saveMatch(
              active.copyWith(
                innings1: active.currentInnings == 1 ? nextInn : active.innings1,
                innings2: active.currentInnings == 2 ? nextInn : active.innings2,
              ),
            );
            _toast('Players updated');
          },
        ),
        const SizedBox(height: 14),

        ScorerDeck(
          match: active,
          isOwner: isOwner,
          isSignedIn: _user != null,
          busy: _busy,
          canUndo: activeBalls.isNotEmpty,
          onScoreBall: (r, ex, exR) =>
              _scoreBall(active, inn1Balls, inn2Balls, r, ex, exR),
          onWicket: () async {
            final cur = active.activeInnings;
            final res = await showWicketSheet(
              context,
              striker: cur.striker.isEmpty ? 'Batter 1' : cur.striker,
              nonStriker: cur.nonStriker,
            );
            if (res == null) return;
            await _scoreBall(
              active,
              inn1Balls,
              inn2Balls,
              res.runs,
              ExtraType.none,
              0,
              isWicket: true,
              wicketType: res.type,
              outPlayer: res.outPlayer,
              fielder: res.fielder,
              nextBatter: res.nextBatter,
            );
          },
          onUndo: () => _handleUndo(active, inn1Balls, inn2Balls),
          onSwapStrike: () async {
            final cur = active.activeInnings;
            final nextInn = cur.copyWith(
              striker: cur.nonStriker,
              nonStriker: cur.striker,
            );
            await widget.repo.saveMatch(
              active.copyWith(
                innings1: active.currentInnings == 1 ? nextInn : active.innings1,
                innings2: active.currentInnings == 2 ? nextInn : active.innings2,
              ),
            );
            _toast('Strike swapped');
          },
          onPlayers: () async {
            final cur = active.activeInnings;
            final res = await showPlayersSheet(
              context,
              title: 'Active Crease Players',
              striker: cur.striker,
              nonStriker: cur.nonStriker,
              bowler: cur.bowler,
            );
            if (res == null) return;
            final nextInn = cur.copyWith(
              striker: res.striker,
              nonStriker: res.nonStriker,
              bowler: res.bowler,
            );
            await widget.repo.saveMatch(
              active.copyWith(
                innings1: active.currentInnings == 1 ? nextInn : active.innings1,
                innings2: active.currentInnings == 2 ? nextInn : active.innings2,
              ),
            );
            _toast('Players updated');
          },
          onAdjust: () async {
            final cur = active.activeInnings;
            final res = await showAdjustSheet(
              context,
              currentRuns: cur.runs,
              currentWickets: cur.wickets,
              currentBalls: cur.legalBalls,
            );
            if (res == null) return;
            var nextInn = cur.copyWith(
              manualRuns: (cur.manualRuns + res.deltaRuns).clamp(-500, 500),
              manualWickets: (cur.manualWickets + res.deltaWickets).clamp(-10, 10),
              manualLegalBalls: (cur.manualLegalBalls + res.deltaBalls).clamp(-350, 350),
            );
            final stats = CricketEngine.computeInnings(
              nextInn,
              active.currentInnings == 1 ? inn1Balls : inn2Balls,
              active.oversPerInnings,
            );
            nextInn = nextInn.copyWith(
              runs: stats.totalRuns,
              wickets: stats.totalWickets,
              legalBalls: stats.legalBalls,
            );
            var updated = active.copyWith(
              innings1: active.currentInnings == 1 ? nextInn : active.innings1,
              innings2: active.currentInnings == 2 ? nextInn : active.innings2,
            );
            final i1 = CricketEngine.computeInnings(updated.innings1, inn1Balls, updated.oversPerInnings);
            final i2 = CricketEngine.computeInnings(updated.innings2, inn2Balls, updated.oversPerInnings);
            updated = updated.copyWith(resultText: CricketEngine.liveStatusText(updated, i1, i2));
            await widget.repo.saveMatch(updated);
            _toast('Score adjusted');
          },
          onStartInnings2: () async {
            final t2 = active.teamByKey(active.innings2.battingTeam);
            final b2 = active.teamByKey(active.innings2.bowlingTeam);
            final res = await showPlayersSheet(
              context,
              title: 'Start 2nd Innings (${t2.shortName})',
              striker: t2.players.isNotEmpty ? t2.players.first : 'Opener 1',
              nonStriker: t2.players.length > 1 ? t2.players[1] : 'Opener 2',
              bowler: b2.players.isNotEmpty ? b2.players.first : 'Bowler 1',
            );
            if (res == null) return;
            final nextInn2 = CricketEngine.emptyInnings(
              active.innings2.battingTeam,
              active.innings2.bowlingTeam,
              striker: res.striker,
              nonStriker: res.nonStriker,
              bowler: res.bowler,
            );
            final target = (inn1.totalRuns + 1).clamp(1, 1000);
            var updated = active.copyWith(
              currentInnings: 2,
              target: target,
              status: MatchStatus.live,
              innings2: nextInn2,
            );
            final i2 = CricketEngine.computeInnings(nextInn2, [], active.oversPerInnings);
            updated = updated.copyWith(resultText: CricketEngine.liveStatusText(updated, inn1, i2));
            await widget.repo.saveMatch(updated);
            _toast('2nd innings started! Target $target');
          },
          onEndMatch: () async {
            final ok = await showConfirmDialog(
              context,
              title: 'End Match as Final?',
              message: 'Mark "${active.title}" as completed?',
              confirmLabel: 'End Match',
            );
            if (!ok) return;
            final updated = active.copyWith(
              status: MatchStatus.completed,
              resultText: CricketEngine.liveStatusText(
                active.copyWith(status: MatchStatus.completed),
                inn1,
                inn2,
              ),
            );
            await widget.repo.saveMatch(updated);
            _toast('Match marked final');
          },
          onReopen: () async {
            final updated = active.copyWith(
              status: MatchStatus.live,
              resultText: CricketEngine.liveStatusText(
                active.copyWith(status: MatchStatus.live),
                inn1,
                inn2,
              ),
            );
            await widget.repo.saveMatch(updated);
            _toast('Match reopened');
          },
          onSignIn: _ensureSignedIn,
          onCreateMatch: () => _handleCreateMatch(),
        ),
        const SizedBox(height: 14),

        BroadcastChartsCard(match: active, inn1: inn1, inn2: inn2),
        const SizedBox(height: 14),

        if (recent.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'RECENT BALL COMMENTARY',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
                color: CricColors.textMuted,
              ),
            ),
          ),
          ...recent.map((b) => _CommTile(ball: b)),
        ],
      ],
    );
  }

  Widget _buildScorecardTab(MatchDoc? active, ComputedInnings? inn1, ComputedInnings? inn2) {
    if (active == null || inn1 == null || inn2 == null) {
      return const Center(
        child: Text('No match selected yet.', style: TextStyle(color: CricColors.textMuted)),
      );
    }
    final t1 = active.teamByKey(active.innings1.battingTeam);
    final t2 = active.teamByKey(active.innings2.battingTeam);
    final activeBalls =
        (active.currentInnings == 2 ? inn2 : inn1).enrichedBalls.reversed.where((b) {
      if (_commFilter == 'WICKETS') return b.category == BallCategory.wicket;
      if (_commFilter == 'BOUNDARIES') {
        return b.category == BallCategory.four || b.category == BallCategory.six;
      }
      if (_commFilter == 'EXTRAS') return b.category == BallCategory.extra;
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 96),
      children: [
        if (active.currentInnings == 2) ...[
          _InningsCard(title: '2nd Innings • ${t2.name}', stats: inn2),
          const SizedBox(height: 14),
        ],
        _InningsCard(title: '1st Innings • ${t1.name}', stats: inn1),
        const SizedBox(height: 16),
        const Text(
          'BALL-BY-BALL COMMENTARY',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
            color: CricColors.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: ['ALL', 'BOUNDARIES', 'WICKETS', 'EXTRAS'].map((f) {
            final selected = _commFilter == f;
            return ChoiceChip(
              selected: selected,
              selectedColor: CricColors.emerald,
              label: Text(
                f == 'ALL'
                    ? 'All'
                    : f == 'BOUNDARIES'
                        ? '4s & 6s'
                        : f == 'WICKETS'
                            ? 'Wickets'
                            : 'Extras',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? const Color(0xFF022C22) : CricColors.textPrimary,
                ),
              ),
              onSelected: (_) => setState(() => _commFilter = f),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        if (activeBalls.isEmpty)
          const Text('No deliveries match this filter yet.',
              style: TextStyle(color: CricColors.textMuted))
        else
          ...activeBalls.map((b) => _CommTile(ball: b)),
      ],
    );
  }

  Widget _buildTeamsTab() {
    if (_user == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shield_outlined, size: 54, color: CricColors.emeraldLight),
              const SizedBox(height: 12),
              const Text(
                'Save Custom Teams & Squads',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Sign in with Google to create reusable team names, jersey colors, and player lists.',
                textAlign: TextAlign.center,
                style: TextStyle(color: CricColors.textMuted),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: CricColors.emerald,
                  foregroundColor: const Color(0xFF022C22),
                ),
                onPressed: _ensureSignedIn,
                icon: const Icon(Icons.login_rounded),
                label: const Text('Sign In with Google', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      );
    }
    if (_savedTeams.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.groups_rounded, size: 54, color: CricColors.sky),
              const SizedBox(height: 12),
              const Text('No saved teams yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text(
                'Tap + Add Team below to build your tournament roster.',
                textAlign: TextAlign.center,
                style: TextStyle(color: CricColors.textMuted),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 96),
      itemCount: _savedTeams.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, idx) {
        final t = _savedTeams[idx];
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
                  TeamCrest(shortName: t.shortName, colorHex: t.color, size: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        Text(
                          (t.homeGround ?? '').isEmpty ? '${t.players.length} players' : t.homeGround!,
                          style: const TextStyle(fontSize: 12, color: CricColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_rounded, size: 19),
                    onPressed: () => _handleSaveTeam(editing: t),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 19, color: CricColors.crimson),
                    onPressed: () async {
                      final ok = await showConfirmDialog(
                        context,
                        title: 'Delete Team?',
                        message: 'Remove "${t.name}" from your saved teams?',
                        confirmLabel: 'Delete',
                      );
                      if (ok) {
                        await widget.repo.deleteTeam(t.id);
                        _toast('Team deleted');
                      }
                    },
                  ),
                ],
              ),
              if (t.players.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: t.players
                      .take(8)
                      .map(
                        (p) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: CricColors.surface2,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: CricColors.border),
                          ),
                          child: Text(p, style: const TextStyle(fontSize: 11.5, color: CricColors.textMuted)),
                        ),
                      )
                      .toList(),
                ),
              ],
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => _handleCreateMatch(presetTeam: t),
                  child: Text('Start Match With ${t.shortName}'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMatchesTab(List<MatchDoc> matches, MatchDoc? active) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = matches.where((m) {
      if (q.isEmpty) return true;
      return m.title.toLowerCase().contains(q) ||
          m.tournament.toLowerCase().contains(q) ||
          m.venue.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 96),
      children: [
        TextField(
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: 'Search teams, tournament, or ground...',
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _busy ? null : _handleLoadSample,
          icon: const Icon(Icons.auto_awesome_rounded, color: CricColors.goldLight),
          label: const Text('Load Sample T20 Thriller'),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No matches found.', style: TextStyle(color: CricColors.textMuted)),
            ),
          )
        else
          ...filtered.map((m) {
            final t1 = m.teamByKey(m.innings1.battingTeam);
            final t2 = m.teamByKey(m.innings2.battingTeam);
            final mine = _user != null && m.ownerId == _user!.uid;
            final isCur = active?.id == m.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: CricColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: isCur ? CricColors.emerald : CricColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            m.tournament,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: CricColors.textMuted),
                          ),
                        ),
                        if (m.status == MatchStatus.live)
                          const PulsingLiveBadge()
                        else
                          Text(
                            m.status == MatchStatus.completed ? 'FINAL' : 'BREAK',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: CricColors.emeraldLight),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        TeamCrest(shortName: t1.shortName, colorHex: t1.color, size: 30),
                        const SizedBox(width: 8),
                        Expanded(child: Text(t1.name, style: const TextStyle(fontWeight: FontWeight.w700))),
                        Text('${m.innings1.runs}/${m.innings1.wickets}', style: CricText.display(20)),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        TeamCrest(shortName: t2.shortName, colorHex: t2.color, size: 30),
                        const SizedBox(width: 8),
                        Expanded(child: Text(t2.name, style: const TextStyle(fontWeight: FontWeight.w700))),
                        Text(
                          m.currentInnings == 2 ? '${m.innings2.runs}/${m.innings2.wickets}' : '—',
                          style: CricText.display(20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(m.resultText, style: const TextStyle(fontSize: 12, color: CricColors.textMuted)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: isCur ? CricColors.surface3 : CricColors.emerald,
                              foregroundColor: isCur ? CricColors.textPrimary : const Color(0xFF022C22),
                            ),
                            onPressed: () {
                              setState(() {
                                _selectedMatchId = m.id;
                                _navIndex = 0;
                              });
                              _syncBallSubscription();
                            },
                            child: Text(isCur ? 'Viewing Now' : 'Open Scoreboard',
                                style: const TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ),
                        if (mine) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: CricColors.crimson),
                            onPressed: () async {
                              final ok = await showConfirmDialog(
                                context,
                                title: 'Delete Match?',
                                message: 'Delete "${m.title}" permanently?',
                                confirmLabel: 'Delete',
                              );
                              if (!ok) return;
                              await widget.repo.deleteMatch(m.id);
                              if (_selectedMatchId == m.id) {
                                setState(() => _selectedMatchId = null);
                              }
                              _syncBallSubscription();
                              _toast('Match deleted');
                            },
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _EmptyHero extends StatelessWidget {
  const _EmptyHero({
    required this.busy,
    required this.onNewMatch,
    required this.onSampleMatch,
  });

  final bool busy;
  final VoidCallback onNewMatch;
  final VoidCallback onSampleMatch;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0F292E), CricColors.surface],
            ),
            border: Border.all(color: CricColors.emerald.withValues(alpha: 0.4)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PulsingLiveBadge(label: 'BROADCAST READY'),
              const SizedBox(height: 16),
              Text(
                'LIVE CRICKET\nSCOREBOARD',
                textAlign: TextAlign.center,
                style: CricText.display(36, letterSpacing: 1.4, height: 1.02),
              ),
              const SizedBox(height: 12),
              const Text(
                'Add custom team names, jersey colors & players. Everyone watching sees live ball-by-ball updates, charts & full scorecards instantly.',
                textAlign: TextAlign.center,
                style: TextStyle(color: CricColors.textMuted, fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: CricColors.emerald,
                    foregroundColor: const Color(0xFF022C22),
                    minimumSize: const Size.fromHeight(50),
                  ),
                  onPressed: busy ? null : onNewMatch,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Start Your First Match', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    side: const BorderSide(color: CricColors.sky),
                    foregroundColor: CricColors.sky,
                  ),
                  onPressed: busy ? null : onSampleMatch,
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text('Load Sample T20 Thriller', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InningsCard extends StatelessWidget {
  const _InningsCard({required this.title, required this.stats});
  final String title;
  final ComputedInnings stats;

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
                child: Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
              ),
              Text(
                '${stats.totalRuns}/${stats.totalWickets} (${stats.oversText})',
                style: CricText.display(20, color: CricColors.emeraldLight),
              ),
            ],
          ),
          const Divider(color: CricColors.border, height: 18),
          const Row(
            children: [
              Expanded(flex: 4, child: Text('BATTER', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: CricColors.textMuted))),
              Expanded(child: Text('R', textAlign: TextAlign.right, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: CricColors.textMuted))),
              Expanded(child: Text('B', textAlign: TextAlign.right, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: CricColors.textMuted))),
              Expanded(child: Text('4s', textAlign: TextAlign.right, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: CricColors.textMuted))),
              Expanded(child: Text('6s', textAlign: TextAlign.right, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: CricColors.textMuted))),
              Expanded(flex: 2, child: Text('SR', textAlign: TextAlign.right, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: CricColors.textMuted))),
            ],
          ),
          const SizedBox(height: 6),
          ...stats.batters.map(
            (b) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${b.name}${b.isOnStrike ? ' *' : ''}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: b.isAtCrease ? FontWeight.w800 : FontWeight.w600,
                            color: b.isAtCrease ? CricColors.emeraldLight : CricColors.textPrimary,
                          ),
                        ),
                        Text(b.out ? b.dismissalText : 'not out',
                            style: const TextStyle(fontSize: 10.5, color: CricColors.textMuted)),
                      ],
                    ),
                  ),
                  Expanded(child: Text('${b.runs}', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w800))),
                  Expanded(child: Text('${b.balls}', textAlign: TextAlign.right, style: const TextStyle(color: CricColors.textMuted))),
                  Expanded(child: Text('${b.fours}', textAlign: TextAlign.right, style: const TextStyle(color: CricColors.sky))),
                  Expanded(child: Text('${b.sixes}', textAlign: TextAlign.right, style: const TextStyle(color: CricColors.goldLight))),
                  Expanded(flex: 2, child: Text(b.strikeRate.toStringAsFixed(0), textAlign: TextAlign.right, style: const TextStyle(color: CricColors.textMuted))),
                ],
              ),
            ),
          ),
          const Divider(color: CricColors.border, height: 16),
          Text(
            'Extras: ${stats.totalExtras} (WD ${stats.wides}, NB ${stats.noBalls}, B ${stats.byes}, LB ${stats.legByes})',
            style: const TextStyle(fontSize: 12, color: CricColors.textMuted),
          ),
          if (stats.fallOfWickets.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: stats.fallOfWickets
                  .map(
                    (f) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: CricColors.crimson.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: CricColors.crimson.withValues(alpha: 0.45)),
                      ),
                      child: Text(
                        '${f.wicketNumber}-${f.score} (${f.batter}, ${f.overText})',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          const Divider(color: CricColors.border, height: 18),
          const Row(
            children: [
              Expanded(flex: 4, child: Text('BOWLER', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: CricColors.textMuted))),
              Expanded(child: Text('O', textAlign: TextAlign.right, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: CricColors.textMuted))),
              Expanded(child: Text('R', textAlign: TextAlign.right, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: CricColors.textMuted))),
              Expanded(child: Text('W', textAlign: TextAlign.right, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: CricColors.textMuted))),
              Expanded(flex: 2, child: Text('ECO', textAlign: TextAlign.right, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: CricColors.textMuted))),
            ],
          ),
          const SizedBox(height: 5),
          ...stats.bowlers.map(
            (bw) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(
                      '${bw.name}${bw.isCurrent ? ' *' : ''}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: bw.isCurrent ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(child: Text(bw.overs, textAlign: TextAlign.right, style: const TextStyle(color: CricColors.textMuted))),
                  Expanded(child: Text('${bw.runs}', textAlign: TextAlign.right, style: const TextStyle(color: CricColors.textMuted))),
                  Expanded(child: Text('${bw.wickets}', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w800, color: CricColors.emeraldLight))),
                  Expanded(flex: 2, child: Text(bw.economy.toStringAsFixed(1), textAlign: TextAlign.right, style: const TextStyle(color: CricColors.textMuted))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommTile extends StatelessWidget {
  const _CommTile({required this.ball});
  final EnrichedBall ball;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: CricColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CricColors.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              ball.overLabel,
              style: CricText.display(15, color: CricColors.textMuted),
            ),
          ),
          BallSphere(badge: ball.badge, category: ball.category, size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ball.commentary, style: const TextStyle(fontSize: 12.8, height: 1.3)),
                const SizedBox(height: 2),
                Text(
                  'Score ${ball.cumulativeRuns}/${ball.cumulativeWickets} • ${ball.event.bowler} to ${ball.event.batter}',
                  style: const TextStyle(fontSize: 10.8, color: CricColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
