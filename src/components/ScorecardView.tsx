import React from 'react';
import { getTeamByKey } from '../cricketEngine';
import type { ComputedInnings, MatchDoc } from '../types';

interface ScorecardViewProps {
  match: MatchDoc;
  inn1: ComputedInnings;
  inn2: ComputedInnings;
}

const InningsScorecardBlock: React.FC<{
  title: string;
  captionId: string;
  bowlCaptionId: string;
  stats: ComputedInnings;
}> = ({ title, captionId, bowlCaptionId, stats }) => (
  <div className="panel-card">
    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'baseline', flexWrap: 'wrap', gap: '0.5rem' }}>
      <h3 className="section-heading">{title}</h3>
      <span className="tabular" style={{ fontFamily: 'var(--font-display)', fontSize: '1.45rem', fontWeight: 800 }}>
        {stats.totalRuns}/{stats.totalWickets}{' '}
        <span className="overs-label">({stats.oversText} ov • CRR {stats.crr.toFixed(2)})</span>
      </span>
    </div>

    <div tabIndex={0} role="region" aria-labelledby={captionId} className="table-wrapper">
      <table className="score-table">
        <caption id={captionId}>Batting Scorecard</caption>
        <thead>
          <tr>
            <th scope="col">Batter</th>
            <th scope="col">Dismissal</th>
            <th scope="col" className="num">R</th>
            <th scope="col" className="num">B</th>
            <th scope="col" className="num">4s</th>
            <th scope="col" className="num">6s</th>
            <th scope="col" className="num">SR</th>
          </tr>
        </thead>
        <tbody>
          {stats.batters.length === 0 ? (
            <tr>
              <td colSpan={7} style={{ color: 'var(--muted)' }}>
                No batting stats recorded yet.
              </td>
            </tr>
          ) : (
            stats.batters.map((b) => (
              <tr key={b.name} className={b.isAtCrease ? 'active-batter' : undefined}>
                <th scope="row">
                  {b.name}
                  {b.isOnStrike ? ' *' : b.isAtCrease ? ' (not out)' : ''}
                </th>
                <td className="dismissal-cell" data-label="Dismissal">
                  {b.out ? b.dismissalText : 'not out'}
                </td>
                <td className="num" data-label="R"><strong>{b.runs}</strong></td>
                <td className="num" data-label="B">{b.balls}</td>
                <td className="num" data-label="4s">{b.fours}</td>
                <td className="num" data-label="6s">{b.sixes}</td>
                <td className="num" data-label="SR">{b.strikeRate.toFixed(1)}</td>
              </tr>
            ))
          )}
        </tbody>
      </table>
    </div>

    <div className="inline-banner tabular">
      <span>
        <strong>Extras:</strong> {stats.extras.total} (WD {stats.extras.wides}, NB {stats.extras.noBalls}, B {stats.extras.byes}, LB {stats.extras.legByes})
      </span>
      <span>
        <strong>Total:</strong> {stats.totalRuns}/{stats.totalWickets} ({stats.oversText} ov)
      </span>
    </div>

    {stats.fallOfWickets.length > 0 && (
      <div>
        <h4 style={{ margin: '0 0 0.45rem', fontSize: '0.8rem', textTransform: 'uppercase', letterSpacing: '0.06em', color: 'var(--muted)' }}>
          Fall of Wickets
        </h4>
        <div className="fow-grid">
          {stats.fallOfWickets.map((f) => (
            <span key={`${f.wicketNumber}-${f.batter}`} className="fow-chip tabular">
              <strong>
                {f.wicketNumber}-{f.score}
              </strong>{' '}
              ({f.batter}, {f.overText} ov)
            </span>
          ))}
        </div>
      </div>
    )}

    <div tabIndex={0} role="region" aria-labelledby={bowlCaptionId} className="table-wrapper">
      <table className="score-table">
        <caption id={bowlCaptionId}>Bowling Figures</caption>
        <thead>
          <tr>
            <th scope="col">Bowler</th>
            <th scope="col" className="num">O</th>
            <th scope="col" className="num">M</th>
            <th scope="col" className="num">R</th>
            <th scope="col" className="num">W</th>
            <th scope="col" className="num">WD</th>
            <th scope="col" className="num">NB</th>
            <th scope="col" className="num">ECON</th>
          </tr>
        </thead>
        <tbody>
          {stats.bowlers.length === 0 ? (
            <tr>
              <td colSpan={8} style={{ color: 'var(--muted)' }}>
                No bowling figures recorded yet.
              </td>
            </tr>
          ) : (
            stats.bowlers.map((bw) => (
              <tr key={bw.name} className={bw.isCurrent ? 'active-batter' : undefined}>
                <th scope="row">
                  {bw.name}
                  {bw.isCurrent ? ' *' : ''}
                </th>
                <td className="num" data-label="O">{bw.overs}</td>
                <td className="num" data-label="M">{bw.maidens}</td>
                <td className="num" data-label="R">{bw.runs}</td>
                <td className="num" data-label="W"><strong>{bw.wickets}</strong></td>
                <td className="num" data-label="WD">{bw.wides}</td>
                <td className="num" data-label="NB">{bw.noBalls}</td>
                <td className="num" data-label="ECON">{bw.economy.toFixed(2)}</td>
              </tr>
            ))
          )}
        </tbody>
      </table>
    </div>
  </div>
);

export const ScorecardView: React.FC<ScorecardViewProps> = ({ match, inn1, inn2 }) => {
  const team1 = getTeamByKey(match, match.innings1.battingTeam);
  const team2 = getTeamByKey(match, match.innings2.battingTeam);

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
      {match.currentInnings === 2 && (
        <InningsScorecardBlock
          title={`2nd Innings • ${team2.name}`}
          captionId="inn2-bat-cap"
          bowlCaptionId="inn2-bowl-cap"
          stats={inn2}
        />
      )}
      <InningsScorecardBlock
        title={`1st Innings • ${team1.name}`}
        captionId="inn1-bat-cap"
        bowlCaptionId="inn1-bowl-cap"
        stats={inn1}
      />
    </div>
  );
};
