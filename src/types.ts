export type MatchFormat = 'T20' | 'ODI' | 'T10' | 'CUSTOM';
export type MatchStatus = 'UPCOMING' | 'LIVE' | 'INNINGS_BREAK' | 'COMPLETED';
export type TeamKey = 'A' | 'B';
export type TossDecision = 'BAT' | 'BOWL';
export type ExtraType = 'NONE' | 'WD' | 'NB' | 'B' | 'LB';
export type WicketType =
  | 'NONE'
  | 'BOWLED'
  | 'CAUGHT'
  | 'LBW'
  | 'RUN_OUT'
  | 'STUMPED'
  | 'HIT_WICKET'
  | 'RETIRED';

export interface TeamInfo {
  name: string;
  shortName: string;
  color: string;
  players: string[];
}

export interface SavedTeam {
  id: string;
  ownerId: string;
  name: string;
  shortName: string;
  color: string;
  homeGround?: string;
  players: string[];
  createdAt: number;
  updatedAt: number;
}

export interface BallEvent {
  /** Runs off the bat (or extra runs for bye/leg-bye/wide additional runs) */
  runs: number;
  /** Extra type */
  extra: ExtraType;
  /** Total extra penalty runs added (e.g. 1 for WD/NB, or runs for B/LB) */
  extraRuns: number;
  /** True if wicket fell on this delivery */
  isWicket: boolean;
  wicketType: WicketType;
  outPlayer?: string;
  fielder?: string;
  /** Batter on strike */
  batter: string;
  /** Non-striker */
  nonStriker: string;
  /** Current bowler */
  bowler: string;
  /** Epoch ms timestamp */
  ts: number;
  /** Optional short commentary note */
  note?: string;
}

export interface StoredBallEvent extends BallEvent {
  id?: string;
  innings: 1 | 2;
  seq: number;
}

export interface InningsData {
  battingTeam: TeamKey;
  bowlingTeam: TeamKey;
  /** Denormalized summary totals kept in sync for fast scoreboard cards */
  runs: number;
  wickets: number;
  legalBalls: number;
  /** Manual adjustment offset if user edits score directly */
  manualRuns: number;
  manualWickets: number;
  manualLegalBalls: number;
  /** Current active players */
  striker: string;
  nonStriker: string;
  bowler: string;
}

export interface MatchDoc {
  id: string;
  ownerId: string;
  ownerName: string;
  isPublic: boolean;
  title: string;
  tournament: string;
  venue: string;
  format: MatchFormat;
  oversPerInnings: number;
  wicketsPerInnings: number;
  status: MatchStatus;
  tossWinner: TeamKey;
  tossDecision: TossDecision;
  currentInnings: 1 | 2;
  target: number;
  resultText: string;
  teamA: TeamInfo;
  teamB: TeamInfo;
  innings1: InningsData;
  innings2: InningsData;
  createdAt: number;
  updatedAt: number;
}

export interface BatterStat {
  name: string;
  runs: number;
  balls: number;
  fours: number;
  sixes: number;
  strikeRate: number;
  out: boolean;
  dismissalText: string;
  order: number;
  isOnStrike: boolean;
  isAtCrease: boolean;
}

export interface BowlerStat {
  name: string;
  legalBalls: number;
  overs: string;
  maidens: number;
  runs: number;
  wickets: number;
  wides: number;
  noBalls: number;
  economy: number;
  isCurrent: boolean;
}

export interface FallOfWicket {
  wicketNumber: number;
  score: number;
  overText: string;
  batter: string;
  dismissalText: string;
}

export interface EnrichedBall {
  index: number;
  overNumber: number; // 0-indexed
  ballInOver: number; // 1..6 for display label
  overLabel: string; // e.g. "14.3"
  badge: string; // e.g. "4", "6", "W", "•", "WD", "NB"
  category: 'dot' | 'run' | 'four' | 'six' | 'wicket' | 'extra';
  totalBallRuns: number;
  isLegal: boolean;
  cumulativeRuns: number;
  cumulativeWickets: number;
  commentary: string;
  event: BallEvent;
}

export interface OverSummary {
  overNumber: number; // 1-indexed
  runs: number;
  wickets: number;
  cumulativeRuns: number;
  cumulativeWickets: number;
  bowler: string;
  balls: EnrichedBall[];
}

export interface ComputedInnings {
  totalRuns: number;
  totalWickets: number;
  legalBalls: number;
  oversText: string;
  crr: number;
  extras: {
    wides: number;
    noBalls: number;
    byes: number;
    legByes: number;
    total: number;
  };
  batters: BatterStat[];
  bowlers: BowlerStat[];
  fallOfWickets: FallOfWicket[];
  overs: OverSummary[];
  enrichedBalls: EnrichedBall[];
  currentOverBalls: EnrichedBall[];
  lastOverRuns: number;
  partnershipRuns: number;
  partnershipBalls: number;
  runRateProjection: number;
  strikerStat: BatterStat | null;
  nonStrikerStat: BatterStat | null;
  bowlerStat: BowlerStat | null;
}

export interface ToastMessage {
  id: string;
  title: string;
  detail?: string;
  tone: 'info' | 'success' | 'warning' | 'danger';
}
