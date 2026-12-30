import React, { useEffect, useRef, useState } from 'react';
import { X } from 'lucide-react';
import { TEAM_COLOR_PRESETS } from '../cricketEngine';
import type {
  MatchDoc,
  MatchFormat,
  SavedTeam,
  TeamInfo,
  TeamKey,
  TossDecision,
  WicketType
} from '../types';

/** Reusable native modal dialog wrapper adhering to Modern Web Guidance. */
const ModalShell: React.FC<{
  open: boolean;
  title: string;
  titleId: string;
  onClose: () => void;
  lightDismiss?: boolean;
  children: React.ReactNode;
}> = ({ open, title, titleId, onClose, lightDismiss = true, children }) => {
  const ref = useRef<HTMLDialogElement>(null);

  useEffect(() => {
    const dialog = ref.current;
    if (!dialog) return;
    if (open && !dialog.open) {
      dialog.showModal();
    } else if (!open && dialog.open) {
      dialog.close();
    }
  }, [open]);

  // Fallback light dismiss when closedby is unsupported
  useEffect(() => {
    const dialog = ref.current;
    if (!dialog || !lightDismiss || 'closedBy' in HTMLDialogElement.prototype) return;
    const isOutside = (e: PointerEvent) => {
      const r = dialog.getBoundingClientRect();
      return e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom;
    };
    let pressedOut = false;
    const onDown = (e: PointerEvent) => { pressedOut = isOutside(e); };
    const onUp = (e: PointerEvent) => {
      if (pressedOut && isOutside(e)) dialog.close();
    };
    dialog.addEventListener('pointerdown', onDown);
    dialog.addEventListener('pointerup', onUp);
    return () => {
      dialog.removeEventListener('pointerdown', onDown);
      dialog.removeEventListener('pointerup', onUp);
    };
  }, [lightDismiss]);

  return (
    <dialog
      ref={ref}
      className="app-dialog"
      aria-labelledby={titleId}
      {...({ closedby: lightDismiss ? 'any' : 'closerequest' } as Record<string, string>)}
      onClose={() => {
        if (ref.current) ref.current.returnValue = '';
        onClose();
      }}
    >
      <div className="dialog-head">
        <h1 id={titleId} className="dialog-title">
          {title}
        </h1>
        <button
          type="button"
          className="btn btn-icon btn-ghost btn-sm"
          onClick={onClose}
          aria-label="Close dialog"
        >
          <X size={18} aria-hidden="true" />
        </button>
      </div>
      {children}
    </dialog>
  );
};

function deriveShortName(name: string, fallback: string): string {
  const words = name.trim().split(/\s+/).filter(Boolean);
  if (words.length >= 2) {
    return words
      .map((w) => w[0])
      .join('')
      .toUpperCase()
      .replace(/[^A-Z0-9]/g, '')
      .slice(0, 4);
  }
  const clean = name.toUpperCase().replace(/[^A-Z0-9]/g, '');
  return clean.slice(0, 3) || fallback;
}

function parsePlayersList(text: string): string[] {
  return text
    .split(/[\n,]+/)
    .map((s) => s.trim().slice(0, 40))
    .filter(Boolean)
    .slice(0, 15);
}

/* ==================== Match Create / Edit Dialog ==================== */
export interface MatchFormPayload {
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
}

export const MatchFormDialog: React.FC<{
  open: boolean;
  mode: 'create' | 'edit';
  initialMatch?: MatchDoc | null;
  presetTeamA?: SavedTeam | null;
  savedTeams: SavedTeam[];
  onClose: () => void;
  onSubmit: (payload: MatchFormPayload) => void;
}> = ({ open, mode, initialMatch, presetTeamA, savedTeams, onClose, onSubmit }) => {
  const [tournament, setTournament] = useState('Local Premier League');
  const [venue, setVenue] = useState('Central Cricket Ground');
  const [format, setFormat] = useState<MatchFormat>('T20');
  const [overs, setOvers] = useState(20);
  const [wickets, setWickets] = useState(10);
  const [tossWinner, setTossWinner] = useState<TeamKey>('A');
  const [tossDecision, setTossDecision] = useState<TossDecision>('BAT');
  const [isPublic, setIsPublic] = useState(true);

  const [nameA, setNameA] = useState('Mumbai Strikers');
  const [shortA, setShortA] = useState('MUM');
  const [colorA, setColorA] = useState('#2563EB');
  const [playersA, setPlayersA] = useState('');

  const [nameB, setNameB] = useState('Delhi Warriors');
  const [shortB, setShortB] = useState('DEL');
  const [colorB, setColorB] = useState('#DC2626');
  const [playersB, setPlayersB] = useState('');

  const [striker, setStriker] = useState('');
  const [nonStriker, setNonStriker] = useState('');
  const [bowler, setBowler] = useState('');

  useEffect(() => {
    if (!open) return;
    if (mode === 'edit' && initialMatch) {
      setTournament(initialMatch.tournament);
      setVenue(initialMatch.venue);
      setFormat(initialMatch.format);
      setOvers(initialMatch.oversPerInnings);
      setWickets(initialMatch.wicketsPerInnings);
      setTossWinner(initialMatch.tossWinner);
      setTossDecision(initialMatch.tossDecision);
      setIsPublic(initialMatch.isPublic);
      setNameA(initialMatch.teamA.name);
      setShortA(initialMatch.teamA.shortName);
      setColorA(initialMatch.teamA.color);
      setPlayersA(initialMatch.teamA.players.join(', '));
      setNameB(initialMatch.teamB.name);
      setShortB(initialMatch.teamB.shortName);
      setColorB(initialMatch.teamB.color);
      setPlayersB(initialMatch.teamB.players.join(', '));
    } else {
      setTournament('Weekend Cricket Cup');
      setVenue('City Stadium');
      setFormat('T20');
      setOvers(20);
      setWickets(10);
      setTossWinner('A');
      setTossDecision('BAT');
      setIsPublic(true);
      if (presetTeamA) {
        setNameA(presetTeamA.name);
        setShortA(presetTeamA.shortName);
        setColorA(presetTeamA.color);
        setPlayersA(presetTeamA.players.join(', '));
        setVenue(presetTeamA.homeGround || 'City Stadium');
      } else {
        setNameA('');
        setShortA('');
        setColorA('#2563EB');
        setPlayersA('');
      }
      setNameB('');
      setShortB('');
      setColorB('#DC2626');
      setPlayersB('');
      setStriker('');
      setNonStriker('');
      setBowler('');
    }
  }, [open, mode, initialMatch, presetTeamA]);

  const applySavedTeam = (target: 'A' | 'B', id: string) => {
    const found = savedTeams.find((t) => t.id === id);
    if (!found) return;
    if (target === 'A') {
      setNameA(found.name);
      setShortA(found.shortName);
      setColorA(found.color);
      setPlayersA(found.players.join(', '));
    } else {
      setNameB(found.name);
      setShortB(found.shortName);
      setColorB(found.color);
      setPlayersB(found.players.join(', '));
    }
  };

  const handleFormatChange = (f: MatchFormat) => {
    setFormat(f);
    if (f === 'T20') setOvers(20);
    if (f === 'ODI') setOvers(50);
    if (f === 'T10') setOvers(10);
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!nameA.trim() || !nameB.trim()) return;
    onSubmit({
      tournament,
      venue,
      format,
      oversPerInnings: Number(overs) || 20,
      wicketsPerInnings: Number(wickets) || 10,
      tossWinner,
      tossDecision,
      isPublic,
      teamA: {
        name: nameA.trim(),
        shortName: shortA.trim().toUpperCase() || deriveShortName(nameA, 'TMA'),
        color: colorA,
        players: parsePlayersList(playersA)
      },
      teamB: {
        name: nameB.trim(),
        shortName: shortB.trim().toUpperCase() || deriveShortName(nameB, 'TMB'),
        color: colorB,
        players: parsePlayersList(playersB)
      },
      striker,
      nonStriker,
      bowler
    });
  };

  return (
    <ModalShell
      open={open}
      title={mode === 'create' ? 'Start New Live Match' : 'Edit Teams & Match Details'}
      titleId="match-modal-title"
      onClose={onClose}
      lightDismiss={false}
    >
      <form onSubmit={handleSubmit} style={{ display: 'contents' }}>
        <div className="dialog-body">
          <div className="form-grid-2">
            <fieldset className="form-fieldset">
              <legend>Team A</legend>
              {savedTeams.length > 0 && (
                <div className="field">
                  <label htmlFor="pick-team-a">Load Saved Team</label>
                  <select
                    id="pick-team-a"
                    defaultValue=""
                    onChange={(e) => applySavedTeam('A', e.target.value)}
                  >
                    <option value="">Choose saved team...</option>
                    {savedTeams.map((t) => (
                      <option key={t.id} value={t.id}>
                        {t.name} ({t.shortName})
                      </option>
                    ))}
                  </select>
                </div>
              )}
              <div className="field">
                <label htmlFor="team-a-name">Team A Name *</label>
                <input
                  id="team-a-name"
                  required
                  maxLength={60}
                  autoFocus
                  placeholder="e.g. Mumbai Strikers"
                  value={nameA}
                  onChange={(e) => {
                    setNameA(e.target.value);
                    if (mode === 'create' && !shortA) {
                      setShortA(deriveShortName(e.target.value, ''));
                    }
                  }}
                />
              </div>
              <div className="field">
                <label htmlFor="team-a-short">Short Code (2–5 chars)</label>
                <input
                  id="team-a-short"
                  maxLength={5}
                  placeholder="e.g. MUM"
                  value={shortA}
                  onChange={(e) => setShortA(e.target.value.toUpperCase().replace(/[^A-Z0-9]/g, ''))}
                />
              </div>
              <div className="field">
                <label>Jersey Color</label>
                <div className="color-swatches">
                  {TEAM_COLOR_PRESETS.slice(0, 6).map((c) => (
                    <button
                      key={c.hex}
                      type="button"
                      className="swatch-btn"
                      style={{ background: c.hex }}
                      aria-label={`Team A color ${c.name}`}
                      aria-pressed={colorA.toLowerCase() === c.hex.toLowerCase()}
                      onClick={() => setColorA(c.hex)}
                    />
                  ))}
                  <input
                    type="color"
                    aria-label="Custom Team A color"
                    value={colorA}
                    onChange={(e) => setColorA(e.target.value)}
                    style={{ width: 34, height: 30, padding: 2, minBlockSize: 30, cursor: 'pointer' }}
                  />
                </div>
              </div>
              <div className="field">
                <label htmlFor="team-a-players">Players (optional, comma separated)</label>
                <textarea
                  id="team-a-players"
                  placeholder="R. Sharma, S. Yadav, J. Bumrah..."
                  value={playersA}
                  onChange={(e) => setPlayersA(e.target.value)}
                />
              </div>
            </fieldset>

            <fieldset className="form-fieldset">
              <legend>Team B</legend>
              {savedTeams.length > 0 && (
                <div className="field">
                  <label htmlFor="pick-team-b">Load Saved Team</label>
                  <select
                    id="pick-team-b"
                    defaultValue=""
                    onChange={(e) => applySavedTeam('B', e.target.value)}
                  >
                    <option value="">Choose saved team...</option>
                    {savedTeams.map((t) => (
                      <option key={t.id} value={t.id}>
                        {t.name} ({t.shortName})
                      </option>
                    ))}
                  </select>
                </div>
              )}
              <div className="field">
                <label htmlFor="team-b-name">Team B Name *</label>
                <input
                  id="team-b-name"
                  required
                  maxLength={60}
                  placeholder="e.g. Bengaluru Titans"
                  value={nameB}
                  onChange={(e) => {
                    setNameB(e.target.value);
                    if (mode === 'create' && !shortB) {
                      setShortB(deriveShortName(e.target.value, ''));
                    }
                  }}
                />
              </div>
              <div className="field">
                <label htmlFor="team-b-short">Short Code (2–5 chars)</label>
                <input
                  id="team-b-short"
                  maxLength={5}
                  placeholder="e.g. BLR"
                  value={shortB}
                  onChange={(e) => setShortB(e.target.value.toUpperCase().replace(/[^A-Z0-9]/g, ''))}
                />
              </div>
              <div className="field">
                <label>Jersey Color</label>
                <div className="color-swatches">
                  {TEAM_COLOR_PRESETS.slice(1, 7).map((c) => (
                    <button
                      key={c.hex}
                      type="button"
                      className="swatch-btn"
                      style={{ background: c.hex }}
                      aria-label={`Team B color ${c.name}`}
                      aria-pressed={colorB.toLowerCase() === c.hex.toLowerCase()}
                      onClick={() => setColorB(c.hex)}
                    />
                  ))}
                  <input
                    type="color"
                    aria-label="Custom Team B color"
                    value={colorB}
                    onChange={(e) => setColorB(e.target.value)}
                    style={{ width: 34, height: 30, padding: 2, minBlockSize: 30, cursor: 'pointer' }}
                  />
                </div>
              </div>
              <div className="field">
                <label htmlFor="team-b-players">Players (optional, comma separated)</label>
                <textarea
                  id="team-b-players"
                  placeholder="V. Kohli, M. Siraj, R. Patidar..."
                  value={playersB}
                  onChange={(e) => setPlayersB(e.target.value)}
                />
              </div>
            </fieldset>
          </div>

          <div className="form-grid-2">
            <div className="field">
              <label htmlFor="match-tourney">Tournament / Series</label>
              <input
                id="match-tourney"
                maxLength={80}
                value={tournament}
                onChange={(e) => setTournament(e.target.value)}
              />
            </div>
            <div className="field">
              <label htmlFor="match-venue">Venue / Ground</label>
              <input
                id="match-venue"
                maxLength={100}
                value={venue}
                onChange={(e) => setVenue(e.target.value)}
              />
            </div>
          </div>

          <div className="form-grid-2">
            <div className="field">
              <label htmlFor="match-format">Match Format</label>
              <select
                id="match-format"
                value={format}
                onChange={(e) => handleFormatChange(e.target.value as MatchFormat)}
              >
                <option value="T20">T20 (20 Overs)</option>
                <option value="T10">T10 (10 Overs)</option>
                <option value="ODI">ODI (50 Overs)</option>
                <option value="CUSTOM">Custom Overs</option>
              </select>
            </div>
            <div className="form-grid-2">
              <div className="field">
                <label htmlFor="match-overs">Overs</label>
                <input
                  id="match-overs"
                  type="number"
                  min={1}
                  max={50}
                  required
                  value={overs}
                  onChange={(e) => setOvers(Number(e.target.value))}
                />
              </div>
              <div className="field">
                <label htmlFor="match-wickets">Wickets</label>
                <input
                  id="match-wickets"
                  type="number"
                  min={1}
                  max={10}
                  required
                  value={wickets}
                  onChange={(e) => setWickets(Number(e.target.value))}
                />
              </div>
            </div>
          </div>

          {mode === 'create' && (
            <>
              <div className="form-grid-2">
                <div className="field">
                  <label htmlFor="toss-winner">Toss Winner</label>
                  <select
                    id="toss-winner"
                    value={tossWinner}
                    onChange={(e) => setTossWinner(e.target.value as TeamKey)}
                  >
                    <option value="A">{nameA.trim() || 'Team A'}</option>
                    <option value="B">{nameB.trim() || 'Team B'}</option>
                  </select>
                </div>
                <div className="field">
                  <label htmlFor="toss-decision">Decision</label>
                  <select
                    id="toss-decision"
                    value={tossDecision}
                    onChange={(e) => setTossDecision(e.target.value as TossDecision)}
                  >
                    <option value="BAT">Bat First</option>
                    <option value="BOWL">Bowl First</option>
                  </select>
                </div>
              </div>

              <div className="form-grid-2">
                <div className="field">
                  <label htmlFor="open-striker">Opening Striker</label>
                  <input
                    id="open-striker"
                    maxLength={40}
                    placeholder="Defaults to Batter 1"
                    value={striker}
                    onChange={(e) => setStriker(e.target.value)}
                  />
                </div>
                <div className="field">
                  <label htmlFor="open-nonstriker">Opening Non-Striker</label>
                  <input
                    id="open-nonstriker"
                    maxLength={40}
                    placeholder="Defaults to Batter 2"
                    value={nonStriker}
                    onChange={(e) => setNonStriker(e.target.value)}
                  />
                </div>
              </div>

              <div className="field">
                <label htmlFor="open-bowler">Opening Bowler</label>
                <input
                  id="open-bowler"
                  maxLength={40}
                  placeholder="Defaults to Bowler 1"
                  value={bowler}
                  onChange={(e) => setBowler(e.target.value)}
                />
              </div>
            </>
          )}

          <div className="checkbox-row">
            <input
              id="match-public"
              type="checkbox"
              checked={isPublic}
              onChange={(e) => setIsPublic(e.target.checked)}
            />
            <label htmlFor="match-public">
              Public live scoreboard (anyone with the app or share link can watch live)
            </label>
          </div>
        </div>

        <div className="dialog-foot">
          <button type="button" className="btn" onClick={onClose}>
            Cancel
          </button>
          <button type="submit" className="btn btn-primary">
            {mode === 'create' ? 'Launch Live Match' : 'Save Team Changes'}
          </button>
        </div>
      </form>
    </ModalShell>
  );
};

/* ==================== Wicket Dialog ==================== */
export const WicketDialog: React.FC<{
  open: boolean;
  striker: string;
  nonStriker: string;
  squadSuggestions: string[];
  onClose: () => void;
  onConfirm: (data: {
    wicketType: WicketType;
    outPlayer: string;
    fielder: string;
    nextBatter: string;
    runsOnBall: number;
  }) => void;
}> = ({ open, striker, nonStriker, squadSuggestions, onClose, onConfirm }) => {
  const [wicketType, setWicketType] = useState<WicketType>('BOWLED');
  const [outPlayer, setOutPlayer] = useState(striker);
  const [fielder, setFielder] = useState('');
  const [nextBatter, setNextBatter] = useState('');
  const [runsOnBall, setRunsOnBall] = useState(0);

  useEffect(() => {
    if (open) {
      setWicketType('BOWLED');
      setOutPlayer(striker);
      setFielder('');
      setNextBatter('');
      setRunsOnBall(0);
    }
  }, [open, striker]);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    onConfirm({
      wicketType,
      outPlayer: outPlayer || striker,
      fielder,
      nextBatter,
      runsOnBall
    });
  };

  return (
    <ModalShell
      open={open}
      title="Record Wicket"
      titleId="wicket-modal-title"
      onClose={onClose}
    >
      <form onSubmit={handleSubmit} style={{ display: 'contents' }}>
        <div className="dialog-body">
          <div className="form-grid-2">
            <div className="field">
              <label htmlFor="wicket-type">Dismissal Type</label>
              <select
                id="wicket-type"
                autoFocus
                value={wicketType}
                onChange={(e) => setWicketType(e.target.value as WicketType)}
              >
                <option value="BOWLED">Bowled</option>
                <option value="CAUGHT">Caught</option>
                <option value="LBW">LBW</option>
                <option value="RUN_OUT">Run Out</option>
                <option value="STUMPED">Stumped</option>
                <option value="HIT_WICKET">Hit Wicket</option>
                <option value="RETIRED">Retired Hurt / Out</option>
              </select>
            </div>
            <div className="field">
              <label htmlFor="wicket-out-player">Out Batter</label>
              <select
                id="wicket-out-player"
                value={outPlayer}
                onChange={(e) => setOutPlayer(e.target.value)}
              >
                <option value={striker}>{striker || 'Striker'} (Striker)</option>
                {nonStriker && (
                  <option value={nonStriker}>{nonStriker} (Non-Striker)</option>
                )}
              </select>
            </div>
          </div>

          {(wicketType === 'CAUGHT' || wicketType === 'RUN_OUT' || wicketType === 'STUMPED') && (
            <div className="field">
              <label htmlFor="wicket-fielder">Fielder / Keeper (optional)</label>
              <input
                id="wicket-fielder"
                maxLength={40}
                value={fielder}
                onChange={(e) => setFielder(e.target.value)}
              />
            </div>
          )}

          {wicketType === 'RUN_OUT' && (
            <div className="field">
              <label htmlFor="wicket-runs">Runs completed before run out</label>
              <input
                id="wicket-runs"
                type="number"
                min={0}
                max={4}
                value={runsOnBall}
                onChange={(e) => setRunsOnBall(Number(e.target.value))}
              />
            </div>
          )}

          <div className="field">
            <label htmlFor="wicket-next-batter">New Incoming Batter</label>
            <input
              id="wicket-next-batter"
              list="next-batter-list"
              maxLength={40}
              placeholder="Enter next batter name"
              value={nextBatter}
              onChange={(e) => setNextBatter(e.target.value)}
            />
            <datalist id="next-batter-list">
              {squadSuggestions.map((p) => (
                <option key={p} value={p} />
              ))}
            </datalist>
          </div>
        </div>
        <div className="dialog-foot">
          <button type="button" className="btn" onClick={onClose}>
            Cancel
          </button>
          <button type="submit" className="btn btn-danger">
            Confirm Wicket
          </button>
        </div>
      </form>
    </ModalShell>
  );
};

/* ==================== Players Dialog ==================== */
export const PlayersDialog: React.FC<{
  open: boolean;
  striker: string;
  nonStriker: string;
  bowler: string;
  batSquad: string[];
  bowlSquad: string[];
  onClose: () => void;
  onSave: (data: { striker: string; nonStriker: string; bowler: string }) => void;
}> = ({ open, striker, nonStriker, bowler, batSquad, bowlSquad, onClose, onSave }) => {
  const [s, setS] = useState(striker);
  const [ns, setNs] = useState(nonStriker);
  const [bw, setBw] = useState(bowler);

  useEffect(() => {
    if (open) {
      setS(striker);
      setNs(nonStriker);
      setBw(bowler);
    }
  }, [open, striker, nonStriker, bowler]);

  return (
    <ModalShell open={open} title="Active Crease Players" titleId="players-modal-title" onClose={onClose}>
      <form
        onSubmit={(e) => {
          e.preventDefault();
          onSave({ striker: s.trim(), nonStriker: ns.trim(), bowler: bw.trim() });
        }}
        style={{ display: 'contents' }}
      >
        <div className="dialog-body">
          <div className="field">
            <label htmlFor="pl-striker">Striker *</label>
            <input
              id="pl-striker"
              list="bat-squad-list"
              required
              autoFocus
              maxLength={40}
              value={s}
              onChange={(e) => setS(e.target.value)}
            />
          </div>
          <div className="field">
            <label htmlFor="pl-nonstriker">Non-Striker *</label>
            <input
              id="pl-nonstriker"
              list="bat-squad-list"
              required
              maxLength={40}
              value={ns}
              onChange={(e) => setNs(e.target.value)}
            />
          </div>
          <div className="field">
            <label htmlFor="pl-bowler">Current Bowler *</label>
            <input
              id="pl-bowler"
              list="bowl-squad-list"
              required
              maxLength={40}
              value={bw}
              onChange={(e) => setBw(e.target.value)}
            />
          </div>
          <datalist id="bat-squad-list">
            {batSquad.map((p) => <option key={p} value={p} />)}
          </datalist>
          <datalist id="bowl-squad-list">
            {bowlSquad.map((p) => <option key={p} value={p} />)}
          </datalist>
        </div>
        <div className="dialog-foot">
          <button type="button" className="btn" onClick={onClose}>
            Cancel
          </button>
          <button type="submit" className="btn btn-primary">
            Update Players
          </button>
        </div>
      </form>
    </ModalShell>
  );
};

/* ==================== Manual Score Adjust Dialog ==================== */
export const ManualAdjustDialog: React.FC<{
  open: boolean;
  currentRuns: number;
  currentWickets: number;
  currentBalls: number;
  onClose: () => void;
  onApply: (data: { deltaRuns: number; deltaWickets: number; deltaBalls: number }) => void;
}> = ({ open, currentRuns, currentWickets, currentBalls, onClose, onApply }) => {
  const [targetRuns, setTargetRuns] = useState(currentRuns);
  const [targetWickets, setTargetWickets] = useState(currentWickets);
  const [targetBalls, setTargetBalls] = useState(currentBalls);

  useEffect(() => {
    if (open) {
      setTargetRuns(currentRuns);
      setTargetWickets(currentWickets);
      setTargetBalls(currentBalls);
    }
  }, [open, currentRuns, currentWickets, currentBalls]);

  return (
    <ModalShell open={open} title="Manual Score Adjust" titleId="adjust-modal-title" onClose={onClose}>
      <form
        onSubmit={(e) => {
          e.preventDefault();
          onApply({
            deltaRuns: targetRuns - currentRuns,
            deltaWickets: targetWickets - currentWickets,
            deltaBalls: targetBalls - currentBalls
          });
        }}
        style={{ display: 'contents' }}
      >
        <div className="dialog-body">
          <p className="muted-note">
            Quickly set exact live score totals if you are jumping in mid-match or correcting a penalty.
          </p>
          <div className="form-grid-2">
            <div className="field">
              <label htmlFor="adj-runs">Total Runs</label>
              <input
                id="adj-runs"
                type="number"
                min={0}
                max={999}
                autoFocus
                value={targetRuns}
                onChange={(e) => setTargetRuns(Number(e.target.value))}
              />
            </div>
            <div className="field">
              <label htmlFor="adj-wickets">Wickets Lost</label>
              <input
                id="adj-wickets"
                type="number"
                min={0}
                max={10}
                value={targetWickets}
                onChange={(e) => setTargetWickets(Number(e.target.value))}
              />
            </div>
          </div>
          <div className="field">
            <label htmlFor="adj-balls">Total Legal Balls Bowled</label>
            <input
              id="adj-balls"
              type="number"
              min={0}
              max={300}
              value={targetBalls}
              onChange={(e) => setTargetBalls(Number(e.target.value))}
            />
            <span className="hint">
              Equals {Math.floor(Math.max(0, targetBalls) / 6)}.{Math.max(0, targetBalls) % 6} overs
            </span>
          </div>
        </div>
        <div className="dialog-foot">
          <button type="button" className="btn" onClick={onClose}>
            Cancel
          </button>
          <button type="submit" className="btn btn-primary">
            Apply Score Update
          </button>
        </div>
      </form>
    </ModalShell>
  );
};

/* ==================== Start 2nd Innings Dialog ==================== */
export const StartInningsDialog: React.FC<{
  open: boolean;
  chasingTeamName: string;
  target: number;
  batSquad: string[];
  bowlSquad: string[];
  onClose: () => void;
  onStart: (data: { striker: string; nonStriker: string; bowler: string }) => void;
}> = ({ open, chasingTeamName, target, batSquad, bowlSquad, onClose, onStart }) => {
  const [s, setS] = useState(batSquad[0] || '');
  const [ns, setNs] = useState(batSquad[1] || '');
  const [bw, setBw] = useState(bowlSquad[0] || '');

  useEffect(() => {
    if (open) {
      setS(batSquad[0] || '');
      setNs(batSquad[1] || '');
      setBw(bowlSquad[0] || '');
    }
  }, [open, batSquad, bowlSquad]);

  return (
    <ModalShell open={open} title={`Start 2nd Innings — ${chasingTeamName}`} titleId="inn2-modal-title" onClose={onClose}>
      <form
        onSubmit={(e) => {
          e.preventDefault();
          onStart({ striker: s, nonStriker: ns, bowler: bw });
        }}
        style={{ display: 'contents' }}
      >
        <div className="dialog-body">
          <div className="inline-banner">
            <span>
              <strong>{chasingTeamName}</strong> need <strong>{target}</strong> runs to win.
            </span>
          </div>
          <div className="field">
            <label htmlFor="inn2-striker">Opening Striker</label>
            <input id="inn2-striker" autoFocus value={s} onChange={(e) => setS(e.target.value)} placeholder="Batter 1" />
          </div>
          <div className="field">
            <label htmlFor="inn2-nonstriker">Opening Non-Striker</label>
            <input id="inn2-nonstriker" value={ns} onChange={(e) => setNs(e.target.value)} placeholder="Batter 2" />
          </div>
          <div className="field">
            <label htmlFor="inn2-bowler">Opening Bowler</label>
            <input id="inn2-bowler" value={bw} onChange={(e) => setBw(e.target.value)} placeholder="Bowler 1" />
          </div>
        </div>
        <div className="dialog-foot">
          <button type="button" className="btn" onClick={onClose}>
            Cancel
          </button>
          <button type="submit" className="btn btn-primary">
            Start Chase
          </button>
        </div>
      </form>
    </ModalShell>
  );
};

/* ==================== Add / Edit Saved Team Dialog ==================== */
export const TeamFormDialog: React.FC<{
  open: boolean;
  initialTeam?: SavedTeam | null;
  onClose: () => void;
  onSave: (data: { name: string; shortName: string; color: string; homeGround: string; players: string[] }) => void;
}> = ({ open, initialTeam, onClose, onSave }) => {
  const [name, setName] = useState('');
  const [shortName, setShortName] = useState('');
  const [color, setColor] = useState('#2563EB');
  const [homeGround, setHomeGround] = useState('');
  const [playersText, setPlayersText] = useState('');

  useEffect(() => {
    if (!open) return;
    if (initialTeam) {
      setName(initialTeam.name);
      setShortName(initialTeam.shortName);
      setColor(initialTeam.color);
      setHomeGround(initialTeam.homeGround || '');
      setPlayersText(initialTeam.players.join(', '));
    } else {
      setName('');
      setShortName('');
      setColor('#2563EB');
      setHomeGround('');
      setPlayersText('');
    }
  }, [open, initialTeam]);

  return (
    <ModalShell
      open={open}
      title={initialTeam ? 'Edit Team' : 'Add Custom Team'}
      titleId="team-modal-title"
      onClose={onClose}
    >
      <form
        onSubmit={(e) => {
          e.preventDefault();
          if (!name.trim()) return;
          onSave({
            name: name.trim(),
            shortName: shortName.trim().toUpperCase() || deriveShortName(name, 'TM'),
            color,
            homeGround: homeGround.trim(),
            players: parsePlayersList(playersText)
          });
        }}
        style={{ display: 'contents' }}
      >
        <div className="dialog-body">
          <div style={{ display: 'flex', alignItems: 'center', gap: '0.85rem' }}>
            <div
              className="team-crest"
              style={{ ['--badge-bg' as string]: color }}
              aria-hidden="true"
            >
              {(shortName || deriveShortName(name, 'TM')).slice(0, 3)}
            </div>
            <div>
              <strong>{name.trim() || 'Team Preview'}</strong>
              <div className="muted-note">{homeGround.trim() || 'Live scoreboard badge preview'}</div>
            </div>
          </div>

          <div className="form-grid-2">
            <div className="field">
              <label htmlFor="tm-name">Team Name *</label>
              <input
                id="tm-name"
                required
                autoFocus
                maxLength={60}
                placeholder="e.g. Ahmedabad Hawks"
                value={name}
                onChange={(e) => {
                  setName(e.target.value);
                  if (!initialTeam && !shortName) {
                    setShortName(deriveShortName(e.target.value, ''));
                  }
                }}
              />
            </div>
            <div className="field">
              <label htmlFor="tm-short">Short Code (2–5 chars)</label>
              <input
                id="tm-short"
                maxLength={5}
                placeholder="e.g. AHM"
                value={shortName}
                onChange={(e) => setShortName(e.target.value.toUpperCase().replace(/[^A-Z0-9]/g, ''))}
              />
            </div>
          </div>

          <div className="field">
            <label htmlFor="tm-ground">Home Ground (optional)</label>
            <input
              id="tm-ground"
              maxLength={80}
              placeholder="e.g. Narendra Modi Stadium"
              value={homeGround}
              onChange={(e) => setHomeGround(e.target.value)}
            />
          </div>

          <div className="field">
            <label>Jersey Accent Color</label>
            <div className="color-swatches">
              {TEAM_COLOR_PRESETS.map((c) => (
                <button
                  key={c.hex}
                  type="button"
                  className="swatch-btn"
                  style={{ background: c.hex }}
                  aria-label={`Color ${c.name}`}
                  aria-pressed={color.toLowerCase() === c.hex.toLowerCase()}
                  onClick={() => setColor(c.hex)}
                />
              ))}
              <input
                type="color"
                aria-label="Custom team color"
                value={color}
                onChange={(e) => setColor(e.target.value)}
                style={{ width: 34, height: 30, padding: 2, minBlockSize: 30, cursor: 'pointer' }}
              />
            </div>
          </div>

          <div className="field">
            <label htmlFor="tm-players">Squad Players (comma or newline separated)</label>
            <textarea
              id="tm-players"
              placeholder="Player 1, Player 2, Player 3..."
              value={playersText}
              onChange={(e) => setPlayersText(e.target.value)}
            />
          </div>
        </div>
        <div className="dialog-foot">
          <button type="button" className="btn" onClick={onClose}>
            Cancel
          </button>
          <button type="submit" className="btn btn-primary">
            Save Team
          </button>
        </div>
      </form>
    </ModalShell>
  );
};

/* ==================== Destructive Confirm Dialog ==================== */
export const ConfirmDialog: React.FC<{
  open: boolean;
  title: string;
  message: string;
  confirmLabel: string;
  onCancel: () => void;
  onConfirm: () => void;
}> = ({ open, title, message, confirmLabel, onCancel, onConfirm }) => (
  <ModalShell open={open} title={title} titleId="confirm-modal-title" onClose={onCancel}>
    <div className="dialog-body">
      <p style={{ margin: 0 }}>{message}</p>
    </div>
    <div className="dialog-foot">
      <button type="button" className="btn" autoFocus onClick={onCancel}>
        Cancel
      </button>
      <button type="button" className="btn btn-danger" onClick={onConfirm}>
        {confirmLabel}
      </button>
    </div>
  </ModalShell>
);
