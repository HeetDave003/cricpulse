import '../data/models.dart';

class CricketEngine {
  static String formatOvers(int legalBalls) {
    final safe = legalBalls < 0 ? 0 : legalBalls;
    return '${safe ~/ 6}.${safe % 6}';
  }

  static bool isLegalDelivery(ExtraType extra) =>
      extra != ExtraType.wd && extra != ExtraType.nb;

  static int ballTotalRuns(StoredBallEvent e) {
    if (e.extra == ExtraType.wd || e.extra == ExtraType.nb) {
      return (e.extraRuns < 1 ? 1 : e.extraRuns) + (e.runs < 0 ? 0 : e.runs);
    }
    if (e.extra == ExtraType.b || e.extra == ExtraType.lb) {
      return e.extraRuns > 0 ? e.extraRuns : (e.runs < 0 ? 0 : e.runs);
    }
    return e.runs < 0 ? 0 : e.runs;
  }

  static int ballBatterRuns(StoredBallEvent e) =>
      (e.extra == ExtraType.none || e.extra == ExtraType.nb)
          ? (e.runs < 0 ? 0 : e.runs)
          : 0;

  static int ballBowlerRuns(StoredBallEvent e) =>
      (e.extra == ExtraType.b || e.extra == ExtraType.lb) ? 0 : ballTotalRuns(e);

  static bool isBowlerWicket(WicketType w) =>
      w == WicketType.bowled ||
      w == WicketType.caught ||
      w == WicketType.lbw ||
      w == WicketType.stumped ||
      w == WicketType.hitWicket;

  static String dismissalText(StoredBallEvent e) {
    final f = (e.fielder ?? '').trim();
    final bw = e.bowler.trim().isEmpty ? 'bowler' : e.bowler.trim();
    return switch (e.wicketType) {
      WicketType.bowled => 'b $bw',
      WicketType.caught => f.isNotEmpty ? 'c $f b $bw' : 'c & b $bw',
      WicketType.lbw => 'lbw b $bw',
      WicketType.runOut => f.isNotEmpty ? 'run out ($f)' : 'run out',
      WicketType.stumped => f.isNotEmpty ? 'st $f b $bw' : 'st b $bw',
      WicketType.hitWicket => 'hit wicket b $bw',
      WicketType.retired => 'retired hurt',
      WicketType.none => 'out',
    };
  }

  static String deriveShortName(String name, String fallback) {
    final words =
        name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length >= 2) {
      final code = words
          .map((w) => w[0])
          .join()
          .toUpperCase()
          .replaceAll(RegExp(r'[^A-Z0-9]'), '');
      if (code.isNotEmpty) return code.substring(0, code.length.clamp(0, 4));
    }
    final clean = name.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    return clean.isEmpty ? fallback : clean.substring(0, clean.length.clamp(0, 3));
  }

  static String _sanitizeOwnerName(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty || trimmed.contains('@')) return 'Match Scorer';
    return trimmed.length > 80 ? trimmed.substring(0, 80) : trimmed;
  }

  static TeamKey getBattingTeamKey(
      TeamKey tossWinner, TossDecision tossDecision, int inningsNumber) {
    final first = tossDecision == TossDecision.bat
        ? tossWinner
        : (tossWinner == TeamKey.a ? TeamKey.b : TeamKey.a);
    if (inningsNumber == 1) return first;
    return first == TeamKey.a ? TeamKey.b : TeamKey.a;
  }

  static InningsData emptyInnings(
    TeamKey batting,
    TeamKey bowling, {
    String striker = '',
    String nonStriker = '',
    String bowler = '',
  }) =>
      InningsData(
        battingTeam: batting,
        bowlingTeam: bowling,
        runs: 0,
        wickets: 0,
        legalBalls: 0,
        manualRuns: 0,
        manualWickets: 0,
        manualLegalBalls: 0,
        striker: striker.trim(),
        nonStriker: nonStriker.trim(),
        bowler: bowler.trim(),
      );

  static ComputedInnings computeInnings(
    InningsData inn,
    List<StoredBallEvent> balls,
    int oversPerInnings,
  ) {
    final batterMap = <String, BatterStat>{};
    final bowlerMap = <String, BowlerStat>{};
    final fows = <FallOfWicket>[];
    final enriched = <EnrichedBall>[];
    final overMap = <int, OverSummary>{};
    final overBowlerTrack = <String, ({String bowler, int runs, int legal})>{};

    var logRuns = 0;
    var logWickets = 0;
    var logLegal = 0;
    var wides = 0;
    var noBalls = 0;
    var byes = 0;
    var legByes = 0;
    var order = 0;
    var partRuns = 0;
    var partBalls = 0;

    BatterStat ensureBatter(String name) {
      final key = name.trim().isEmpty ? 'Batter' : name.trim();
      return batterMap.putIfAbsent(key, () {
        order += 1;
        return BatterStat(name: key, order: order);
      });
    }

    BowlerStat ensureBowler(String name) {
      final key = name.trim().isEmpty ? 'Bowler' : name.trim();
      return bowlerMap.putIfAbsent(key, () => BowlerStat(name: key));
    }

    for (var i = 0; i < balls.length; i++) {
      final e = balls[i];
      final legal = isLegalDelivery(e.extra);
      final totalR = ballTotalRuns(e);
      final batR = ballBatterRuns(e);
      final bowlR = ballBowlerRuns(e);

      final overIdx = logLegal ~/ 6;
      final dispBall = legal ? (logLegal % 6) + 1 : logLegal % 6;
      final overLabel = '$overIdx.$dispBall';

      logRuns += totalR;
      if (legal) {
        logLegal += 1;
        partBalls += 1;
      }
      partRuns += totalR;

      if (e.extra == ExtraType.wd) wides += totalR;
      if (e.extra == ExtraType.nb) noBalls += (e.extraRuns < 1 ? 1 : e.extraRuns);
      if (e.extra == ExtraType.b) byes += totalR;
      if (e.extra == ExtraType.lb) legByes += totalR;

      final batStat = ensureBatter(e.batter);
      batStat.runs += batR;
      if (e.extra != ExtraType.wd) batStat.balls += 1;
      if (batR == 4) batStat.fours += 1;
      if (batR == 6) batStat.sixes += 1;
      ensureBatter(e.nonStriker);

      final bwStat = ensureBowler(e.bowler);
      bwStat.runs += bowlR;
      if (legal) bwStat.legalBalls += 1;
      if (e.extra == ExtraType.wd) bwStat.wides += 1;
      if (e.extra == ExtraType.nb) bwStat.noBalls += 1;
      if (e.isWicket && isBowlerWicket(e.wicketType)) bwStat.wickets += 1;

      final trKey = '$overIdx::${e.bowler.trim()}';
      final prevTr = overBowlerTrack[trKey] ?? (bowler: e.bowler.trim(), runs: 0, legal: 0);
      overBowlerTrack[trKey] = (
        bowler: prevTr.bowler,
        runs: prevTr.runs + bowlR,
        legal: prevTr.legal + (legal ? 1 : 0),
      );

      if (e.isWicket) {
        logWickets += 1;
        final outName = (e.outPlayer ?? '').trim().isNotEmpty
            ? e.outPlayer!.trim()
            : e.batter;
        final outStat = ensureBatter(outName);
        outStat.out = true;
        final dText = dismissalText(e);
        outStat.dismissalText = dText;
        fows.add(FallOfWicket(
          wicketNumber: logWickets + inn.manualWickets,
          score: logRuns + inn.manualRuns,
          overText: formatOvers(logLegal + inn.manualLegalBalls),
          batter: outName,
          dismissalText: dText,
        ));
        partRuns = 0;
        partBalls = 0;
      }

      String badge;
      BallCategory cat;
      if (e.isWicket) {
        badge = e.extra == ExtraType.wd
            ? 'WD+W'
            : e.extra == ExtraType.nb
                ? 'NB+W'
                : 'W';
        cat = BallCategory.wicket;
      } else if (e.extra == ExtraType.wd) {
        badge = totalR > 1 ? 'WD+${totalR - 1}' : 'WD';
        cat = BallCategory.extra;
      } else if (e.extra == ExtraType.nb) {
        badge = e.runs > 0 ? 'NB+${e.runs}' : 'NB';
        cat = BallCategory.extra;
      } else if (e.extra == ExtraType.b) {
        badge = 'B$totalR';
        cat = BallCategory.extra;
      } else if (e.extra == ExtraType.lb) {
        badge = 'LB$totalR';
        cat = BallCategory.extra;
      } else if (e.runs == 4) {
        badge = '4';
        cat = BallCategory.four;
      } else if (e.runs == 6) {
        badge = '6';
        cat = BallCategory.six;
      } else if (e.runs == 0) {
        badge = '•';
        cat = BallCategory.dot;
      } else {
        badge = '${e.runs}';
        cat = BallCategory.run;
      }

      final comm = _commentary(e, overLabel, totalR);
      final eb = EnrichedBall(
        index: i,
        overNumber: overIdx,
        overLabel: overLabel,
        badge: badge,
        category: cat,
        totalBallRuns: totalR,
        isLegal: legal,
        cumulativeRuns: logRuns + inn.manualRuns,
        cumulativeWickets: logWickets + inn.manualWickets,
        commentary: comm,
        event: e,
      );
      enriched.add(eb);

      final ovNo = overIdx + 1;
      final ovSum = overMap.putIfAbsent(
        ovNo,
        () => OverSummary(overNumber: ovNo, bowler: e.bowler),
      );
      ovSum.runs += totalR;
      if (e.isWicket) ovSum.wickets += 1;
      ovSum.cumulativeRuns = eb.cumulativeRuns;
      ovSum.cumulativeWickets = eb.cumulativeWickets;
      ovSum.bowler = e.bowler;
      ovSum.balls.add(eb);
    }

    for (final tr in overBowlerTrack.values) {
      if (tr.legal == 6 && tr.runs == 0) {
        final bw = bowlerMap[tr.bowler];
        if (bw != null) bw.maidens += 1;
      }
    }

    if (inn.striker.trim().isNotEmpty) ensureBatter(inn.striker);
    if (inn.nonStriker.trim().isNotEmpty) ensureBatter(inn.nonStriker);
    if (inn.bowler.trim().isNotEmpty) ensureBowler(inn.bowler);

    final batters = batterMap.values.toList()..sort((a, b) => a.order.compareTo(b.order));
    for (final b in batters) {
      b.isOnStrike = b.name == inn.striker.trim() && !b.out;
      b.isAtCrease = b.isOnStrike || (b.name == inn.nonStriker.trim() && !b.out);
    }

    final bowlers = bowlerMap.values.toList();
    for (final bw in bowlers) {
      bw.isCurrent = bw.name == inn.bowler.trim();
    }

    final totalRuns = (balls.isNotEmpty || inn.manualRuns != 0)
        ? (logRuns + inn.manualRuns).clamp(0, 999)
        : inn.runs.clamp(0, 999);
    final totalWickets = (balls.isNotEmpty || inn.manualWickets != 0)
        ? (logWickets + inn.manualWickets).clamp(0, 10)
        : inn.wickets.clamp(0, 10);
    final legalBalls = (balls.isNotEmpty || inn.manualLegalBalls != 0)
        ? (logLegal + inn.manualLegalBalls).clamp(0, 350)
        : inn.legalBalls.clamp(0, 350);

    final oversDec = legalBalls / 6.0;
    final crr = oversDec > 0 ? totalRuns / oversDec : 0.0;
    final projected = oversDec > 0 ? (crr * oversPerInnings).round() : 0;

    final overs = overMap.values.toList()..sort((a, b) => a.overNumber.compareTo(b.overNumber));
    final curOvIdx = logLegal ~/ 6;
    final activeOvBalls = enriched.where((b) => b.overNumber == curOvIdx).toList();
    final currentOverBalls = activeOvBalls.isNotEmpty
        ? activeOvBalls
        : (overs.isNotEmpty ? overs.last.balls : <EnrichedBall>[]);

    BatterStat? strikerStat;
    BatterStat? nonStrikerStat;
    for (final b in batters) {
      if (b.isOnStrike) strikerStat = b;
      if (b.isAtCrease && !b.isOnStrike) nonStrikerStat = b;
    }
    BowlerStat? bowlerStat;
    for (final bw in bowlers) {
      if (bw.isCurrent) bowlerStat = bw;
    }

    return ComputedInnings(
      totalRuns: totalRuns,
      totalWickets: totalWickets,
      legalBalls: legalBalls,
      crr: crr,
      wides: wides,
      noBalls: noBalls,
      byes: byes,
      legByes: legByes,
      batters: batters,
      bowlers: bowlers,
      fallOfWickets: fows,
      overs: overs,
      enrichedBalls: enriched,
      currentOverBalls: currentOverBalls,
      lastOverRuns: overs.isNotEmpty ? overs.last.runs : 0,
      partnershipRuns: partRuns,
      partnershipBalls: partBalls,
      projectedScore: projected,
      strikerStat: strikerStat,
      nonStrikerStat: nonStrikerStat,
      bowlerStat: bowlerStat,
    );
  }

  static String _commentary(StoredBallEvent e, String overLabel, int totalR) {
    if ((e.note ?? '').trim().isNotEmpty) return e.note!.trim();
    if (e.isWicket) {
      return 'OUT! ${e.bowler} to ${e.batter} — ${dismissalText(e)} ($overLabel)!';
    }
    if (e.extra == ExtraType.wd) {
      return 'Wide! ${e.bowler} strays outside the line. $totalR extra${totalR == 1 ? '' : 's'}.';
    }
    if (e.extra == ExtraType.nb) {
      return 'NO BALL! ${e.bowler} oversteps.${e.runs > 0 ? ' ${e.batter} scores ${e.runs}!' : ''} Free hit next.';
    }
    if (e.extra == ExtraType.b) return '$totalR Bye${totalR == 1 ? '' : 's'} taken by ${e.batter}.';
    if (e.extra == ExtraType.lb) return '$totalR Leg Bye${totalR == 1 ? '' : 's'} off the pads.';
    if (e.runs == 6) return 'MAXIMUM! ${e.batter} launches ${e.bowler} into the stands!';
    if (e.runs == 4) return 'FOUR! Pure timing from ${e.batter} past the boundary!';
    if (e.runs == 0) return 'Dot ball. Tight line from ${e.bowler} to ${e.batter}.';
    return '${e.runs} run${e.runs == 1 ? '' : 's'} pushed by ${e.batter} off ${e.bowler}.';
  }

  static double requiredRunRate(int target, ComputedInnings inn2, int oversPerInnings) {
    final need = target - inn2.totalRuns;
    final left = oversPerInnings * 6 - inn2.legalBalls;
    if (need <= 0) return 0;
    if (left <= 0) return 99.99;
    return need / (left / 6.0);
  }

  static String liveStatusText(MatchDoc m, ComputedInnings inn1, ComputedInnings inn2) {
    final t1 = m.teamByKey(m.innings1.battingTeam);
    final t2 = m.teamByKey(m.innings2.battingTeam);
    final maxBalls = m.oversPerInnings * 6;

    if (m.status == MatchStatus.upcoming) {
      final toss = m.teamByKey(m.tossWinner);
      return '${toss.shortName} won toss & chose to ${EnumCodec.tossToWire(m.tossDecision).toLowerCase()}';
    }
    if (m.status == MatchStatus.inningsBreak) {
      return 'Innings break • ${t2.shortName} need ${inn1.totalRuns + 1} from ${m.oversPerInnings} ov';
    }
    if (m.currentInnings == 1) {
      final toss = m.teamByKey(m.tossWinner);
      if (m.status == MatchStatus.completed) {
        return '${t1.name} finished ${inn1.totalRuns}/${inn1.totalWickets} (${inn1.oversText} ov)';
      }
      return '${toss.shortName} chose to ${EnumCodec.tossToWire(m.tossDecision).toLowerCase()} • Proj ${inn1.projectedScore}';
    }

    final target = inn1.totalRuns + 1;
    final need = target - inn2.totalRuns;
    final ballsLeft = (maxBalls - inn2.legalBalls).clamp(0, maxBalls);
    final wktsLeft = (m.wicketsPerInnings - inn2.totalWickets).clamp(0, 10);

    if (need <= 0) {
      return '${t2.name} won by $wktsLeft wicket${wktsLeft == 1 ? '' : 's'}';
    }
    if (ballsLeft == 0 || inn2.totalWickets >= m.wicketsPerInnings) {
      if (inn2.totalRuns == inn1.totalRuns) return 'Match tied!';
      final margin = inn1.totalRuns - inn2.totalRuns;
      return '${t1.name} won by $margin run${margin == 1 ? '' : 's'}';
    }
    return '${t2.shortName} need $need run${need == 1 ? '' : 's'} from $ballsLeft ball${ballsLeft == 1 ? '' : 's'}';
  }

  static ({int battingPct, int bowlingPct}) winProbability(
      MatchDoc m, ComputedInnings inn1, ComputedInnings inn2) {
    if (m.currentInnings == 1 || m.target <= 0) {
      final ratio = inn1.crr / 8.5;
      final penalty = inn1.totalWickets * 4.5;
      final pct = (48 + (ratio - 1) * 28 - penalty).round().clamp(18, 88);
      return (battingPct: pct, bowlingPct: 100 - pct);
    }
    final need = m.target - inn2.totalRuns;
    final left = (m.oversPerInnings * 6 - inn2.legalBalls).clamp(0, 350);
    final wktsLeft = (m.wicketsPerInnings - inn2.totalWickets).clamp(0, 10);
    if (need <= 0) return (battingPct: 100, bowlingPct: 0);
    if (left == 0 || wktsLeft == 0) return (battingPct: 0, bowlingPct: 100);

    final rrr = need / (left / 6.0);
    final wktFactor = wktsLeft / (m.wicketsPerInnings < 1 ? 1 : m.wicketsPerInnings);
    final pct = (50 + (8.8 - rrr) * 8.5 + (wktFactor - 0.5) * 38).round().clamp(4, 96);
    return (battingPct: pct, bowlingPct: 100 - pct);
  }

  static ({MatchDoc updatedMatch, StoredBallEvent newBall}) applyBall({
    required MatchDoc match,
    required List<StoredBallEvent> inn1Balls,
    required List<StoredBallEvent> inn2Balls,
    required int runs,
    required ExtraType extra,
    required int extraRuns,
    bool isWicket = false,
    WicketType wicketType = WicketType.none,
    String? outPlayer,
    String? fielder,
    String? nextBatter,
  }) {
    final innNum = match.currentInnings;
    final cur = match.activeInnings;
    final existing = innNum == 1 ? inn1Balls : inn2Balls;
    final now = DateTime.now().millisecondsSinceEpoch;
    final safeTs = now < match.updatedAt ? match.updatedAt : now;

    final ball = StoredBallEvent(
      innings: innNum,
      seq: existing.length.clamp(0, 449),
      runs: runs.clamp(0, 7),
      extra: extra,
      extraRuns: extraRuns.clamp(0, 7),
      isWicket: isWicket,
      wicketType: isWicket ? wicketType : WicketType.none,
      batter: cur.striker.trim().isNotEmpty ? cur.striker.trim() : 'Batter 1',
      nonStriker:
          cur.nonStriker.trim().isNotEmpty ? cur.nonStriker.trim() : 'Batter 2',
      bowler: cur.bowler.trim().isNotEmpty ? cur.bowler.trim() : 'Bowler 1',
      ts: safeTs,
      outPlayer: isWicket ? (outPlayer ?? cur.striker) : null,
      fielder: isWicket ? fielder : null,
    );

    final nextLog = [...existing, ball];
    final tempStats = computeInnings(cur, nextLog, match.oversPerInnings);

    var nextStriker = cur.striker;
    var nextNonStriker = cur.nonStriker;
    final runningRuns = extra == ExtraType.wd
        ? ((extraRuns - 1).clamp(0, 7) + runs.clamp(0, 7))
        : (extra == ExtraType.nb ? runs.clamp(0, 7) : ballTotalRuns(ball));

    if (runningRuns % 2 == 1) {
      final tmp = nextStriker;
      nextStriker = nextNonStriker;
      nextNonStriker = tmp;
    }
    if (isLegalDelivery(extra) &&
        tempStats.legalBalls > 0 &&
        tempStats.legalBalls % 6 == 0) {
      final tmp = nextStriker;
      nextStriker = nextNonStriker;
      nextNonStriker = tmp;
    }

    if (isWicket && (nextBatter ?? '').trim().isNotEmpty) {
      final incoming = nextBatter!.trim();
      final outTarget = (outPlayer ?? cur.striker).trim();
      if (outTarget == cur.nonStriker.trim()) {
        if (nextNonStriker == cur.nonStriker) {
          nextNonStriker = incoming;
        } else {
          nextStriker = incoming;
        }
      } else {
        if (nextStriker == cur.striker) {
          nextStriker = incoming;
        } else {
          nextNonStriker = incoming;
        }
      }
    }

    final nextInn = cur.copyWith(
      runs: tempStats.totalRuns,
      wickets: tempStats.totalWickets,
      legalBalls: tempStats.legalBalls,
      striker: nextStriker,
      nonStriker: nextNonStriker,
    );

    var updated = match.copyWith(
      innings1: innNum == 1 ? nextInn : match.innings1,
      innings2: innNum == 2 ? nextInn : match.innings2,
      status: match.status == MatchStatus.upcoming ? MatchStatus.live : match.status,
      updatedAt: safeTs,
    );

    final i1 = computeInnings(
      updated.innings1,
      innNum == 1 ? nextLog : inn1Balls,
      match.oversPerInnings,
    );
    final i2 = computeInnings(
      updated.innings2,
      innNum == 2 ? nextLog : inn2Balls,
      match.oversPerInnings,
    );
    final maxBalls = match.oversPerInnings * 6;

    if (innNum == 1) {
      if (i1.legalBalls >= maxBalls || i1.totalWickets >= match.wicketsPerInnings) {
        updated = updated.copyWith(
          status: MatchStatus.inningsBreak,
          target: (i1.totalRuns + 1).clamp(1, 1000),
        );
      }
    } else {
      final target = (i1.totalRuns + 1).clamp(1, 1000);
      updated = updated.copyWith(target: target);
      if (i2.totalRuns >= target ||
          i2.legalBalls >= maxBalls ||
          i2.totalWickets >= match.wicketsPerInnings) {
        updated = updated.copyWith(status: MatchStatus.completed);
      }
    }

    updated = updated.copyWith(resultText: liveStatusText(updated, i1, i2));
    return (updatedMatch: updated, newBall: ball);
  }

  static ({MatchDoc updatedMatch, StoredBallEvent? removed}) undoLast({
    required MatchDoc match,
    required List<StoredBallEvent> inn1Balls,
    required List<StoredBallEvent> inn2Balls,
  }) {
    final innNum = match.currentInnings;
    final existing = innNum == 1 ? inn1Balls : inn2Balls;
    if (existing.isEmpty) return (updatedMatch: match, removed: null);

    final last = existing.last;
    final nextLog = existing.sublist(0, existing.length - 1);
    final now = DateTime.now().millisecondsSinceEpoch;
    final safeTs = now < match.updatedAt ? match.updatedAt : now;
    final tempInn = match.activeInnings.copyWith(
      striker: last.batter,
      nonStriker: last.nonStriker,
      bowler: last.bowler,
    );
    final stats = computeInnings(tempInn, nextLog, match.oversPerInnings);
    final nextInn = tempInn.copyWith(
      runs: stats.totalRuns,
      wickets: stats.totalWickets,
      legalBalls: stats.legalBalls,
    );

    var updated = match.copyWith(
      innings1: innNum == 1 ? nextInn : match.innings1,
      innings2: innNum == 2 ? nextInn : match.innings2,
      status: MatchStatus.live,
      updatedAt: safeTs,
    );

    final i1 = computeInnings(
      updated.innings1,
      innNum == 1 ? nextLog : inn1Balls,
      match.oversPerInnings,
    );
    final i2 = computeInnings(
      updated.innings2,
      innNum == 2 ? nextLog : inn2Balls,
      match.oversPerInnings,
    );
    updated = updated.copyWith(resultText: liveStatusText(updated, i1, i2));
    return (updatedMatch: updated, removed: last);
  }

  static ({MatchDoc match, List<StoredBallEvent> balls}) buildSampleMatch({
    required String ownerId,
    required String ownerName,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final base = now - 25 * 60 * 1000;
    const teamA = TeamInfo(
      name: 'Mumbai Mavericks',
      shortName: 'MUM',
      color: '#2563EB',
      players: ['R. Sharma', 'I. Kishan', 'S. Yadav', 'H. Pandya', 'J. Bumrah', 'P. Chawla', 'A. Madhwal'],
    );
    const teamB = TeamInfo(
      name: 'Bengaluru Titans',
      shortName: 'BLR',
      color: '#DC2626',
      players: ['V. Kohli', 'F. du Plessis', 'R. Patidar', 'G. Maxwell', 'M. Siraj', 'Y. Dayal', 'W. Hasaranga'],
    );

    final inn1 = <StoredBallEvent>[
      StoredBallEvent(innings: 1, seq: 0, runs: 4, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'R. Sharma', nonStriker: 'I. Kishan', bowler: 'M. Siraj', ts: base + 1000),
      StoredBallEvent(innings: 1, seq: 1, runs: 1, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'R. Sharma', nonStriker: 'I. Kishan', bowler: 'M. Siraj', ts: base + 2000),
      StoredBallEvent(innings: 1, seq: 2, runs: 6, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'I. Kishan', nonStriker: 'R. Sharma', bowler: 'M. Siraj', ts: base + 3000),
      StoredBallEvent(innings: 1, seq: 3, runs: 0, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'I. Kishan', nonStriker: 'R. Sharma', bowler: 'M. Siraj', ts: base + 4000),
      StoredBallEvent(innings: 1, seq: 4, runs: 2, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'I. Kishan', nonStriker: 'R. Sharma', bowler: 'M. Siraj', ts: base + 5000),
      StoredBallEvent(innings: 1, seq: 5, runs: 4, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'I. Kishan', nonStriker: 'R. Sharma', bowler: 'M. Siraj', ts: base + 6000),
      StoredBallEvent(innings: 1, seq: 6, runs: 0, extra: ExtraType.wd, extraRuns: 1, isWicket: false, wicketType: WicketType.none, batter: 'R. Sharma', nonStriker: 'I. Kishan', bowler: 'Y. Dayal', ts: base + 7000),
      StoredBallEvent(innings: 1, seq: 7, runs: 0, extra: ExtraType.none, extraRuns: 0, isWicket: true, wicketType: WicketType.caught, outPlayer: 'R. Sharma', fielder: 'V. Kohli', batter: 'R. Sharma', nonStriker: 'I. Kishan', bowler: 'Y. Dayal', ts: base + 8000),
      StoredBallEvent(innings: 1, seq: 8, runs: 6, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'S. Yadav', nonStriker: 'I. Kishan', bowler: 'Y. Dayal', ts: base + 9000),
      StoredBallEvent(innings: 1, seq: 9, runs: 4, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'S. Yadav', nonStriker: 'I. Kishan', bowler: 'Y. Dayal', ts: base + 10000),
      StoredBallEvent(innings: 1, seq: 10, runs: 1, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'S. Yadav', nonStriker: 'I. Kishan', bowler: 'Y. Dayal', ts: base + 11000),
      StoredBallEvent(innings: 1, seq: 11, runs: 4, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'I. Kishan', nonStriker: 'S. Yadav', bowler: 'Y. Dayal', ts: base + 12000),
      StoredBallEvent(innings: 1, seq: 12, runs: 6, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'I. Kishan', nonStriker: 'S. Yadav', bowler: 'Y. Dayal', ts: base + 13000),
      StoredBallEvent(innings: 1, seq: 13, runs: 1, extra: ExtraType.nb, extraRuns: 1, isWicket: false, wicketType: WicketType.none, batter: 'S. Yadav', nonStriker: 'I. Kishan', bowler: 'W. Hasaranga', ts: base + 14000),
      StoredBallEvent(innings: 1, seq: 14, runs: 6, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'I. Kishan', nonStriker: 'S. Yadav', bowler: 'W. Hasaranga', ts: base + 15000),
      StoredBallEvent(innings: 1, seq: 15, runs: 2, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'I. Kishan', nonStriker: 'S. Yadav', bowler: 'W. Hasaranga', ts: base + 16000),
      StoredBallEvent(innings: 1, seq: 16, runs: 4, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'I. Kishan', nonStriker: 'S. Yadav', bowler: 'W. Hasaranga', ts: base + 17000),
      StoredBallEvent(innings: 1, seq: 17, runs: 0, extra: ExtraType.none, extraRuns: 0, isWicket: true, wicketType: WicketType.bowled, outPlayer: 'I. Kishan', batter: 'I. Kishan', nonStriker: 'S. Yadav', bowler: 'W. Hasaranga', ts: base + 18000),
      StoredBallEvent(innings: 1, seq: 18, runs: 4, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'H. Pandya', nonStriker: 'S. Yadav', bowler: 'W. Hasaranga', ts: base + 19000),
      StoredBallEvent(innings: 1, seq: 19, runs: 6, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'H. Pandya', nonStriker: 'S. Yadav', bowler: 'W. Hasaranga', ts: base + 20000),
    ];

    final inn2 = <StoredBallEvent>[
      StoredBallEvent(innings: 2, seq: 0, runs: 4, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'V. Kohli', nonStriker: 'F. du Plessis', bowler: 'J. Bumrah', ts: base + 25000),
      StoredBallEvent(innings: 2, seq: 1, runs: 1, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'V. Kohli', nonStriker: 'F. du Plessis', bowler: 'J. Bumrah', ts: base + 26000),
      StoredBallEvent(innings: 2, seq: 2, runs: 6, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'F. du Plessis', nonStriker: 'V. Kohli', bowler: 'J. Bumrah', ts: base + 27000),
      StoredBallEvent(innings: 2, seq: 3, runs: 0, extra: ExtraType.none, extraRuns: 0, isWicket: true, wicketType: WicketType.lbw, outPlayer: 'F. du Plessis', batter: 'F. du Plessis', nonStriker: 'V. Kohli', bowler: 'J. Bumrah', ts: base + 28000),
      StoredBallEvent(innings: 2, seq: 4, runs: 2, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'R. Patidar', nonStriker: 'V. Kohli', bowler: 'J. Bumrah', ts: base + 29000),
      StoredBallEvent(innings: 2, seq: 5, runs: 4, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'R. Patidar', nonStriker: 'V. Kohli', bowler: 'J. Bumrah', ts: base + 30000),
      StoredBallEvent(innings: 2, seq: 6, runs: 6, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'V. Kohli', nonStriker: 'R. Patidar', bowler: 'P. Chawla', ts: base + 31000),
      StoredBallEvent(innings: 2, seq: 7, runs: 1, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'V. Kohli', nonStriker: 'R. Patidar', bowler: 'P. Chawla', ts: base + 32000),
      StoredBallEvent(innings: 2, seq: 8, runs: 0, extra: ExtraType.wd, extraRuns: 1, isWicket: false, wicketType: WicketType.none, batter: 'R. Patidar', nonStriker: 'V. Kohli', bowler: 'P. Chawla', ts: base + 33000),
      StoredBallEvent(innings: 2, seq: 9, runs: 4, extra: ExtraType.none, extraRuns: 0, isWicket: false, wicketType: WicketType.none, batter: 'R. Patidar', nonStriker: 'V. Kohli', bowler: 'P. Chawla', ts: base + 34000),
    ];

    final i1Base = emptyInnings(TeamKey.a, TeamKey.b,
        striker: 'H. Pandya', nonStriker: 'S. Yadav', bowler: 'W. Hasaranga');
    final i1Stats = computeInnings(i1Base, inn1, 5);
    final i1Final = i1Base.copyWith(
      runs: i1Stats.totalRuns,
      wickets: i1Stats.totalWickets,
      legalBalls: i1Stats.legalBalls,
    );

    final i2Base = emptyInnings(TeamKey.b, TeamKey.a,
        striker: 'R. Patidar', nonStriker: 'V. Kohli', bowler: 'P. Chawla');
    final i2Stats = computeInnings(i2Base, inn2, 5);
    final i2Final = i2Base.copyWith(
      runs: i2Stats.totalRuns,
      wickets: i2Stats.totalWickets,
      legalBalls: i2Stats.legalBalls,
    );

    var draft = MatchDoc(
      id: '',
      ownerId: ownerId,
      ownerName: _sanitizeOwnerName(ownerName),
      isPublic: true,
      title: '${teamA.name} vs ${teamB.name}',
      tournament: 'Premier Night Cup • Final',
      venue: 'Wankhede Floodlight Ground',
      format: MatchFormat.custom,
      oversPerInnings: 5,
      wicketsPerInnings: 10,
      status: MatchStatus.live,
      tossWinner: TeamKey.a,
      tossDecision: TossDecision.bat,
      currentInnings: 2,
      target: i1Stats.totalRuns + 1,
      resultText: '',
      teamA: teamA,
      teamB: teamB,
      innings1: i1Final,
      innings2: i2Final,
      createdAt: base,
      updatedAt: now,
    );
    draft = draft.copyWith(resultText: liveStatusText(draft, i1Stats, i2Stats));
    return (match: draft, balls: [...inn1, ...inn2]);
  }

  static MatchDoc buildNewMatch({
    required String ownerId,
    required String ownerName,
    required String tournament,
    required String venue,
    required MatchFormat format,
    required int oversPerInnings,
    required int wicketsPerInnings,
    required TeamKey tossWinner,
    required TossDecision tossDecision,
    required bool isPublic,
    required TeamInfo teamA,
    required TeamInfo teamB,
    required String striker,
    required String nonStriker,
    required String bowler,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final bat1 = getBattingTeamKey(tossWinner, tossDecision, 1);
    final bowl1 = bat1 == TeamKey.a ? TeamKey.b : TeamKey.a;
    final batTeam = bat1 == TeamKey.a ? teamA : teamB;
    final bowlTeam = bowl1 == TeamKey.a ? teamA : teamB;

    final s = striker.trim().isNotEmpty
        ? striker.trim()
        : (batTeam.players.isNotEmpty ? batTeam.players.first : 'Batter 1');
    final ns = nonStriker.trim().isNotEmpty
        ? nonStriker.trim()
        : (batTeam.players.length > 1 ? batTeam.players[1] : 'Batter 2');
    final bw = bowler.trim().isNotEmpty
        ? bowler.trim()
        : (bowlTeam.players.isNotEmpty ? bowlTeam.players.first : 'Bowler 1');

    final tossTeam = tossWinner == TeamKey.a ? teamA : teamB;
    return MatchDoc(
      id: '',
      ownerId: ownerId,
      ownerName: _sanitizeOwnerName(ownerName),
      isPublic: isPublic,
      title: '${teamA.name} vs ${teamB.name}',
      tournament: tournament.trim().isEmpty ? 'Live Cricket Match' : tournament.trim(),
      venue: venue.trim().isEmpty ? 'Local Stadium' : venue.trim(),
      format: format,
      oversPerInnings: oversPerInnings.clamp(1, 50),
      wicketsPerInnings: wicketsPerInnings.clamp(1, 10),
      status: MatchStatus.live,
      tossWinner: tossWinner,
      tossDecision: tossDecision,
      currentInnings: 1,
      target: 0,
      resultText:
          '${tossTeam.shortName} won toss & chose to ${EnumCodec.tossToWire(tossDecision).toLowerCase()}',
      teamA: teamA,
      teamB: teamB,
      innings1: emptyInnings(bat1, bowl1, striker: s, nonStriker: ns, bowler: bw),
      innings2: emptyInnings(bowl1, bat1),
      createdAt: now,
      updatedAt: now,
    );
  }
}
