import React, { useState } from 'react';
import { getTeamByKey } from '../cricketEngine';
import type { ComputedInnings, MatchDoc } from '../types';

interface CommentaryViewProps {
  match: MatchDoc;
  inn1: ComputedInnings;
  inn2: ComputedInnings;
  compact?: boolean;
}

type CommFilter = 'ALL' | 'WICKETS' | 'BOUNDARIES' | 'EXTRAS';

export const CommentaryView: React.FC<CommentaryViewProps> = ({
  match,
  inn1,
  inn2,
  compact = false
}) => {
  const [filter, setFilter] = useState<CommFilter>('ALL');
  const [innTab, setInnTab] = useState<1 | 2>(match.currentInnings);

  const activeChoice = compact ? match.currentInnings : innTab;
  const stats = activeChoice === 1 ? inn1 : inn2;
  const battingTeam = getTeamByKey(
    match,
    activeChoice === 1 ? match.innings1.battingTeam : match.innings2.battingTeam
  );

  const reversed = [...stats.enrichedBalls].reverse();
  const filtered = reversed.filter((b) => {
    if (filter === 'WICKETS') return b.category === 'wicket';
    if (filter === 'BOUNDARIES') return b.category === 'four' || b.category === 'six';
    if (filter === 'EXTRAS') return b.category === 'extra';
    return true;
  });

  const shown = compact ? filtered.slice(0, 12) : filtered;

  return (
    <div className="panel-card">
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.75rem', flexWrap: 'wrap' }}>
        <h3 className="section-heading">
          {compact ? 'Recent Ball Commentary' : `${battingTeam.name} Ball-by-Ball Commentary`}
        </h3>

        {!compact && (
          <div className="commentary-filters" role="group" aria-label="Choose innings commentary">
            {match.currentInnings === 2 && (
              <button
                type="button"
                className="filter-pill"
                aria-pressed={activeChoice === 2}
                onClick={() => setInnTab(2)}
              >
                2nd Inn
              </button>
            )}
            <button
              type="button"
              className="filter-pill"
              aria-pressed={activeChoice === 1}
              onClick={() => setInnTab(1)}
            >
              1st Inn
            </button>
          </div>
        )}
      </div>

      {!compact && (
        <div className="commentary-filters" role="group" aria-label="Filter commentary events">
          {(['ALL', 'BOUNDARIES', 'WICKETS', 'EXTRAS'] as CommFilter[]).map((f) => (
            <button
              key={f}
              type="button"
              className="filter-pill"
              aria-pressed={filter === f}
              onClick={() => setFilter(f)}
            >
              {f === 'ALL'
                ? 'All Balls'
                : f === 'BOUNDARIES'
                  ? '4s & 6s'
                  : f === 'WICKETS'
                    ? 'Wickets'
                    : 'Extras'}
            </button>
          ))}
        </div>
      )}

      {shown.length === 0 ? (
        <p className="muted-note">
          {filter === 'ALL'
            ? 'No deliveries recorded for this innings yet. Start scoring to see live ball-by-ball updates.'
            : 'No deliveries match this filter yet.'}
        </p>
      ) : (
        <ol className="comm-list">
          {shown.map((b) => (
            <li key={`${activeChoice}-${b.index}`} className="comm-item">
              <span className="comm-over tabular">{b.overLabel}</span>
              <span className={`ball-chip ${b.category}`}>{b.badge}</span>
              <div>
                <div className="comm-text">{b.commentary}</div>
                <div className="comm-sub tabular">
                  Score: {b.cumulativeRuns}/{b.cumulativeWickets} • {b.event.bowler} to{' '}
                  {b.event.batter}
                </div>
              </div>
            </li>
          ))}
        </ol>
      )}
    </div>
  );
};
