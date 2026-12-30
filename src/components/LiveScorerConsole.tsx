import React, { useState } from 'react';
import {
  ArrowLeftRight,
  Undo2,
  SlidersHorizontal,
  Users,
  Flag,
  Play,
  Radio,
  Lock
} from 'lucide-react';
import type { ExtraType, MatchDoc } from '../types';

interface LiveScorerConsoleProps {
  match: MatchDoc;
  isOwner: boolean;
  isSignedIn: boolean;
  busy: boolean;
  canUndo: boolean;
  onScoreBall: (params: { runs: number; extra: ExtraType; extraRuns: number }) => void;
  onOpenWicket: () => void;
  onUndo: () => void;
  onSwapStrike: () => void;
  onOpenPlayers: () => void;
  onOpenAdjust: () => void;
  onStartInnings2: () => void;
  onFinishMatch: () => void;
  onReopenMatch: () => void;
  onSignInPrompt: () => void;
  onCreateOwnMatch: () => void;
}

export const LiveScorerConsole: React.FC<LiveScorerConsoleProps> = ({
  match,
  isOwner,
  isSignedIn,
  busy,
  canUndo,
  onScoreBall,
  onOpenWicket,
  onUndo,
  onSwapStrike,
  onOpenPlayers,
  onOpenAdjust,
  onStartInnings2,
  onFinishMatch,
  onReopenMatch,
  onSignInPrompt,
  onCreateOwnMatch
}) => {
  const [pendingExtra, setPendingExtra] = useState<ExtraType | null>(null);

  if (!isOwner) {
    return (
      <section className="inline-banner" aria-label="Score update access">
        <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.5rem' }}>
          <Lock size={16} aria-hidden="true" />
          <span>
            You are watching <strong>{match.title}</strong> live.{' '}
            {isSignedIn
              ? 'Only the match creator can update this scoreboard.'
              : 'Sign in with Google to create your own live scoreboard and push real-time updates.'}
          </span>
        </span>
        {isSignedIn ? (
          <button type="button" className="btn btn-primary btn-sm" onClick={onCreateOwnMatch}>
            Create My Match
          </button>
        ) : (
          <button type="button" className="btn btn-primary btn-sm" onClick={onSignInPrompt}>
            Sign In to Score Matches
          </button>
        )}
      </section>
    );
  }

  const inningsLive = match.status === 'LIVE' || match.status === 'UPCOMING';
  const showStartInn2 = match.currentInnings === 1 && match.status === 'INNINGS_BREAK';

  const commitExtra = (extra: ExtraType, additionalRuns: number) => {
    setPendingExtra(null);
    if (extra === 'WD') {
      onScoreBall({ runs: 0, extra: 'WD', extraRuns: 1 + additionalRuns });
    } else if (extra === 'NB') {
      onScoreBall({ runs: additionalRuns, extra: 'NB', extraRuns: 1 });
    } else {
      onScoreBall({ runs: 0, extra, extraRuns: Math.max(1, additionalRuns) });
    }
  };

  return (
    <section className="scorer-card" aria-label="Live Score Update Console">
      <div className="scorer-head">
        <h2 className="scorer-title">
          <Radio size={16} style={{ color: 'var(--emerald)' }} aria-hidden="true" />
          Live Scorer Deck — Innings {match.currentInnings}
        </h2>
        <span className="muted-note">
          Keys: 0–6 Runs • W Wicket • U Undo • S Swap Strike
        </span>
      </div>

      {showStartInn2 ? (
        <div className="inline-banner warning">
          <span>
            <strong>1st Innings complete!</strong> Ready to begin the chase for{' '}
            <strong>{match.target}</strong> runs.
          </span>
          <button
            type="button"
            className="btn btn-primary"
            disabled={busy}
            onClick={onStartInnings2}
          >
            <Play size={16} aria-hidden="true" />
            Start 2nd Innings
          </button>
        </div>
      ) : match.status === 'COMPLETED' ? (
        <div className="inline-banner">
          <span>
            Match marked <strong>Final</strong> — {match.resultText}.
          </span>
          <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap' }}>
            <button type="button" className="btn btn-sm" disabled={busy} onClick={onReopenMatch}>
              Reopen Live Scoring
            </button>
            <button type="button" className="btn btn-sm" disabled={busy || !canUndo} onClick={onUndo}>
              <Undo2 size={14} aria-hidden="true" />
              Undo Last Ball
            </button>
          </div>
        </div>
      ) : (
        <>
          <div className="scorer-pad-grid">
            <button
              type="button"
              className="score-key"
              disabled={busy || !inningsLive}
              onClick={() => onScoreBall({ runs: 0, extra: 'NONE', extraRuns: 0 })}
              aria-label="Dot ball, 0 runs"
            >
              0<span className="sub">Dot</span>
            </button>
            <button
              type="button"
              className="score-key"
              disabled={busy || !inningsLive}
              onClick={() => onScoreBall({ runs: 1, extra: 'NONE', extraRuns: 0 })}
              aria-label="1 run"
            >
              1<span className="sub">Single</span>
            </button>
            <button
              type="button"
              className="score-key"
              disabled={busy || !inningsLive}
              onClick={() => onScoreBall({ runs: 2, extra: 'NONE', extraRuns: 0 })}
              aria-label="2 runs"
            >
              2<span className="sub">Double</span>
            </button>
            <button
              type="button"
              className="score-key"
              disabled={busy || !inningsLive}
              onClick={() => onScoreBall({ runs: 3, extra: 'NONE', extraRuns: 0 })}
              aria-label="3 runs"
            >
              3<span className="sub">Triple</span>
            </button>
            <button
              type="button"
              className="score-key key-four"
              disabled={busy || !inningsLive}
              onClick={() => onScoreBall({ runs: 4, extra: 'NONE', extraRuns: 0 })}
              aria-label="4 runs boundary"
            >
              4<span className="sub">Four</span>
            </button>
            <button
              type="button"
              className="score-key key-six"
              disabled={busy || !inningsLive}
              onClick={() => onScoreBall({ runs: 6, extra: 'NONE', extraRuns: 0 })}
              aria-label="6 runs maximum"
            >
              6<span className="sub">Six</span>
            </button>
            <button
              type="button"
              className="score-key key-extra"
              disabled={busy || !inningsLive}
              onClick={() => setPendingExtra(pendingExtra === 'WD' ? null : 'WD')}
              aria-pressed={pendingExtra === 'WD'}
              aria-label="Wide ball extra"
            >
              WD<span className="sub">Wide</span>
            </button>
            <button
              type="button"
              className="score-key key-extra"
              disabled={busy || !inningsLive}
              onClick={() => setPendingExtra(pendingExtra === 'NB' ? null : 'NB')}
              aria-pressed={pendingExtra === 'NB'}
              aria-label="No ball extra"
            >
              NB<span className="sub">No Ball</span>
            </button>
            <button
              type="button"
              className="score-key key-extra"
              disabled={busy || !inningsLive}
              onClick={() => setPendingExtra(pendingExtra === 'B' ? null : 'B')}
              aria-pressed={pendingExtra === 'B'}
              aria-label="Bye extra"
            >
              B<span className="sub">Bye</span>
            </button>
            <button
              type="button"
              className="score-key key-extra"
              disabled={busy || !inningsLive}
              onClick={() => setPendingExtra(pendingExtra === 'LB' ? null : 'LB')}
              aria-pressed={pendingExtra === 'LB'}
              aria-label="Leg bye extra"
            >
              LB<span className="sub">Leg Bye</span>
            </button>
            <button
              type="button"
              className="score-key key-wicket"
              disabled={busy || !inningsLive}
              onClick={onOpenWicket}
              aria-label="Record wicket"
            >
              W<span className="sub">Wicket</span>
            </button>
          </div>

          {pendingExtra && (
            <div className="extra-popover-bar" role="group" aria-label={`Select runs for ${pendingExtra}`}>
              <strong>
                {pendingExtra === 'WD'
                  ? 'Wide + extra runs:'
                  : pendingExtra === 'NB'
                    ? 'No Ball + bat runs:'
                    : pendingExtra === 'B'
                      ? 'Bye runs:'
                      : 'Leg Bye runs:'}
              </strong>
              {(pendingExtra === 'WD' || pendingExtra === 'NB'
                ? [0, 1, 2, 3, 4, 6]
                : [1, 2, 3, 4]
              ).map((r) => (
                <button
                  key={r}
                  type="button"
                  className="btn btn-sm"
                  disabled={busy}
                  onClick={() => commitExtra(pendingExtra, r)}
                >
                  {pendingExtra === 'WD'
                    ? r === 0
                      ? 'WD (1)'
                      : `WD + ${r}`
                    : pendingExtra === 'NB'
                      ? r === 0
                        ? 'NB (1)'
                        : `NB + ${r}`
                      : `${pendingExtra} ${r}`}
                </button>
              ))}
              <button
                type="button"
                className="btn btn-ghost btn-sm"
                onClick={() => setPendingExtra(null)}
              >
                Cancel
              </button>
            </div>
          )}

          <div className="scorer-toolbar">
            <div className="scorer-tools-left">
              <button type="button" className="btn btn-sm" disabled={busy} onClick={onSwapStrike}>
                <ArrowLeftRight size={14} aria-hidden="true" />
                Swap Strike
              </button>
              <button
                type="button"
                className="btn btn-sm"
                disabled={busy || !canUndo}
                onClick={onUndo}
              >
                <Undo2 size={14} aria-hidden="true" />
                Undo Ball
              </button>
              <button type="button" className="btn btn-sm" disabled={busy} onClick={onOpenPlayers}>
                <Users size={14} aria-hidden="true" />
                Change Players
              </button>
              <button type="button" className="btn btn-sm" disabled={busy} onClick={onOpenAdjust}>
                <SlidersHorizontal size={14} aria-hidden="true" />
                Manual Adjust
              </button>
            </div>

            <div className="scorer-tools-right">
              {match.currentInnings === 1 && (
                <button
                  type="button"
                  className="btn btn-sm"
                  disabled={busy}
                  onClick={onStartInnings2}
                >
                  <Play size={14} aria-hidden="true" />
                  End Innings / Start 2nd
                </button>
              )}
              <button
                type="button"
                className="btn btn-sm btn-danger"
                disabled={busy}
                onClick={onFinishMatch}
              >
                <Flag size={14} aria-hidden="true" />
                End Match
              </button>
            </div>
          </div>
        </>
      )}
    </section>
  );
};
