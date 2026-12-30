import React from 'react';
import { getTeamByKey } from '../cricketEngine';
import type { ComputedInnings, MatchDoc } from '../types';

interface MatchChartsProps {
  match: MatchDoc;
  inn1: ComputedInnings;
  inn2: ComputedInnings;
}

export const MatchCharts: React.FC<MatchChartsProps> = ({ match, inn1, inn2 }) => {
  const team1 = getTeamByKey(match, match.innings1.battingTeam);
  const team2 = getTeamByKey(match, match.innings2.battingTeam);

  const maxOvers = Math.max(
    1,
    inn1.overs.length,
    inn2.overs.length,
    match.oversPerInnings
  );

  // Worm chart dimensions
  const w = 540;
  const h = 230;
  const padL = 42;
  const padR = 16;
  const padT = 18;
  const padB = 34;
  const innerW = w - padL - padR;
  const innerH = h - padT - padB;

  const maxRuns = Math.max(
    20,
    inn1.totalRuns,
    inn2.totalRuns,
    ...inn1.overs.map((o) => o.cumulativeRuns),
    ...inn2.overs.map((o) => o.cumulativeRuns)
  );
  const yCeiling = Math.ceil(maxRuns / 10) * 10;

  const xScale = (over: number) => padL + (over / maxOvers) * innerW;
  const yScale = (runs: number) => padT + innerH - (runs / yCeiling) * innerH;

  const buildPolyline = (overs: ComputedInnings['overs']) => {
    const pts = [`${xScale(0)},${yScale(0)}`];
    overs.forEach((o) => {
      pts.push(`${xScale(o.overNumber)},${yScale(o.cumulativeRuns)}`);
    });
    return pts.join(' ');
  };

  // Manhattan chart dimensions
  const maxOverRuns = Math.max(
    12,
    ...inn1.overs.map((o) => o.runs),
    ...inn2.overs.map((o) => o.runs)
  );
  const manCeiling = Math.ceil(maxOverRuns / 4) * 4;
  const yBar = (runs: number) => (runs / manCeiling) * innerH;
  const totalSlots = Math.max(inn1.overs.length, inn2.overs.length, 1);
  const slotW = innerW / totalSlots;
  const hasInn2 = inn2.overs.length > 0;
  const barW = Math.max(5, Math.min(20, hasInn2 ? slotW * 0.36 : slotW * 0.56));

  const yTicks = [0, 0.25, 0.5, 0.75, 1].map((t) => Math.round(t * yCeiling));
  const mTicks = [0, 0.25, 0.5, 0.75, 1].map((t) => Math.round(t * manCeiling));

  return (
    <div className="charts-grid">
      <figure className="chart-figure">
        <div className="chart-title-row">
          <h3 className="section-heading" style={{ fontSize: '0.94rem' }}>
            Run Worm Comparison
          </h3>
          <div className="chart-legend">
            <span className="legend-item">
              <span className="legend-swatch" style={{ background: team1.color }} />
              {team1.shortName}
            </span>
            {hasInn2 && (
              <span className="legend-item">
                <span className="legend-swatch" style={{ background: team2.color }} />
                {team2.shortName}
              </span>
            )}
          </div>
        </div>

        <svg
          viewBox={`0 0 ${w} ${h}`}
          className="chart-svg"
          role="img"
          aria-label={`Cumulative run worm chart comparing ${team1.name} and ${team2.name}`}
        >
          {yTicks.map((tick) => (
            <g key={tick}>
              <line
                x1={padL}
                x2={w - padR}
                y1={yScale(tick)}
                y2={yScale(tick)}
                stroke="currentColor"
                strokeOpacity={0.14}
                strokeDasharray="3 4"
              />
              <text
                x={padL - 8}
                y={yScale(tick) + 4}
                textAnchor="end"
                fontSize="11"
                fill="currentColor"
                fillOpacity={0.62}
              >
                {tick}
              </text>
            </g>
          ))}

          {Array.from({ length: Math.min(maxOvers, 10) }, (_, i) => {
            const ov = Math.round(((i + 1) / Math.min(maxOvers, 10)) * maxOvers);
            return (
              <text
                key={`${i}-${ov}`}
                x={xScale(ov)}
                y={h - 10}
                textAnchor="middle"
                fontSize="11"
                fill="currentColor"
                fillOpacity={0.62}
              >
                {ov}
              </text>
            );
          })}

          {inn1.overs.length > 0 && (
            <>
              <polyline
                fill="none"
                stroke={team1.color}
                strokeWidth={3}
                strokeLinecap="round"
                strokeLinejoin="round"
                points={buildPolyline(inn1.overs)}
              />
              {inn1.overs.map((o) => (
                <g key={`i1-${o.overNumber}`}>
                  <circle
                    cx={xScale(o.overNumber)}
                    cy={yScale(o.cumulativeRuns)}
                    r={o.wickets > 0 ? 5 : 3}
                    fill={o.wickets > 0 ? '#f43f5e' : team1.color}
                    stroke="#060a13"
                    strokeWidth={1.5}
                  />
                </g>
              ))}
            </>
          )}

          {hasInn2 && (
            <>
              <polyline
                fill="none"
                stroke={team2.color}
                strokeWidth={3}
                strokeLinecap="round"
                strokeLinejoin="round"
                points={buildPolyline(inn2.overs)}
              />
              {inn2.overs.map((o) => (
                <g key={`i2-${o.overNumber}`}>
                  <circle
                    cx={xScale(o.overNumber)}
                    cy={yScale(o.cumulativeRuns)}
                    r={o.wickets > 0 ? 5 : 3}
                    fill={o.wickets > 0 ? '#f43f5e' : team2.color}
                    stroke="#060a13"
                    strokeWidth={1.5}
                  />
                </g>
              ))}
            </>
          )}
        </svg>
        <figcaption className="muted-note">
          Over-by-over cumulative score progression. Red markers indicate overs with wickets.
        </figcaption>
      </figure>

      <figure className="chart-figure">
        <div className="chart-title-row">
          <h3 className="section-heading" style={{ fontSize: '0.94rem' }}>
            Manhattan Runs Per Over
          </h3>
          <div className="chart-legend">
            <span className="legend-item">
              <span className="legend-swatch" style={{ background: team1.color }} />
              {team1.shortName}
            </span>
            {hasInn2 && (
              <span className="legend-item">
                <span className="legend-swatch" style={{ background: team2.color }} />
                {team2.shortName}
              </span>
            )}
          </div>
        </div>

        <svg
          viewBox={`0 0 ${w} ${h}`}
          className="chart-svg"
          role="img"
          aria-label="Manhattan bar chart showing runs scored in each over"
        >
          {mTicks.map((tick) => {
            const y = padT + innerH - yBar(tick);
            return (
              <g key={tick}>
                <line
                  x1={padL}
                  x2={w - padR}
                  y1={y}
                  y2={y}
                  stroke="currentColor"
                  strokeOpacity={0.14}
                  strokeDasharray="3 4"
                />
                <text
                  x={padL - 8}
                  y={y + 4}
                  textAnchor="end"
                  fontSize="11"
                  fill="currentColor"
                  fillOpacity={0.62}
                >
                  {tick}
                </text>
              </g>
            );
          })}

          {Array.from({ length: totalSlots }, (_, idx) => {
            const ovNo = idx + 1;
            const o1 = inn1.overs.find((o) => o.overNumber === ovNo);
            const o2 = inn2.overs.find((o) => o.overNumber === ovNo);
            const centerX = padL + idx * slotW + slotW / 2;
            const baseY = padT + innerH;

            return (
              <g key={ovNo}>
                {o1 && (
                  <>
                    <rect
                      x={hasInn2 ? centerX - barW - 1 : centerX - barW / 2}
                      y={baseY - yBar(o1.runs)}
                      width={barW}
                      height={Math.max(2, yBar(o1.runs))}
                      rx={3}
                      fill={team1.color}
                    >
                      <title>{`${team1.shortName} Over ${ovNo}: ${o1.runs} runs, ${o1.wickets} wkt`}</title>
                    </rect>
                    {o1.wickets > 0 && (
                      <circle
                        cx={hasInn2 ? centerX - barW / 2 - 1 : centerX}
                        cy={baseY - yBar(o1.runs) - 7}
                        r={4}
                        fill="#f43f5e"
                      />
                    )}
                  </>
                )}
                {o2 && (
                  <>
                    <rect
                      x={centerX + 1}
                      y={baseY - yBar(o2.runs)}
                      width={barW}
                      height={Math.max(2, yBar(o2.runs))}
                      rx={3}
                      fill={team2.color}
                    >
                      <title>{`${team2.shortName} Over ${ovNo}: ${o2.runs} runs, ${o2.wickets} wkt`}</title>
                    </rect>
                    {o2.wickets > 0 && (
                      <circle
                        cx={centerX + barW / 2 + 1}
                        cy={baseY - yBar(o2.runs) - 7}
                        r={4}
                        fill="#f43f5e"
                      />
                    )}
                  </>
                )}
                <text
                  x={centerX}
                  y={h - 10}
                  textAnchor="middle"
                  fontSize="11"
                  fill="currentColor"
                  fillOpacity={0.62}
                >
                  {ovNo}
                </text>
              </g>
            );
          })}
        </svg>
        <figcaption className="muted-note">
          Runs conceded each over across innings. Dots above bars highlight wicket overs.
        </figcaption>
      </figure>
    </div>
  );
};
