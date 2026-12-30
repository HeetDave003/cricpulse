import type {
  BallEvent,
  BatterStat,
  BowlerStat,
  ComputedInnings,
  EnrichedBall,
  ExtraType,
  FallOfWicket,
  InningsData,
  MatchDoc,
  MatchFormat,
  OverSummary,
  StoredBallEvent,
  TeamInfo,
  TeamKey,
  TossDecision,
  WicketType
} from './types';

export const TEAM_COLOR_PRESETS = [
  { name: 'Royal Blue', hex: '#2563EB' },
  { name: 'Crimson Red', hex: '#DC2626' },
  { name: 'Solar Gold', hex: '#D97706' },
  { name: 'Emerald Green', hex: '#059669' },
  { name: 'Electric Violet', hex: '#7C3AED' },
  { name: 'Ocean Cyan', hex: '#0891B2' },
  { name: 'Neon Pink', hex: '#DB2777' },
  { name: 'Sunset Orange', hex: '#EA580C' },
  { name: 'Indigo Night', hex: '#4F46E5' },
  { name: 'Teal Pulse', hex: '#0D9488' }
];

function safeStr(val: unknown, fallback = ''): string {
  return typeof val === 'string' ? val.trim() : fallback;
}

function safeInt(val: unknown, fallback = 0): number {
  return typeof val === 'number' && Number.isFinite(val) ? Math.trunc(val) : fallback;
}

export function formatOvers(legalBalls: number): string {
  const safe = Math.max(0, Math.floor(safeInt(legalBalls, 0)));
  const completed = Math.floor(safe / 6);
  const balls = safe % 6;
  return `${completed}.${balls}`;
}

export function isLegalDelivery(extra: ExtraType): boolean {
  return extra !== 'WD' && extra !== 'NB';
}

export function ballTotalRuns(event: BallEvent): number {
  const r = Math.max(0, safeInt(event.runs, 0));
  const er = Math.max(0, safeInt(event.extraRuns, 0));
  if (event.extra === 'WD' || event.extra === 'NB') {
    return Math.max(1, er) + r;
  }
  if (event.extra === 'B' || event.extra === 'LB') {
    return Math.max(0, er || r);
  }
  return r;
}

export function ballBatterRuns(event: BallEvent): number {
  if (event.extra === 'NONE' || event.extra === 'NB') {
    return Math.max(0, safeInt(event.runs, 0));
  }
  return 0;
}

export function ballBowlerRuns(event: BallEvent): number {
  if (event.extra === 'B' || event.extra === 'LB') {
    return 0;
  }
  return ballTotalRuns(event);
}

export function isBowlerWicket(type: WicketType): boolean {
  return (
    type === 'BOWLED' ||
    type === 'CAUGHT' ||
    type === 'LBW' ||
    type === 'STUMPED' ||
    type === 'HIT_WICKET'
  );
}

export function buildDismissalText(event: BallEvent): string {
  const fielder = safeStr(event.fielder);
  const bowler = safeStr(event.bowler, 'bowler');
  switch (event.wicketType) {
    case 'BOWLED':
      return `b ${bowler}`;
    case 'CAUGHT':
      return fielder ? `c ${fielder} b ${bowler}` : `c & b ${bowler}`;
    case 'LBW':
      return `lbw b ${bowler}`;
    case 'RUN_OUT':
      return fielder ? `run out (${fielder})` : 'run out';
    case 'STUMPED':
      return fielder ? `st ${fielder} b ${bowler}` : `st b ${bowler}`;
    case 'HIT_WICKET':
      return `hit wicket b ${bowler}`;
    case 'RETIRED':
      return 'retired hurt';
    default:
      return 'out';
  }
}

function buildBallBadgeAndCategory(event: BallEvent): {
  badge: string;
  category: EnrichedBall['category'];
} {
  if (event.isWicket) {
    return {
      badge: event.extra === 'WD' ? 'WD+W' : event.extra === 'NB' ? 'NB+W' : 'W',
      category: 'wicket'
    };
  }
  if (event.extra === 'WD') {
    const extraR = ballTotalRuns(event);
    return { badge: extraR > 1 ? `WD+${extraR - 1}` : 'WD', category: 'extra' };
  }
  if (event.extra === 'NB') {
    const r = Math.max(0, safeInt(event.runs, 0));
    return { badge: r > 0 ? `NB+${r}` : 'NB', category: 'extra' };
  }
  if (event.extra === 'B') {
    return { badge: `B${Math.max(0, safeInt(event.extraRuns, 0) || safeInt(event.runs, 0))}`, category: 'extra' };
  }
  if (event.extra === 'LB') {
    return { badge: `LB${Math.max(0, safeInt(event.extraRuns, 0) || safeInt(event.runs, 0))}`, category: 'extra' };
  }
  const r = safeInt(event.runs, 0);
  if (r === 4) return { badge: '4', category: 'four' };
  if (r === 6) return { badge: '6', category: 'six' };
  if (r === 0) return { badge: '•', category: 'dot' };
  return { badge: String(r), category: 'run' };
}

function generateCommentary(event: BallEvent, overLabel: string): string {
  const customNote = safeStr(event.note);
  if (customNote) return customNote;
  const batter = safeStr(event.batter, 'Batter');
  const bowler = safeStr(event.bowler, 'Bowler');
  const r = Math.max(0, safeInt(event.runs, 0));
  if (event.isWicket) {
    const dismiss = buildDismissalText(event);
    return `OUT! ${bowler} to ${batter} — ${dismiss}. Big breakthrough on ${overLabel}!`;
  }
  if (event.extra === 'WD') {
    const t = ballTotalRuns(event);
    return `Wide ball! ${bowler} strays down the line. ${t > 1 ? `${t} runs added.` : '1 extra run.'}`;
  }
  if (event.extra === 'NB') {
    return `NO BALL! ${bowler} oversteps. ${r > 0 ? `${batter} takes ${r} off it — free hit coming up!` : 'Free hit coming up!'}`;
  }
  if (event.extra === 'B') {
    const br = Math.max(0, safeInt(event.extraRuns, 0) || r);
    return `${br} Bye${br === 1 ? '' : 's'} taken by ${batter} past the keeper.`;
  }
  if (event.extra === 'LB') {
    const lbr = Math.max(0, safeInt(event.extraRuns, 0) || r);
    return `${lbr} Leg Bye${lbr === 1 ? '' : 's'} deflected off the pads.`;
  }
  if (r === 6) return `SIX! ${batter} launches ${bowler} cleanly over the boundary rope!`;
  if (r === 4) return `FOUR! Crisp timing from ${batter} off ${bowler}, racing to the fence.`;
  if (r === 0) return `Dot ball. ${bowler} keeps it tight to ${batter}.`;
  return `${r} run${r === 1 ? '' : 's'} pushed by ${batter} off ${bowler}.`;
}

export function getBattingTeamKey(
  tossWinner: TeamKey,
  tossDecision: TossDecision,
  inningsNumber: 1 | 2
): TeamKey {
  const firstBatting: TeamKey =
    tossDecision === 'BAT' ? tossWinner : tossWinner === 'A' ? 'B' : 'A';
  if (inningsNumber === 1) return firstBatting;
  return firstBatting === 'A' ? 'B' : 'A';
}

export function createEmptyInnings(
  battingTeam: TeamKey,
  bowlingTeam: TeamKey,
  striker = '',
  nonStriker = '',
  bowler = ''
): InningsData {
  return {
    battingTeam,
    bowlingTeam,
    runs: 0,
    wickets: 0,
    legalBalls: 0,
    manualRuns: 0,
    manualWickets: 0,
    manualLegalBalls: 0,
    striker: safeStr(striker).slice(0, 45),
    nonStriker: safeStr(nonStriker).slice(0, 45),
    bowler: safeStr(bowler).slice(0, 45)
  };
}

export function sanitizeBallEvent(raw: unknown): BallEvent | null {
  if (!raw || typeof raw !== 'object') return null;
  const e = raw as Record<string, unknown>;
  const validExtras: ExtraType[] = ['NONE', 'WD', 'NB', 'B', 'LB'];
  const validWickets: WicketType[] = [
    'NONE',
    'BOWLED',
    'CAUGHT',
    'LBW',
    'RUN_OUT',
    'STUMPED',
    'HIT_WICKET',
    'RETIRED'
  ];
  const extra: ExtraType = validExtras.includes(e.extra as ExtraType)
    ? (e.extra as ExtraType)
    : 'NONE';
  const wicketType: WicketType = validWickets.includes(e.wicketType as WicketType)
    ? (e.wicketType as WicketType)
    : 'NONE';
  return {
    runs: Math.min(7, Math.max(0, safeInt(e.runs, 0))),
    extra,
    extraRuns: Math.min(7, Math.max(0, safeInt(e.extraRuns, 0))),
    isWicket: Boolean(e.isWicket),
    wicketType,
    batter: safeStr(e.batter, 'Batter').slice(0, 45),
    nonStriker: safeStr(e.nonStriker, 'Non-Striker').slice(0, 45),
    bowler: safeStr(e.bowler, 'Bowler').slice(0, 45),
    ts: Math.max(0, safeInt(e.ts, 0)),
    ...(safeStr(e.outPlayer) ? { outPlayer: safeStr(e.outPlayer).slice(0, 45) } : {}),
    ...(safeStr(e.fielder) ? { fielder: safeStr(e.fielder).slice(0, 45) } : {}),
    ...(safeStr(e.note) ? { note: safeStr(e.note).slice(0, 160) } : {})
  };
}

export function computeInnings(
  innings: InningsData,
  rawBallLog: BallEvent[],
  oversPerInnings: number
): ComputedInnings {
  const batterMap = new Map<string, BatterStat>();
  const bowlerMap = new Map<string, BowlerStat>();
  const fallOfWickets: FallOfWicket[] = [];
  const enrichedBalls: EnrichedBall[] = [];
  const overMap = new Map<number, OverSummary>();

  const ballLog = Array.isArray(rawBallLog)
    ? rawBallLog.map(sanitizeBallEvent).filter((b): b is BallEvent => b !== null)
    : [];

  let logRuns = 0;
  let logWickets = 0;
  let logLegalBalls = 0;
  let wides = 0;
  let noBalls = 0;
  let byes = 0;
  let legByes = 0;
  let batterOrder = 0;
  let partnershipRuns = 0;
  let partnershipBalls = 0;

  const ensureBatter = (name: string): BatterStat => {
    const clean = safeStr(name, 'Batter');
    const existing = batterMap.get(clean);
    if (existing) return existing;
    batterOrder += 1;
    const stat: BatterStat = {
      name: clean,
      runs: 0,
      balls: 0,
      fours: 0,
      sixes: 0,
      strikeRate: 0,
      out: false,
      dismissalText: 'not out',
      order: batterOrder,
      isOnStrike: false,
      isAtCrease: false
    };
    batterMap.set(clean, stat);
    return stat;
  };

  const ensureBowler = (name: string): BowlerStat => {
    const clean = safeStr(name, 'Bowler');
    const existing = bowlerMap.get(clean);
    if (existing) return existing;
    const stat: BowlerStat = {
      name: clean,
      legalBalls: 0,
      overs: '0.0',
      maidens: 0,
      runs: 0,
      wickets: 0,
      wides: 0,
      noBalls: 0,
      economy: 0,
      isCurrent: false
    };
    bowlerMap.set(clean, stat);
    return stat;
  };

  const overBowlerRuns = new Map<string, { over: number; bowler: string; runs: number; legal: number }>();
  const manualRuns = safeInt(innings.manualRuns, 0);
  const manualWickets = safeInt(innings.manualWickets, 0);
  const manualLegalBalls = safeInt(innings.manualLegalBalls, 0);

  ballLog.forEach((event, idx) => {
    const legal = isLegalDelivery(event.extra);
    const totalR = ballTotalRuns(event);
    const batR = ballBatterRuns(event);
    const bowlR = ballBowlerRuns(event);

    const overIndex = Math.floor(logLegalBalls / 6);
    const ballInOver = (logLegalBalls % 6) + (legal ? 1 : 0);
    const displayBall = legal ? (logLegalBalls % 6) + 1 : logLegalBalls % 6;
    const overLabel = `${overIndex}.${displayBall}`;

    logRuns += totalR;
    if (legal) {
      logLegalBalls += 1;
      partnershipBalls += 1;
    }
    partnershipRuns += totalR;

    if (event.extra === 'WD') wides += Math.max(1, event.extraRuns) + Math.max(0, event.runs);
    if (event.extra === 'NB') noBalls += Math.max(1, event.extraRuns);
    if (event.extra === 'B') byes += Math.max(0, event.extraRuns || event.runs);
    if (event.extra === 'LB') legByes += Math.max(0, event.extraRuns || event.runs);

    if (safeStr(event.batter)) {
      const bStat = ensureBatter(event.batter);
      bStat.runs += batR;
      if (event.extra !== 'WD') {
        bStat.balls += 1;
      }
      if (batR === 4) bStat.fours += 1;
      if (batR === 6) bStat.sixes += 1;
    }
    if (safeStr(event.nonStriker)) {
      ensureBatter(event.nonStriker);
    }

    if (safeStr(event.bowler)) {
      const bwStat = ensureBowler(event.bowler);
      bwStat.runs += bowlR;
      if (legal) bwStat.legalBalls += 1;
      if (event.extra === 'WD') bwStat.wides += 1;
      if (event.extra === 'NB') bwStat.noBalls += 1;
      if (event.isWicket && isBowlerWicket(event.wicketType)) {
        bwStat.wickets += 1;
      }

      const bKey = safeStr(event.bowler);
      const key = `${overIndex}::${bKey}`;
      const tracker = overBowlerRuns.get(key) || {
        over: overIndex,
        bowler: bKey,
        runs: 0,
        legal: 0
      };
      tracker.runs += bowlR;
      if (legal) tracker.legal += 1;
      overBowlerRuns.set(key, tracker);
    }

    if (event.isWicket) {
      logWickets += 1;
      const outName = safeStr(event.outPlayer) || safeStr(event.batter, 'Batter');
      const outStat = ensureBatter(outName);
      outStat.out = true;
      const dismissal = buildDismissalText(event);
      outStat.dismissalText = dismissal;
      fallOfWickets.push({
        wicketNumber: logWickets + manualWickets,
        score: logRuns + manualRuns,
        overText: formatOvers(logLegalBalls + manualLegalBalls),
        batter: outName,
        dismissalText: dismissal
      });
      partnershipRuns = 0;
      partnershipBalls = 0;
    }

    const { badge, category } = buildBallBadgeAndCategory(event);
    const enriched: EnrichedBall = {
      index: idx,
      overNumber: overIndex,
      ballInOver,
      overLabel,
      badge,
      category,
      totalBallRuns: totalR,
      isLegal: legal,
      cumulativeRuns: logRuns + manualRuns,
      cumulativeWickets: logWickets + manualWickets,
      commentary: generateCommentary(event, overLabel),
      event
    };
    enrichedBalls.push(enriched);

    const overNo1 = overIndex + 1;
    let overSum = overMap.get(overNo1);
    if (!overSum) {
      overSum = {
        overNumber: overNo1,
        runs: 0,
        wickets: 0,
        cumulativeRuns: enriched.cumulativeRuns,
        cumulativeWickets: enriched.cumulativeWickets,
        bowler: safeStr(event.bowler, 'Bowler'),
        balls: []
      };
      overMap.set(overNo1, overSum);
    }
    overSum.runs += totalR;
    if (event.isWicket) overSum.wickets += 1;
    overSum.cumulativeRuns = enriched.cumulativeRuns;
    overSum.cumulativeWickets = enriched.cumulativeWickets;
    if (safeStr(event.bowler)) overSum.bowler = safeStr(event.bowler);
    overSum.balls.push(enriched);
  });

  overBowlerRuns.forEach((tracker) => {
    if (tracker.legal === 6 && tracker.runs === 0) {
      const bw = bowlerMap.get(tracker.bowler);
      if (bw) bw.maidens += 1;
    }
  });

  const curStriker = safeStr(innings.striker);
  const curNonStriker = safeStr(innings.nonStriker);
  const curBowler = safeStr(innings.bowler);
  if (curStriker) ensureBatter(curStriker);
  if (curNonStriker) ensureBatter(curNonStriker);
  if (curBowler) ensureBowler(curBowler);

  const batters = Array.from(batterMap.values())
    .map((b) => {
      const isStrike = b.name === curStriker && !b.out;
      const isNonStrike = b.name === curNonStriker && !b.out;
      return {
        ...b,
        strikeRate: b.balls > 0 ? Number(((b.runs / b.balls) * 100).toFixed(1)) : 0,
        isOnStrike: isStrike,
        isAtCrease: isStrike || isNonStrike
      };
    })
    .sort((a, b) => a.order - b.order);

  const bowlers = Array.from(bowlerMap.values()).map((bw) => ({
    ...bw,
    overs: formatOvers(bw.legalBalls),
    economy: bw.legalBalls > 0 ? Number((bw.runs / (bw.legalBalls / 6)).toFixed(2)) : 0,
    isCurrent: bw.name === curBowler
  }));

  const totalRuns =
    ballLog.length > 0 || manualRuns !== 0
      ? Math.max(0, logRuns + manualRuns)
      : Math.max(0, safeInt(innings.runs, 0));
  const totalWickets =
    ballLog.length > 0 || manualWickets !== 0
      ? Math.max(0, Math.min(10, logWickets + manualWickets))
      : Math.max(0, Math.min(10, safeInt(innings.wickets, 0)));
  const legalBalls =
    ballLog.length > 0 || manualLegalBalls !== 0
      ? Math.max(0, logLegalBalls + manualLegalBalls)
      : Math.max(0, safeInt(innings.legalBalls, 0));
  const oversDecimal = legalBalls / 6;
  const crr = oversDecimal > 0 ? Number((totalRuns / oversDecimal).toFixed(2)) : 0;
  const runRateProjection =
    oversDecimal > 0 ? Math.round(crr * Math.max(1, oversPerInnings)) : 0;

  const overs = Array.from(overMap.values()).sort((a, b) => a.overNumber - b.overNumber);

  const currentOverIndex = Math.floor(logLegalBalls / 6);
  const activeOverBalls = enrichedBalls.filter((b) => b.overNumber === currentOverIndex);
  const currentOverBalls =
    activeOverBalls.length > 0
      ? activeOverBalls
      : overs.length > 0
        ? overs[overs.length - 1].balls
        : [];
  const lastOverRuns = overs.length > 0 ? overs[overs.length - 1].runs : 0;

  const strikerStat = batters.find((b) => b.isOnStrike) || null;
  const nonStrikerStat = batters.find((b) => b.isAtCrease && !b.isOnStrike) || null;
  const bowlerStat = bowlers.find((bw) => bw.isCurrent) || null;

  return {
    totalRuns,
    totalWickets,
    legalBalls,
    oversText: formatOvers(legalBalls),
    crr,
    extras: {
      wides,
      noBalls,
      byes,
      legByes,
      total: wides + noBalls + byes + legByes
    },
    batters,
    bowlers,
    fallOfWickets,
    overs,
    enrichedBalls,
    currentOverBalls,
    lastOverRuns,
    partnershipRuns,
    partnershipBalls,
    runRateProjection,
    strikerStat,
    nonStrikerStat,
    bowlerStat
  };
}

export function getTeamByKey(match: MatchDoc, key: TeamKey): TeamInfo {
  return key === 'A' ? match.teamA : match.teamB;
}

export function computeLiveStatusText(
  match: MatchDoc,
  inn1: ComputedInnings,
  inn2: ComputedInnings
): string {
  const team1 = getTeamByKey(match, match.innings1.battingTeam);
  const team2 = getTeamByKey(match, match.innings2.battingTeam);
  const maxBalls = match.oversPerInnings * 6;

  if (match.status === 'UPCOMING') {
    const tossTeam = getTeamByKey(match, match.tossWinner);
    return `${tossTeam.shortName} won the toss and opted to ${match.tossDecision.toLowerCase()}`;
  }

  if (match.status === 'INNINGS_BREAK') {
    const target = inn1.totalRuns + 1;
    return `Innings break • ${team2.name} need ${target} runs from ${match.oversPerInnings} overs`;
  }

  if (match.currentInnings === 1) {
    const tossTeam = getTeamByKey(match, match.tossWinner);
    if (match.status === 'COMPLETED') {
      return `${team1.name} finished on ${inn1.totalRuns}/${inn1.totalWickets} (${inn1.oversText} ov)`;
    }
    return `${tossTeam.shortName} opted to ${match.tossDecision.toLowerCase()} • Projected ${inn1.runRateProjection || '—'}`;
  }

  const target = inn1.totalRuns + 1;
  const runsNeeded = target - inn2.totalRuns;
  const ballsLeft = Math.max(0, maxBalls - inn2.legalBalls);
  const wicketsLeft = Math.max(0, match.wicketsPerInnings - inn2.totalWickets);

  if (runsNeeded <= 0) {
    return `${team2.name} won by ${wicketsLeft} wicket${wicketsLeft === 1 ? '' : 's'}`;
  }
  if (ballsLeft === 0 || inn2.totalWickets >= match.wicketsPerInnings) {
    if (inn2.totalRuns === inn1.totalRuns) {
      return 'Match tied!';
    }
    const margin = inn1.totalRuns - inn2.totalRuns;
    return `${team1.name} won by ${margin} run${margin === 1 ? '' : 's'}`;
  }
  return `${team2.shortName} need ${runsNeeded} run${runsNeeded === 1 ? '' : 's'} from ${ballsLeft} ball${ballsLeft === 1 ? '' : 's'}`;
}

export function computeRequiredRunRate(
  target: number,
  inn2: ComputedInnings,
  oversPerInnings: number
): number {
  const runsNeeded = target - inn2.totalRuns;
  const ballsLeft = oversPerInnings * 6 - inn2.legalBalls;
  if (runsNeeded <= 0) return 0;
  if (ballsLeft <= 0) return 99.99;
  return Number((runsNeeded / (ballsLeft / 6)).toFixed(2));
}

export function getWinProbability(
  match: MatchDoc,
  inn1: ComputedInnings,
  inn2: ComputedInnings
): { battingPct: number; bowlingPct: number } {
  if (match.currentInnings === 1 || match.target <= 0) {
    const oversDone = Math.max(0.5, inn1.legalBalls / 6);
    const rrRatio = inn1.crr / 8.5;
    const wicketPenalty = inn1.totalWickets * 4.5;
    const raw = Math.round(
      Math.min(88, Math.max(18, 48 + (rrRatio - 1) * 28 - wicketPenalty + (oversDone > 12 ? 3 : 0)))
    );
    return { battingPct: raw, bowlingPct: 100 - raw };
  }

  const runsNeeded = match.target - inn2.totalRuns;
  const ballsLeft = Math.max(0, match.oversPerInnings * 6 - inn2.legalBalls);
  const wicketsLeft = Math.max(0, match.wicketsPerInnings - inn2.totalWickets);

  if (runsNeeded <= 0) return { battingPct: 100, bowlingPct: 0 };
  if (ballsLeft === 0 || wicketsLeft === 0) return { battingPct: 0, bowlingPct: 100 };

  const rrr = runsNeeded / (ballsLeft / 6);
  const wicketFactor = wicketsLeft / Math.max(1, match.wicketsPerInnings);
  const diff = (8.8 - rrr) * 8.5 + (wicketFactor - 0.5) * 38;
  const battingPct = Math.round(Math.min(96, Math.max(4, 50 + diff)));
  return { battingPct, bowlingPct: 100 - battingPct };
}

/**
 * Computes the new match summary and StoredBallEvent when recording one ball.
 */
export function applyBallEvent(
  match: MatchDoc,
  inn1Balls: StoredBallEvent[],
  inn2Balls: StoredBallEvent[],
  event: Omit<BallEvent, 'ts'>
): { updatedMatch: MatchDoc; newBall: StoredBallEvent } {
  const innNum: 1 | 2 = match.currentInnings;
  const innKey: 'innings1' | 'innings2' = innNum === 1 ? 'innings1' : 'innings2';
  const current = match[innKey];
  const existingBalls = innNum === 1 ? inn1Balls : inn2Balls;

  const ball: StoredBallEvent = {
    innings: innNum,
    seq: existingBalls.length,
    runs: Math.min(7, Math.max(0, safeInt(event.runs, 0))),
    extra: event.extra,
    extraRuns: Math.min(7, Math.max(0, safeInt(event.extraRuns, 0))),
    isWicket: Boolean(event.isWicket),
    wicketType: event.wicketType || 'NONE',
    batter: safeStr(event.batter, 'Batter').slice(0, 45),
    nonStriker: safeStr(event.nonStriker, 'Non-Striker').slice(0, 45),
    bowler: safeStr(event.bowler, 'Bowler').slice(0, 45),
    ts: Date.now(),
    ...(safeStr(event.outPlayer) ? { outPlayer: safeStr(event.outPlayer).slice(0, 45) } : {}),
    ...(safeStr(event.fielder) ? { fielder: safeStr(event.fielder).slice(0, 45) } : {}),
    ...(safeStr(event.note) ? { note: safeStr(event.note).slice(0, 160) } : {})
  };

  const nextLog = [...existingBalls, ball];
  const tempStats = computeInnings(current, nextLog, match.oversPerInnings);

  let nextStriker = current.striker;
  let nextNonStriker = current.nonStriker;
  const legal = isLegalDelivery(ball.extra);

  const runningRuns =
    ball.extra === 'WD'
      ? Math.max(0, ball.extraRuns - 1) + Math.max(0, ball.runs)
      : ball.extra === 'NB'
        ? Math.max(0, ball.runs)
        : ballTotalRuns(ball);

  if (runningRuns % 2 === 1) {
    [nextStriker, nextNonStriker] = [nextNonStriker, nextStriker];
  }
  if (legal && tempStats.legalBalls > 0 && tempStats.legalBalls % 6 === 0) {
    [nextStriker, nextNonStriker] = [nextNonStriker, nextStriker];
  }

  const nextInn: InningsData = {
    ...current,
    runs: Math.min(999, tempStats.totalRuns),
    wickets: Math.min(10, tempStats.totalWickets),
    legalBalls: Math.min(350, tempStats.legalBalls),
    striker: nextStriker.slice(0, 45),
    nonStriker: nextNonStriker.slice(0, 45)
  };

  const updatedMatch: MatchDoc = {
    ...match,
    [innKey]: nextInn,
    status: match.status === 'UPCOMING' ? 'LIVE' : match.status,
    updatedAt: Date.now()
  };

  const maxBalls = match.oversPerInnings * 6;
  const inn1Comp = computeInnings(
    updatedMatch.innings1,
    innNum === 1 ? nextLog : inn1Balls,
    match.oversPerInnings
  );
  const inn2Comp = computeInnings(
    updatedMatch.innings2,
    innNum === 2 ? nextLog : inn2Balls,
    match.oversPerInnings
  );

  if (innNum === 1) {
    if (inn1Comp.legalBalls >= maxBalls || inn1Comp.totalWickets >= match.wicketsPerInnings) {
      updatedMatch.status = 'INNINGS_BREAK';
      updatedMatch.target = Math.min(1000, inn1Comp.totalRuns + 1);
    }
  } else {
    const target = Math.min(1000, inn1Comp.totalRuns + 1);
    updatedMatch.target = target;
    if (
      inn2Comp.totalRuns >= target ||
      inn2Comp.legalBalls >= maxBalls ||
      inn2Comp.totalWickets >= match.wicketsPerInnings
    ) {
      updatedMatch.status = 'COMPLETED';
    }
  }

  updatedMatch.resultText = computeLiveStatusText(updatedMatch, inn1Comp, inn2Comp).slice(0, 180);
  return { updatedMatch, newBall: ball };
}

export function undoLastBall(
  match: MatchDoc,
  inn1Balls: StoredBallEvent[],
  inn2Balls: StoredBallEvent[]
): { updatedMatch: MatchDoc; removedBall: StoredBallEvent | null } {
  const innNum: 1 | 2 = match.currentInnings;
  const innKey: 'innings1' | 'innings2' = innNum === 1 ? 'innings1' : 'innings2';
  const current = match[innKey];
  const existing = innNum === 1 ? inn1Balls : inn2Balls;
  if (existing.length === 0) {
    return { updatedMatch: match, removedBall: null };
  }

  const last = existing[existing.length - 1];
  const nextLog = existing.slice(0, -1);
  const tempInn: InningsData = {
    ...current,
    striker: (last.batter || current.striker).slice(0, 45),
    nonStriker: (last.nonStriker || current.nonStriker).slice(0, 45),
    bowler: (last.bowler || current.bowler).slice(0, 45)
  };
  const stats = computeInnings(tempInn, nextLog, match.oversPerInnings);

  const updatedMatch: MatchDoc = {
    ...match,
    [innKey]: {
      ...tempInn,
      runs: Math.min(999, stats.totalRuns),
      wickets: Math.min(10, stats.totalWickets),
      legalBalls: Math.min(350, stats.legalBalls)
    },
    status: 'LIVE',
    updatedAt: Date.now()
  };

  const inn1Comp = computeInnings(
    updatedMatch.innings1,
    innNum === 1 ? nextLog : inn1Balls,
    match.oversPerInnings
  );
  const inn2Comp = computeInnings(
    updatedMatch.innings2,
    innNum === 2 ? nextLog : inn2Balls,
    match.oversPerInnings
  );
  updatedMatch.resultText = computeLiveStatusText(updatedMatch, inn1Comp, inn2Comp).slice(0, 180);
  return { updatedMatch, removedBall: last };
}

export function startSecondInnings(
  match: MatchDoc,
  inn1Balls: StoredBallEvent[],
  striker: string,
  nonStriker: string,
  bowler: string
): MatchDoc {
  const inn1Comp = computeInnings(match.innings1, inn1Balls, match.oversPerInnings);
  const batting2 = match.innings1.bowlingTeam;
  const bowling2 = match.innings1.battingTeam;
  const nextInn2 = createEmptyInnings(
    batting2,
    bowling2,
    striker || 'Opener 1',
    nonStriker || 'Opener 2',
    bowler || 'Bowler 1'
  );
  const nextMatch: MatchDoc = {
    ...match,
    currentInnings: 2,
    target: Math.min(1000, inn1Comp.totalRuns + 1),
    status: 'LIVE',
    innings2: nextInn2,
    updatedAt: Date.now()
  };
  const inn2Comp = computeInnings(nextInn2, [], match.oversPerInnings);
  nextMatch.resultText = computeLiveStatusText(nextMatch, inn1Comp, inn2Comp).slice(0, 180);
  return nextMatch;
}

export function buildSampleMatch(
  ownerId: string,
  ownerName: string
): { match: Omit<MatchDoc, 'id'>; balls: StoredBallEvent[] } {
  const now = Date.now();
  const teamA: TeamInfo = {
    name: 'Mumbai Mavericks',
    shortName: 'MUM',
    color: '#2563EB',
    players: ['R. Sharma', 'I. Kishan', 'S. Yadav', 'T. Varma', 'H. Pandya', 'T. David', 'J. Bumrah', 'A. Madhwal', 'P. Chawla']
  };
  const teamB: TeamInfo = {
    name: 'Bengaluru Titans',
    shortName: 'BLR',
    color: '#DC2626',
    players: ['V. Kohli', 'F. du Plessis', 'R. Patidar', 'G. Maxwell', 'D. Karthik', 'M. Siraj', 'Y. Dayal', 'W. Hasaranga', 'A. Deep']
  };

  const inn1Raw: Omit<BallEvent, 'ts'>[] = [
    { runs: 4, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Sharma', nonStriker: 'I. Kishan', bowler: 'M. Siraj' },
    { runs: 1, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Sharma', nonStriker: 'I. Kishan', bowler: 'M. Siraj' },
    { runs: 0, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'I. Kishan', nonStriker: 'R. Sharma', bowler: 'M. Siraj' },
    { runs: 6, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'I. Kishan', nonStriker: 'R. Sharma', bowler: 'M. Siraj' },
    { runs: 1, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'I. Kishan', nonStriker: 'R. Sharma', bowler: 'M. Siraj' },
    { runs: 2, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Sharma', nonStriker: 'I. Kishan', bowler: 'M. Siraj' },
    { runs: 0, extra: 'WD', extraRuns: 1, isWicket: false, wicketType: 'NONE', batter: 'I. Kishan', nonStriker: 'R. Sharma', bowler: 'Y. Dayal' },
    { runs: 4, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'I. Kishan', nonStriker: 'R. Sharma', bowler: 'Y. Dayal' },
    { runs: 0, extra: 'NONE', extraRuns: 0, isWicket: true, wicketType: 'CAUGHT', outPlayer: 'I. Kishan', fielder: 'F. du Plessis', batter: 'I. Kishan', nonStriker: 'R. Sharma', bowler: 'Y. Dayal' },
    { runs: 1, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'S. Yadav', nonStriker: 'R. Sharma', bowler: 'Y. Dayal' },
    { runs: 4, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Sharma', nonStriker: 'S. Yadav', bowler: 'Y. Dayal' },
    { runs: 1, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Sharma', nonStriker: 'S. Yadav', bowler: 'Y. Dayal' },
    { runs: 6, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'S. Yadav', nonStriker: 'R. Sharma', bowler: 'Y. Dayal' },
    { runs: 1, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Sharma', nonStriker: 'S. Yadav', bowler: 'W. Hasaranga' },
    { runs: 4, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'S. Yadav', nonStriker: 'R. Sharma', bowler: 'W. Hasaranga' },
    { runs: 6, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'S. Yadav', nonStriker: 'R. Sharma', bowler: 'W. Hasaranga' },
    { runs: 0, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'S. Yadav', nonStriker: 'R. Sharma', bowler: 'W. Hasaranga' },
    { runs: 2, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'S. Yadav', nonStriker: 'R. Sharma', bowler: 'W. Hasaranga' },
    { runs: 0, extra: 'NONE', extraRuns: 0, isWicket: true, wicketType: 'BOWLED', outPlayer: 'S. Yadav', batter: 'S. Yadav', nonStriker: 'R. Sharma', bowler: 'W. Hasaranga' },
    { runs: 1, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Sharma', nonStriker: 'H. Pandya', bowler: 'M. Siraj' },
    { runs: 6, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'H. Pandya', nonStriker: 'R. Sharma', bowler: 'M. Siraj' },
    { runs: 4, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'H. Pandya', nonStriker: 'R. Sharma', bowler: 'M. Siraj' },
    { runs: 1, extra: 'NB', extraRuns: 1, isWicket: false, wicketType: 'NONE', batter: 'H. Pandya', nonStriker: 'R. Sharma', bowler: 'M. Siraj' },
    { runs: 2, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Sharma', nonStriker: 'H. Pandya', bowler: 'M. Siraj' },
    { runs: 0, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Sharma', nonStriker: 'H. Pandya', bowler: 'M. Siraj' },
    { runs: 4, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Sharma', nonStriker: 'H. Pandya', bowler: 'M. Siraj' }
  ];

  const inn2Raw: Omit<BallEvent, 'ts'>[] = [
    { runs: 4, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'V. Kohli', nonStriker: 'F. du Plessis', bowler: 'J. Bumrah' },
    { runs: 1, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'V. Kohli', nonStriker: 'F. du Plessis', bowler: 'J. Bumrah' },
    { runs: 0, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'F. du Plessis', nonStriker: 'V. Kohli', bowler: 'J. Bumrah' },
    { runs: 6, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'F. du Plessis', nonStriker: 'V. Kohli', bowler: 'J. Bumrah' },
    { runs: 0, extra: 'NONE', extraRuns: 0, isWicket: true, wicketType: 'LBW', outPlayer: 'F. du Plessis', batter: 'F. du Plessis', nonStriker: 'V. Kohli', bowler: 'J. Bumrah' },
    { runs: 2, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Patidar', nonStriker: 'V. Kohli', bowler: 'J. Bumrah' },
    { runs: 1, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'V. Kohli', nonStriker: 'R. Patidar', bowler: 'P. Chawla' },
    { runs: 4, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Patidar', nonStriker: 'V. Kohli', bowler: 'P. Chawla' },
    { runs: 1, extra: 'WD', extraRuns: 1, isWicket: false, wicketType: 'NONE', batter: 'R. Patidar', nonStriker: 'V. Kohli', bowler: 'P. Chawla' },
    { runs: 0, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Patidar', nonStriker: 'V. Kohli', bowler: 'P. Chawla' },
    { runs: 6, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Patidar', nonStriker: 'V. Kohli', bowler: 'P. Chawla' },
    { runs: 1, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Patidar', nonStriker: 'V. Kohli', bowler: 'P. Chawla' },
    { runs: 2, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'V. Kohli', nonStriker: 'R. Patidar', bowler: 'P. Chawla' },
    { runs: 4, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Patidar', nonStriker: 'V. Kohli', bowler: 'A. Madhwal' },
    { runs: 1, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'R. Patidar', nonStriker: 'V. Kohli', bowler: 'A. Madhwal' },
    { runs: 6, extra: 'NONE', extraRuns: 0, isWicket: false, wicketType: 'NONE', batter: 'V. Kohli', nonStriker: 'R. Patidar', bowler: 'A. Madhwal' }
  ];

  const baseTime = now - 25 * 60 * 1000;
  const inn1Balls: StoredBallEvent[] = inn1Raw.map((b, i) => ({
    ...b,
    innings: 1,
    seq: i,
    ts: baseTime + i * 25000
  }));
  const inn2Balls: StoredBallEvent[] = inn2Raw.map((b, i) => ({
    ...b,
    innings: 2,
    seq: i,
    ts: baseTime + (inn1Raw.length + i + 2) * 25000
  }));

  const inn1 = createEmptyInnings('A', 'B', 'R. Sharma', 'H. Pandya', 'M. Siraj');
  const inn1Stats = computeInnings(inn1, inn1Balls, 5);
  inn1.runs = inn1Stats.totalRuns;
  inn1.wickets = inn1Stats.totalWickets;
  inn1.legalBalls = inn1Stats.legalBalls;

  const inn2 = createEmptyInnings('B', 'A', 'V. Kohli', 'R. Patidar', 'A. Madhwal');
  const inn2Stats = computeInnings(inn2, inn2Balls, 5);
  inn2.runs = inn2Stats.totalRuns;
  inn2.wickets = inn2Stats.totalWickets;
  inn2.legalBalls = inn2Stats.legalBalls;

  const cleanOwnerName = safeStr(ownerName, 'Match Scorer').includes('@')
    ? 'Match Scorer'
    : safeStr(ownerName, 'Match Scorer').slice(0, 80);

  const match: Omit<MatchDoc, 'id'> = {
    ownerId,
    ownerName: cleanOwnerName,
    isPublic: true,
    title: `${teamA.name} vs ${teamB.name}`,
    tournament: 'Premier Night Cup • Final',
    venue: 'Wankhede Floodlight Ground',
    format: 'CUSTOM',
    oversPerInnings: 5,
    wicketsPerInnings: 10,
    status: 'LIVE',
    tossWinner: 'A',
    tossDecision: 'BAT',
    currentInnings: 2,
    target: inn1Stats.totalRuns + 1,
    resultText: '',
    teamA,
    teamB,
    innings1: inn1,
    innings2: inn2,
    createdAt: baseTime,
    updatedAt: now
  };

  match.resultText = computeLiveStatusText(
    { ...match, id: 'sample' },
    inn1Stats,
    inn2Stats
  );
  return { match, balls: [...inn1Balls, ...inn2Balls] };
}

export function buildNewMatch(params: {
  ownerId: string;
  ownerName: string;
  tournament: string;
  venue: string;
  format: MatchFormat;
  oversPerInnings: number;
  wicketsPerInnings: number;
  tossWinner: TeamKey;
  tossDecision: TossDecision;
  isPublic: boolean;
  teamA: TeamInfo;
  teamB: TeamInfo;
  striker: string;
  nonStriker: string;
  bowler: string;
}): Omit<MatchDoc, 'id'> {
  const now = Date.now();
  const bat1 = getBattingTeamKey(params.tossWinner, params.tossDecision, 1);
  const bowl1: TeamKey = bat1 === 'A' ? 'B' : 'A';
  const bat1Team = bat1 === 'A' ? params.teamA : params.teamB;
  const bowl1Team = bowl1 === 'A' ? params.teamA : params.teamB;

  const striker = params.striker.trim() || bat1Team.players[0] || 'Batter 1';
  const nonStriker = params.nonStriker.trim() || bat1Team.players[1] || 'Batter 2';
  const bowler = params.bowler.trim() || bowl1Team.players[0] || 'Bowler 1';

  const inn1 = createEmptyInnings(bat1, bowl1, striker, nonStriker, bowler);
  const inn2 = createEmptyInnings(bowl1, bat1, '', '', '');

  const rawOwner = safeStr(params.ownerName, 'Match Scorer');
  const cleanOwnerName = rawOwner.includes('@') ? 'Match Scorer' : rawOwner.slice(0, 80);

  return {
    ownerId: params.ownerId,
    ownerName: cleanOwnerName,
    isPublic: params.isPublic,
    title: `${params.teamA.name} vs ${params.teamB.name}`.slice(0, 130),
    tournament: (params.tournament.trim() || 'Live Cricket Match').slice(0, 80),
    venue: (params.venue.trim() || 'Local Stadium').slice(0, 100),
    format: params.format,
    oversPerInnings: Math.min(50, Math.max(1, Math.round(params.oversPerInnings))),
    wicketsPerInnings: Math.min(10, Math.max(1, Math.round(params.wicketsPerInnings))),
    status: 'LIVE',
    tossWinner: params.tossWinner,
    tossDecision: params.tossDecision,
    currentInnings: 1,
    target: 0,
    resultText: `${(params.tossWinner === 'A' ? params.teamA : params.teamB).shortName} won the toss and opted to ${params.tossDecision.toLowerCase()}`,
    teamA: {
      name: params.teamA.name.trim().slice(0, 60),
      shortName: params.teamA.shortName.trim().toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 5) || 'TMA',
      color: /^#[0-9a-fA-F]{6}$/.test(params.teamA.color) ? params.teamA.color : '#2563EB',
      players: params.teamA.players.map((p) => p.trim().slice(0, 45)).filter(Boolean).slice(0, 15)
    },
    teamB: {
      name: params.teamB.name.trim().slice(0, 60),
      shortName: params.teamB.shortName.trim().toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 5) || 'TMB',
      color: /^#[0-9a-fA-F]{6}$/.test(params.teamB.color) ? params.teamB.color : '#DC2626',
      players: params.teamB.players.map((p) => p.trim().slice(0, 45)).filter(Boolean).slice(0, 15)
    },
    innings1: inn1,
    innings2: inn2,
    createdAt: now,
    updatedAt: now
  };
}
