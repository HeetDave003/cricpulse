import React from 'react';
import { MapPin, Share2, Pencil, Users, Trophy, Eye } from 'lucide-react';
import {
  computeRequiredRunRate,
  getTeamByKey,
  getWinProbability
} from '../cricketEngine';
import type { ComputedInnings, MatchDoc } from '../types';

interface HeroScoreboardProps {
  match: MatchDoc;
  inn1: ComputedInnings;
  inn2: ComputedInnings;
  isOwner: boolean;
  flashEvent: { id: number; type: 'four' | 'six' | 'wicket'; label: string } | null;
  onShare: () => void;
  onEditMatch: () => void;
  onEditPlayers: () => void;
}

export const HeroScoreboard: React.FC<HeroScoreboardProps> = ({
  match,
  inn1,
  inn2,
  isOwner,
  flashEvent,
  onShare,
  onEditMatch,
  onEditPlayers
}) => {
  const firstTeam = getTeamByKey(match, match.innings1.battingTeam);
  const secondTeam = getTeamByKey(match, match.innings2.battingTeam);

  const activeInn = match.currentInnings === 1 ? inn1 : inn2;
  const activeBattingTeam = match.currentInnings === 1 ? firstTeam : secondTeam;
  const target = inn1.totalRuns + 1;
  const rrr =
    match.currentInnings === 2
      ? computeRequiredRunRate(target, inn2, match.oversPerInnings)
      : 0;
  const prob = getWinProbability(match, inn1, inn2);

  const team1Prob = match.currentInnings === 1 ? prob.battingPct : prob.bowlingPct;
  const team2Prob = 100 - team1Prob;

  return (
    <section className="hero-board" aria-label="Live Match Scoreboard">
      <div className="hero-accent-bar" aria-hidden="true">
        <div style={{ background: firstTeam.color }} />
        <div style={{ background: secondTeam.color }} />
      </div>

      {flashEvent && (
        <div key={flashEvent.id} className={`hero-flash ${flashEvent.type}`} aria-hidden="true">
          <div className="hero-flash-label">{flashEvent.label}</div>
        </div>
      )}

      <div className="hero-inner">
        <div className="hero-meta-bar">
          <div className="hero-meta-left">
            {match.status === 'LIVE' && (
              <span className="live-pill">
                <span className="live-dot" aria-hidden="true" />
                Live
              </span>
            )}
            {match.status === 'INNINGS_BREAK' && (
              <span className="status-pill break">Innings Break</span>
            )}
            {match.status === 'COMPLETED' && (
              <span className="status-pill completed">
                <Trophy size={13} aria-hidden="true" />
                Final
              </span>
            )}
            {match.status === 'UPCOMING' && (
              <span className="status-pill">Upcoming</span>
            )}
            <span className="status-pill">{match.format === 'CUSTOM' ? `${match.oversPerInnings} OV` : match.format}</span>
            <span className="meta-text">
              <strong>{match.tournament}</strong>
            </span>
            <span className="meta-text">
              <MapPin size={14} aria-hidden="true" />
              {match.venue}
            </span>
            {!match.isPublic && (
              <span className="status-pill" title="Only visible to you">
                <Eye size={13} aria-hidden="true" />
                Private
              </span>
            )}
          </div>

          <div className="hero-meta-actions">
            {isOwner && (
              <>
                <button type="button" className="btn btn-sm" onClick={onEditPlayers}>
                  <Users size={14} aria-hidden="true" />
                  Players
                </button>
                <button type="button" className="btn btn-sm" onClick={onEditMatch}>
                  <Pencil size={14} aria-hidden="true" />
                  Edit Teams
                </button>
              </>
            )}
            <button type="button" className="btn btn-sm btn-accent" onClick={onShare}>
              <Share2 size={14} aria-hidden="true" />
              Share Live Link
            </button>
          </div>
        </div>

        {/* Main Score Duel */}
        <div className="hero-main-grid">
          <div className="team-score-block">
            <div
              className="team-crest"
              style={{ ['--badge-bg' as string]: firstTeam.color }}
              aria-hidden="true"
            >
              {firstTeam.shortName.slice(0, 3)}
            </div>
            <div className="team-info-col">
              <div className="team-name-line">
                <h1 className="team-full-name">{firstTeam.name}</h1>
                {match.currentInnings === 1 && match.status === 'LIVE' && (
                  <span className="batting-tag">Batting</span>
                )}
              </div>
              <div className="score-figure-line tabular">
                <span className="big-score">
                  {inn1.totalRuns}/{inn1.totalWickets}
                </span>
                <span className="overs-label">
                  ({inn1.oversText} / {match.oversPerInnings} ov)
                </span>
              </div>
            </div>
          </div>

          <div className="hero-center-metrics">
            <span className="vs-chip">
              {match.currentInnings === 2 ? `TARGET ${target}` : `VS`}
            </span>
            <div className="metric-pair tabular">
              <div className="metric-box">
                <span className="metric-lbl">CRR</span>
                <span className="metric-val">{activeInn.crr.toFixed(2)}</span>
              </div>
              {match.currentInnings === 2 ? (
                <div className="metric-box">
                  <span className="metric-lbl">RRR</span>
                  <span
                    className="metric-val"
                    style={{
                      color:
                        rrr > 12
                          ? 'var(--crimson)'
                          : rrr > 9
                            ? 'var(--gold)'
                            : 'var(--emerald)'
                    }}
                  >
                    {match.status === 'COMPLETED' ? '—' : rrr >= 99 ? '∞' : rrr.toFixed(2)}
                  </span>
                </div>
              ) : (
                <div className="metric-box">
                  <span className="metric-lbl">PROJ</span>
                  <span className="metric-val" style={{ color: 'var(--sky)' }}>
                    {inn1.runRateProjection || '—'}
                  </span>
                </div>
              )}
            </div>
          </div>

          <div className="team-score-block right">
            <div
              className="team-crest"
              style={{ ['--badge-bg' as string]: secondTeam.color }}
              aria-hidden="true"
            >
              {secondTeam.shortName.slice(0, 3)}
            </div>
            <div className="team-info-col">
              <div className="team-name-line">
                <span className="team-full-name">{secondTeam.name}</span>
                {match.currentInnings === 2 && match.status === 'LIVE' && (
                  <span className="batting-tag">Chasing</span>
                )}
              </div>
              <div className="score-figure-line tabular">
                {match.currentInnings === 1 ? (
                  <span className="overs-label">Yet to bat</span>
                ) : (
                  <>
                    <span className="big-score">
                      {inn2.totalRuns}/{inn2.totalWickets}
                    </span>
                    <span className="overs-label">
                      ({inn2.oversText} / {match.oversPerInnings} ov)
                    </span>
                  </>
                )}
              </div>
            </div>
          </div>
        </div>

        {/* Status / Chase Equation & Win Meter */}
        <div className="result-banner">
          <div className="result-text">{match.resultText}</div>
          <div className="meta-text tabular">
            Partnership:{' '}
            <strong>
              {activeInn.partnershipRuns} ({activeInn.partnershipBalls}b)
            </strong>{' '}
            • Extras: <strong>{activeInn.extras.total}</strong>
          </div>
        </div>

        <div className="win-prob-wrap" aria-label="Live momentum meter">
          <div className="win-prob-labels tabular">
            <span>
              {firstTeam.shortName} Momentum {team1Prob}%
            </span>
            <span>
              {secondTeam.shortName} Momentum {team2Prob}%
            </span>
          </div>
          <div className="win-prob-track" role="img" aria-label={`${firstTeam.shortName} ${team1Prob}%, ${secondTeam.shortName} ${team2Prob}%`}>
            <div
              className="win-prob-seg"
              style={{ width: `${team1Prob}%`, background: firstTeam.color }}
            />
            <div
              className="win-prob-seg"
              style={{ width: `${team2Prob}%`, background: secondTeam.color }}
            />
          </div>
        </div>

        {/* Active Players & This Over */}
        <div className="hero-sub-grid">
          <div className="sub-panel">
            <div className="sub-panel-head">
              <span>On The Field — {activeBattingTeam.shortName} Innings</span>
              <span className="tabular">Last Over: {activeInn.lastOverRuns} runs</span>
            </div>
            <div className="crease-list">
              <div className="crease-item striker">
                <span className="crease-role">Striker *</span>
                <span className="crease-name">
                  {match[match.currentInnings === 1 ? 'innings1' : 'innings2'].striker || '—'}
                </span>
                <span className="crease-stat tabular">
                  {activeInn.strikerStat
                    ? `${activeInn.strikerStat.runs} (${activeInn.strikerStat.balls})`
                    : '0 (0)'}
                </span>
              </div>
              <div className="crease-item">
                <span className="crease-role">Non-Striker</span>
                <span className="crease-name">
                  {match[match.currentInnings === 1 ? 'innings1' : 'innings2'].nonStriker || '—'}
                </span>
                <span className="crease-stat tabular">
                  {activeInn.nonStrikerStat
                    ? `${activeInn.nonStrikerStat.runs} (${activeInn.nonStrikerStat.balls})`
                    : '0 (0)'}
                </span>
              </div>
              <div className="crease-item">
                <span className="crease-role">Bowler</span>
                <span className="crease-name">
                  {match[match.currentInnings === 1 ? 'innings1' : 'innings2'].bowler || '—'}
                </span>
                <span className="crease-stat tabular">
                  {activeInn.bowlerStat
                    ? `${activeInn.bowlerStat.wickets}-${activeInn.bowlerStat.runs} (${activeInn.bowlerStat.overs})`
                    : '0-0 (0.0)'}
                </span>
              </div>
            </div>
          </div>

          <div className="sub-panel">
            <div className="sub-panel-head">
              <span>This Over</span>
              <span className="tabular">
                {activeInn.currentOverBalls.length > 0
                  ? `Over ${activeInn.currentOverBalls[0].overNumber + 1}`
                  : 'Waiting for first ball'}
              </span>
            </div>
            <div className="ball-tape" aria-label="Deliveries in current over">
              {activeInn.currentOverBalls.length === 0 ? (
                <span className="muted-note">No deliveries bowled yet in this over.</span>
              ) : (
                activeInn.currentOverBalls.map((b) => (
                  <span
                    key={b.index}
                    className={`ball-chip ${b.category}`}
                    title={b.commentary}
                    aria-label={`${b.overLabel}: ${b.commentary}`}
                  >
                    {b.badge}
                  </span>
                ))
              )}
            </div>
          </div>
        </div>
      </div>
    </section>
  );
};
