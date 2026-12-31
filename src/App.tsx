import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { onAuthStateChanged, type User } from 'firebase/auth';
import {
  Activity,
  ClipboardList,
  ExternalLink,
  LogIn,
  LogOut,
  MessageSquareText,
  Moon,
  Plus,
  Radio,
  Search,
  Sparkles,
  Sun,
  Trash2,
  Trophy,
  Users,
  X
} from 'lucide-react';
import {
  auth,
  getStandaloneUrl,
  isEmbeddedIframe,
  normalizeLocalhostOnLoad,
  signInWithGoogle,
  signOutUser
} from './firebase';
import {
  applyBallEvent,
  buildNewMatch,
  buildSampleMatch,
  computeInnings,
  computeLiveStatusText,
  getTeamByKey,
  startSecondInnings,
  undoLastBall
} from './cricketEngine';
import {
  createMatch,
  createSavedTeam,
  recordBallUpdate,
  removeMatch,
  removeSavedTeam,
  saveMatchUpdate,
  subscribeMatchBalls,
  subscribeOwnerMatches,
  subscribeOwnerTeams,
  subscribePublicMatches,
  undoBallUpdate,
  updateSavedTeam
} from './services/firestoreService';
import type {
  ExtraType,
  MatchDoc,
  SavedTeam,
  StoredBallEvent,
  ToastMessage,
  WicketType
} from './types';
import { HeroScoreboard } from './components/HeroScoreboard';
import { LiveScorerConsole } from './components/LiveScorerConsole';
import { MatchCharts } from './components/MatchCharts';
import { ScorecardView } from './components/ScorecardView';
import { CommentaryView } from './components/CommentaryView';
import { TeamsManager } from './components/TeamsManager';
import {
  ConfirmDialog,
  ManualAdjustDialog,
  MatchFormDialog,
  PlayersDialog,
  StartInningsDialog,
  TeamFormDialog,
  WicketDialog,
  type MatchFormPayload
} from './components/Modals';

type TabKey = 'live' | 'scorecard' | 'commentary' | 'teams' | 'matches';

export function App() {
  const [user, setUser] = useState<User | null>(null);
  const [authReady, setAuthReady] = useState(false);
  const [authHint, setAuthHint] = useState<string | null>(null);
  const [showOpenInBrowser, setShowOpenInBrowser] = useState(false);

  const [publicMatches, setPublicMatches] = useState<MatchDoc[]>([]);
  const [ownerMatches, setOwnerMatches] = useState<MatchDoc[]>([]);
  const [savedTeams, setSavedTeams] = useState<SavedTeam[]>([]);
  const [activeBalls, setActiveBalls] = useState<StoredBallEvent[]>([]);
  const [loadingMatches, setLoadingMatches] = useState(true);

  const [selectedMatchId, setSelectedMatchId] = useState<string | null>(() => {
    const params = new URLSearchParams(window.location.search);
    return params.get('match');
  });
  const [activeTab, setActiveTab] = useState<TabKey>('live');
  const [theme, setTheme] = useState<'dark' | 'light'>('dark');

  const [matchQuery, setMatchQuery] = useState('');
  const [matchStatusFilter, setMatchStatusFilter] = useState<'ALL' | 'LIVE' | 'COMPLETED'>('ALL');
  const [busy, setBusy] = useState(false);

  const [toasts, setToasts] = useState<ToastMessage[]>([]);
  const [liveAnnouncement, setLiveAnnouncement] = useState('');
  const [flashEvent, setFlashEvent] = useState<{
    id: number;
    type: 'four' | 'six' | 'wicket';
    label: string;
  } | null>(null);
  const lastBallSignatureRef = useRef<string>('');

  // Modal states
  const [matchModal, setMatchModal] = useState<{
    open: boolean;
    mode: 'create' | 'edit';
    presetTeam?: SavedTeam | null;
  }>({ open: false, mode: 'create', presetTeam: null });
  const [wicketModalOpen, setWicketModalOpen] = useState(false);
  const [playersModalOpen, setPlayersModalOpen] = useState(false);
  const [adjustModalOpen, setAdjustModalOpen] = useState(false);
  const [startInn2Open, setStartInn2Open] = useState(false);
  const [teamModal, setTeamModal] = useState<{ open: boolean; editing: SavedTeam | null }>({
    open: false,
    editing: null
  });
  const [confirmModal, setConfirmModal] = useState<{
    open: boolean;
    title: string;
    message: string;
    confirmLabel: string;
    onConfirm: (() => void) | null;
  }>({ open: false, title: '', message: '', confirmLabel: 'Confirm', onConfirm: null });

  const pushToast = useCallback(
    (title: string, detail?: string, tone: ToastMessage['tone'] = 'info') => {
      const id = `${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;
      setToasts((prev) => [...prev.slice(-3), { id, title, detail, tone }]);
      setLiveAnnouncement(`${title}${detail ? ` — ${detail}` : ''}`);
      window.setTimeout(() => {
        setToasts((prev) => prev.filter((t) => t.id !== id));
      }, 4200);
    },
    []
  );

  useEffect(() => {
    normalizeLocalhostOnLoad();
    document.documentElement.dataset.theme = theme;
  }, [theme]);

  // Public live matches stream (works for all viewers)
  useEffect(() => {
    const unsub = subscribePublicMatches(
      (list) => {
        setPublicMatches(list);
        setLoadingMatches(false);
      },
      (err) => {
        setLoadingMatches(false);
        pushToast('Live feed notice', err.message.slice(0, 120), 'warning');
      }
    );
    return () => unsub();
  }, [pushToast]);

  // Auth listener + owner-scoped Firestore listeners
  useEffect(() => {
    let unsubOwnerMatches: (() => void) | null = null;
    let unsubOwnerTeams: (() => void) | null = null;

    const unsubAuth = onAuthStateChanged(auth, (u) => {
      setUser(u);
      setAuthReady(true);
      unsubOwnerMatches?.();
      unsubOwnerTeams?.();
      unsubOwnerMatches = null;
      unsubOwnerTeams = null;

      if (!u) {
        setOwnerMatches([]);
        setSavedTeams([]);
        return;
      }

      setAuthHint(null);
      setShowOpenInBrowser(false);
      unsubOwnerMatches = subscribeOwnerMatches(u.uid, setOwnerMatches);
      unsubOwnerTeams = subscribeOwnerTeams(u.uid, setSavedTeams);
    });

    return () => {
      unsubAuth();
      unsubOwnerMatches?.();
      unsubOwnerTeams?.();
    };
  }, []);

  // Merge public & owner matches without duplicates
  const allMatches = useMemo(() => {
    const map = new Map<string, MatchDoc>();
    publicMatches.forEach((m) => map.set(m.id, m));
    ownerMatches.forEach((m) => map.set(m.id, m));
    return Array.from(map.values()).sort((a, b) => (b.updatedAt || 0) - (a.updatedAt || 0));
  }, [publicMatches, ownerMatches]);

  const activeMatch = useMemo(() => {
    if (!allMatches.length) return null;
    if (selectedMatchId) {
      const found = allMatches.find((m) => m.id === selectedMatchId);
      if (found) return found;
    }
    const firstLive = allMatches.find((m) => m.status === 'LIVE');
    return firstLive || allMatches[0];
  }, [allMatches, selectedMatchId]);

  // Subscribe to the active match's balls subcollection in real time
  const activeMatchId = activeMatch?.id ?? null;
  useEffect(() => {
    setActiveBalls([]);
    if (!activeMatchId) return;
    const unsub = subscribeMatchBalls(activeMatchId, setActiveBalls);
    return () => unsub();
  }, [activeMatchId]);

  const inn1Balls = useMemo(
    () => activeBalls.filter((b) => b.innings === 1),
    [activeBalls]
  );
  const inn2Balls = useMemo(
    () => activeBalls.filter((b) => b.innings === 2),
    [activeBalls]
  );

  const inn1 = useMemo(
    () =>
      activeMatch
        ? computeInnings(activeMatch.innings1, inn1Balls, activeMatch.oversPerInnings)
        : null,
    [activeMatch, inn1Balls]
  );
  const inn2 = useMemo(
    () =>
      activeMatch
        ? computeInnings(activeMatch.innings2, inn2Balls, activeMatch.oversPerInnings)
        : null,
    [activeMatch, inn2Balls]
  );

  const isOwner = Boolean(user && activeMatch && activeMatch.ownerId === user.uid);
  const liveCount = allMatches.filter((m) => m.status === 'LIVE').length;

  const selectMatch = useCallback((id: string) => {
    setSelectedMatchId(id);
    const url = new URL(window.location.href);
    url.searchParams.set('match', id);
    window.history.replaceState({}, '', url.toString());
  }, []);

  // Update page title & detect fresh live 4/6/W flashes
  useEffect(() => {
    if (!activeMatch || !inn1 || !inn2) {
      document.title = 'CricPulse — Live Cricket Scoreboard';
      return;
    }
    const curInnKey = activeMatch.currentInnings === 1 ? 'innings1' : 'innings2';
    const curStats = activeMatch.currentInnings === 1 ? inn1 : inn2;
    const batTeam = getTeamByKey(activeMatch, activeMatch[curInnKey].battingTeam);
    document.title = `${batTeam.shortName} ${curStats.totalRuns}/${curStats.totalWickets} (${curStats.oversText}) • CricPulse`;

    const lastBall = curStats.enrichedBalls[curStats.enrichedBalls.length - 1];
    const sig = lastBall
      ? `${activeMatch.id}:${activeMatch.currentInnings}:${lastBall.index}:${lastBall.event.ts}`
      : `${activeMatch.id}:empty`;

    if (
      lastBallSignatureRef.current &&
      lastBallSignatureRef.current.startsWith(`${activeMatch.id}:`) &&
      lastBallSignatureRef.current !== sig &&
      lastBall
    ) {
      if (lastBall.category === 'wicket') {
        setFlashEvent({ id: Date.now(), type: 'wicket', label: 'WICKET!' });
        setLiveAnnouncement(`Wicket! ${lastBall.commentary}`);
      } else if (lastBall.category === 'six') {
        setFlashEvent({ id: Date.now(), type: 'six', label: 'SIX!' });
        setLiveAnnouncement(`Six runs! ${lastBall.commentary}`);
      } else if (lastBall.category === 'four') {
        setFlashEvent({ id: Date.now(), type: 'four', label: 'FOUR!' });
        setLiveAnnouncement(`Four runs! ${lastBall.commentary}`);
      } else {
        setLiveAnnouncement(lastBall.commentary);
      }
      window.setTimeout(() => setFlashEvent(null), 1450);
    }
    lastBallSignatureRef.current = sig;
  }, [activeMatch, inn1, inn2]);

  const ensureSignedIn = useCallback(async (): Promise<User | null> => {
    if (auth.currentUser) return auth.currentUser;
    const res = await signInWithGoogle();
    if (res.user) {
      pushToast('Signed in', `Welcome, ${res.user.displayName || 'Scorer'}`, 'success');
      return res.user;
    }
    if (res.errorMessage) {
      setAuthHint(res.errorMessage);
      pushToast('Sign-in notice', res.errorMessage, 'warning');
    }
    if (res.needsExternalBrowser || isEmbeddedIframe()) {
      setShowOpenInBrowser(true);
    }
    return null;
  }, [pushToast]);

  const handleSaveMatch = useCallback(
    async (updated: MatchDoc, toastTitle?: string) => {
      setBusy(true);
      try {
        await saveMatchUpdate(updated);
        if (toastTitle) pushToast(toastTitle, undefined, 'success');
      } catch (err) {
        pushToast(
          'Could not save score update',
          err instanceof Error ? err.message.slice(0, 120) : 'Try again.',
          'danger'
        );
      } finally {
        setBusy(false);
      }
    },
    [pushToast]
  );

  const handleScoreBall = useCallback(
    async (params: {
      runs: number;
      extra: ExtraType;
      extraRuns: number;
      isWicket?: boolean;
      wicketType?: WicketType;
      outPlayer?: string;
      fielder?: string;
      nextBatter?: string;
    }) => {
      if (!activeMatch || !isOwner) return;
      const innKey = activeMatch.currentInnings === 1 ? 'innings1' : 'innings2';
      const curInn = activeMatch[innKey];

      const { updatedMatch, newBall } = applyBallEvent(activeMatch, inn1Balls, inn2Balls, {
        runs: params.runs,
        extra: params.extra,
        extraRuns: params.extraRuns,
        isWicket: Boolean(params.isWicket),
        wicketType: params.wicketType || 'NONE',
        outPlayer: params.outPlayer,
        fielder: params.fielder,
        batter: curInn.striker || 'Batter 1',
        nonStriker: curInn.nonStriker || 'Batter 2',
        bowler: curInn.bowler || 'Bowler 1'
      });

      let next = updatedMatch;
      if (params.isWicket && params.nextBatter?.trim()) {
        const nextName = params.nextBatter.trim().slice(0, 45);
        const updatedInn = { ...next[innKey] };
        if (params.outPlayer === curInn.nonStriker) {
          if (updatedInn.nonStriker === curInn.nonStriker) {
            updatedInn.nonStriker = nextName;
          } else {
            updatedInn.striker = nextName;
          }
        } else {
          if (updatedInn.striker === curInn.striker) {
            updatedInn.striker = nextName;
          } else {
            updatedInn.nonStriker = nextName;
          }
        }
        next = { ...next, [innKey]: updatedInn };
      }

      const prevOvers = Math.floor(curInn.legalBalls / 6);
      const nextOvers = Math.floor(next[innKey].legalBalls / 6);

      setBusy(true);
      try {
        await recordBallUpdate(next, newBall);
        if (next.status === 'INNINGS_BREAK') {
          pushToast('Innings complete!', `Target set to ${next.target}`, 'warning');
        } else if (next.status === 'COMPLETED') {
          pushToast('Match finished!', next.resultText, 'success');
        } else if (nextOvers > prevOvers) {
          pushToast(`End of over ${nextOvers}`, 'Select the next bowler if needed.', 'info');
        }
      } catch (err) {
        pushToast(
          'Could not save ball update',
          err instanceof Error ? err.message.slice(0, 120) : 'Try again.',
          'danger'
        );
      } finally {
        setBusy(false);
      }
    },
    [activeMatch, inn1Balls, inn2Balls, isOwner, pushToast]
  );

  const handleUndo = useCallback(async () => {
    if (!activeMatch || !isOwner) return;
    const { updatedMatch, removedBall } = undoLastBall(activeMatch, inn1Balls, inn2Balls);
    if (!removedBall) return;
    setBusy(true);
    try {
      await undoBallUpdate(updatedMatch, removedBall);
      pushToast('Last ball undone', undefined, 'success');
    } catch (err) {
      pushToast(
        'Could not undo ball',
        err instanceof Error ? err.message.slice(0, 120) : 'Try again.',
        'danger'
      );
    } finally {
      setBusy(false);
    }
  }, [activeMatch, inn1Balls, inn2Balls, isOwner, pushToast]);

  const handleSwapStrike = useCallback(async () => {
    if (!activeMatch || !isOwner) return;
    const innKey = activeMatch.currentInnings === 1 ? 'innings1' : 'innings2';
    const cur = activeMatch[innKey];
    const next: MatchDoc = {
      ...activeMatch,
      [innKey]: {
        ...cur,
        striker: cur.nonStriker,
        nonStriker: cur.striker
      }
    };
    await handleSaveMatch(next, 'Strike swapped');
  }, [activeMatch, isOwner, handleSaveMatch]);

  // Laptop scorer keyboard shortcuts
  useEffect(() => {
    if (!isOwner || !activeMatch || activeMatch.status !== 'LIVE') return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.metaKey || e.ctrlKey || e.altKey) return;
      const target = e.target as HTMLElement | null;
      if (
        target &&
        (target.tagName === 'INPUT' ||
          target.tagName === 'TEXTAREA' ||
          target.tagName === 'SELECT' ||
          target.isContentEditable ||
          target.closest('dialog'))
      ) {
        return;
      }
      if (['0', '1', '2', '3', '4', '6'].includes(e.key)) {
        e.preventDefault();
        void handleScoreBall({ runs: Number(e.key), extra: 'NONE', extraRuns: 0 });
      } else if (e.key.toLowerCase() === 'w') {
        e.preventDefault();
        setWicketModalOpen(true);
      } else if (e.key.toLowerCase() === 'u') {
        e.preventDefault();
        void handleUndo();
      } else if (e.key.toLowerCase() === 's') {
        e.preventDefault();
        void handleSwapStrike();
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [isOwner, activeMatch, handleScoreBall, handleUndo, handleSwapStrike]);

  const handleLoadSample = async () => {
    const signedIn = await ensureSignedIn();
    if (!signedIn) return;
    setBusy(true);
    try {
      const sample = buildSampleMatch(signedIn.uid, signedIn.displayName || 'Match Scorer');
      const id = await createMatch(sample.match, sample.balls);
      selectMatch(id);
      setActiveTab('live');
      pushToast('Sample live match loaded!', 'Tap the scorer buttons to test live updates.', 'success');
    } catch (err) {
      pushToast('Could not create sample match', err instanceof Error ? err.message.slice(0, 120) : '', 'danger');
    } finally {
      setBusy(false);
    }
  };

  const handleOpenCreateMatch = async (presetTeam?: SavedTeam | null) => {
    const signedIn = await ensureSignedIn();
    if (!signedIn) return;
    setMatchModal({ open: true, mode: 'create', presetTeam: presetTeam || null });
  };

  const handleMatchFormSubmit = async (payload: MatchFormPayload) => {
    const signedIn = await ensureSignedIn();
    if (!signedIn) return;

    setBusy(true);
    try {
      if (matchModal.mode === 'create') {
        const draft = buildNewMatch({
          ownerId: signedIn.uid,
          ownerName: signedIn.displayName || 'Match Scorer',
          ...payload
        });
        const id = await createMatch(draft, []);
        setMatchModal({ open: false, mode: 'create', presetTeam: null });
        selectMatch(id);
        setActiveTab('live');
        pushToast('Live match launched!', draft.title, 'success');
      } else if (activeMatch) {
        const updated: MatchDoc = {
          ...activeMatch,
          title: `${payload.teamA.name} vs ${payload.teamB.name}`.slice(0, 130),
          tournament: payload.tournament.trim().slice(0, 80) || activeMatch.tournament,
          venue: payload.venue.trim().slice(0, 100) || activeMatch.venue,
          format: payload.format,
          oversPerInnings: Math.min(50, Math.max(1, Math.round(payload.oversPerInnings))),
          wicketsPerInnings: Math.min(10, Math.max(1, Math.round(payload.wicketsPerInnings))),
          isPublic: payload.isPublic,
          teamA: payload.teamA,
          teamB: payload.teamB
        };
        const i1 = computeInnings(updated.innings1, inn1Balls, updated.oversPerInnings);
        const i2 = computeInnings(updated.innings2, inn2Balls, updated.oversPerInnings);
        updated.resultText = computeLiveStatusText(updated, i1, i2).slice(0, 180);
        await saveMatchUpdate(updated);
        setMatchModal({ open: false, mode: 'create', presetTeam: null });
        pushToast('Teams & match updated', updated.title, 'success');
      }
    } catch (err) {
      pushToast('Save failed', err instanceof Error ? err.message.slice(0, 120) : '', 'danger');
    } finally {
      setBusy(false);
    }
  };

  const handleTeamSave = async (data: {
    name: string;
    shortName: string;
    color: string;
    homeGround: string;
    players: string[];
  }) => {
    const signedIn = await ensureSignedIn();
    if (!signedIn) return;
    setBusy(true);
    try {
      const now = Date.now();
      if (teamModal.editing) {
        await updateSavedTeam({
          ...teamModal.editing,
          ...data,
          updatedAt: now
        });
        pushToast('Team updated', data.name, 'success');
      } else {
        await createSavedTeam({
          ownerId: signedIn.uid,
          ...data,
          createdAt: now,
          updatedAt: now
        });
        pushToast('Team saved', `${data.name} (${data.shortName})`, 'success');
      }
      setTeamModal({ open: false, editing: null });
    } catch (err) {
      pushToast('Could not save team', err instanceof Error ? err.message.slice(0, 120) : '', 'danger');
    } finally {
      setBusy(false);
    }
  };

  const handleShareLink = async () => {
    if (!activeMatch) return;
    const url = new URL(window.location.href);
    url.searchParams.set('match', activeMatch.id);
    const shareStr = url.toString();
    try {
      await navigator.clipboard.writeText(shareStr);
      pushToast('Live link copied!', 'Share it with viewers to watch scores update in real time.', 'success');
    } catch {
      pushToast('Share URL ready', shareStr, 'info');
    }
  };

  const filteredMatchesList = useMemo(() => {
    const q = matchQuery.trim().toLowerCase();
    return allMatches.filter((m) => {
      if (matchStatusFilter === 'LIVE' && m.status !== 'LIVE' && m.status !== 'INNINGS_BREAK') return false;
      if (matchStatusFilter === 'COMPLETED' && m.status !== 'COMPLETED') return false;
      if (!q) return true;
      return (
        m.title.toLowerCase().includes(q) ||
        m.tournament.toLowerCase().includes(q) ||
        m.venue.toLowerCase().includes(q) ||
        m.teamA.shortName.toLowerCase().includes(q) ||
        m.teamB.shortName.toLowerCase().includes(q)
      );
    });
  }, [allMatches, matchQuery, matchStatusFilter]);

  const activeInnKey = activeMatch?.currentInnings === 2 ? 'innings2' : 'innings1';
  const activeInnData = activeMatch ? activeMatch[activeInnKey] : null;
  const activeInnBalls = activeMatch?.currentInnings === 2 ? inn2Balls : inn1Balls;
  const activeBatTeam = activeMatch && activeInnData ? getTeamByKey(activeMatch, activeInnData.battingTeam) : null;
  const activeBowlTeam = activeMatch && activeInnData ? getTeamByKey(activeMatch, activeInnData.bowlingTeam) : null;
  const chasingTeam = activeMatch ? getTeamByKey(activeMatch, activeMatch.innings2.battingTeam) : null;
  const bowlingInn2Team = activeMatch ? getTeamByKey(activeMatch, activeMatch.innings2.bowlingTeam) : null;

  return (
    <div className="app-shell">
      <a href="#main-scoreboard" className="skip-link visually-hidden">
        Skip to live scoreboard
      </a>

      <div className="visually-hidden" aria-live="polite" aria-atomic="true">
        {liveAnnouncement}
      </div>

      <header className="site-header">
        <div className="header-inner">
          <button
            type="button"
            className="brand"
            onClick={() => setActiveTab('live')}
            aria-label="CricPulse Live Cricket Home"
          >
            <span className="brand-mark" aria-hidden="true">
              <svg viewBox="0 0 32 32" width="22" height="22">
                <circle cx="16" cy="16" r="10" fill="#ef4444" />
                <path
                  d="M11 9 C15.5 13, 15.5 19, 11 23 M21 9 C16.5 13, 16.5 19, 21 23"
                  stroke="#fef3c7"
                  strokeWidth="1.8"
                  fill="none"
                  strokeDasharray="2.2 2.2"
                  strokeLinecap="round"
                />
              </svg>
            </span>
            <span className="brand-text">
              <span className="brand-title">CricPulse</span>
              <span className="brand-sub">Live Broadcast Desk</span>
            </span>
          </button>

          <div className="header-actions">
            {liveCount > 0 && (
              <span className="live-pill">
                <span className="live-dot" aria-hidden="true" />
                {liveCount} Live
              </span>
            )}

            <button
              type="button"
              className="btn btn-sm"
              onClick={() => setActiveTab('teams')}
            >
              <Users size={15} aria-hidden="true" />
              Teams
            </button>

            <button
              type="button"
              className="btn btn-primary btn-sm"
              onClick={() => void handleOpenCreateMatch(null)}
            >
              <Plus size={15} aria-hidden="true" />
              New Match
            </button>

            <button
              type="button"
              className="btn btn-icon btn-sm"
              onClick={() => setTheme((t) => (t === 'dark' ? 'light' : 'dark'))}
              aria-label={`Switch to ${theme === 'dark' ? 'light stadium' : 'dark broadcast'} theme`}
              title={`Switch to ${theme === 'dark' ? 'light' : 'dark'} theme`}
            >
              {theme === 'dark' ? <Sun size={16} aria-hidden="true" /> : <Moon size={16} aria-hidden="true" />}
            </button>

            {authReady && user ? (
              <div style={{ display: 'flex', alignItems: 'center', gap: '0.4rem' }}>
                <span className="user-chip" title="Signed in scorer">
                  {user.photoURL ? (
                    <img className="user-avatar" src={user.photoURL} alt="" referrerPolicy="no-referrer" />
                  ) : (
                    <span className="user-avatar" aria-hidden="true">
                      {(user.displayName || 'S').slice(0, 1).toUpperCase()}
                    </span>
                  )}
                  <span style={{ maxWidth: 110, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                    {user.displayName?.split(' ')[0] || 'Scorer'}
                  </span>
                </span>
                <button
                  type="button"
                  className="btn btn-icon btn-sm btn-ghost"
                  onClick={() => {
                    void signOutUser();
                    pushToast('Signed out', 'You can continue watching all live scores.', 'info');
                  }}
                  aria-label="Sign out"
                >
                  <LogOut size={16} aria-hidden="true" />
                </button>
              </div>
            ) : (
              <button
                type="button"
                className="btn btn-sm btn-accent"
                onClick={() => void ensureSignedIn()}
              >
                <LogIn size={15} aria-hidden="true" />
                Sign In
              </button>
            )}
          </div>
        </div>
      </header>

      <main id="main-scoreboard" className="main-content" tabIndex={-1}>
        {(authHint || showOpenInBrowser) && !user && (
          <div className="inline-banner warning" role="alert">
            <span>{authHint || 'Popup sign-in can be blocked inside embedded previews.'}</span>
            <a
              href={getStandaloneUrl()}
              target="_blank"
              rel="noopener noreferrer"
              className="btn btn-sm"
            >
              <ExternalLink size={14} aria-hidden="true" />
              Open in Browser to Sign In
            </a>
          </div>
        )}

        {allMatches.length > 0 && (
          <nav aria-label="Live and recent matches" className="ticker-strip">
            {allMatches.map((m) => {
              const t1 = getTeamByKey(m, m.innings1.battingTeam);
              const t2 = getTeamByKey(m, m.innings2.battingTeam);
              const active = activeMatch?.id === m.id;
              return (
                <button
                  key={m.id}
                  type="button"
                  className="ticker-card"
                  aria-pressed={active}
                  onClick={() => {
                    selectMatch(m.id);
                    if (activeTab === 'teams' || activeTab === 'matches') setActiveTab('live');
                  }}
                >
                  <div className="ticker-top">
                    <span className="ticker-tourney">{m.tournament}</span>
                    {m.status === 'LIVE' ? (
                      <span style={{ color: '#f87171' }}>● LIVE</span>
                    ) : m.status === 'INNINGS_BREAK' ? (
                      <span style={{ color: 'var(--gold)' }}>BREAK</span>
                    ) : (
                      <span>FINAL</span>
                    )}
                  </div>
                  <div className="ticker-row">
                    <span className="ticker-team">
                      <span className="ticker-team-dot" style={{ background: t1.color }} />
                      {t1.shortName}
                    </span>
                    <span className="ticker-score tabular">
                      {m.innings1.runs}/{m.innings1.wickets}{' '}
                      <span style={{ fontSize: '0.78rem', color: 'var(--muted)' }}>
                        ({Math.floor(m.innings1.legalBalls / 6)}.{m.innings1.legalBalls % 6})
                      </span>
                    </span>
                  </div>
                  <div className="ticker-row">
                    <span className="ticker-team">
                      <span className="ticker-team-dot" style={{ background: t2.color }} />
                      {t2.shortName}
                    </span>
                    <span className="ticker-score tabular">
                      {m.currentInnings === 2 ? (
                        <>
                          {m.innings2.runs}/{m.innings2.wickets}{' '}
                          <span style={{ fontSize: '0.78rem', color: 'var(--muted)' }}>
                            ({Math.floor(m.innings2.legalBalls / 6)}.{m.innings2.legalBalls % 6})
                          </span>
                        </>
                      ) : (
                        <span style={{ fontSize: '0.8rem', color: 'var(--muted)' }}>—</span>
                      )}
                    </span>
                  </div>
                  <div className="ticker-foot">{m.resultText}</div>
                </button>
              );
            })}
          </nav>
        )}

        {loadingMatches ? (
          <div className="panel-card" aria-busy="true">
            <p className="muted-note">Loading live cricket scoreboards...</p>
          </div>
        ) : !activeMatch || !inn1 || !inn2 ? (
          <section className="empty-hero">
            <span className="live-pill">
              <span className="live-dot" aria-hidden="true" />
              Real-Time Scoreboard Ready
            </span>
            <h1>Broadcast Your Live Cricket Match</h1>
            <p>
              Add custom team names, jersey colors, and squads. Share one link so everyone watches ball-by-ball live scores, run-rate charts, and full scorecards update in real time.
            </p>
            <div className="empty-actions">
              <button
                type="button"
                className="btn btn-primary"
                disabled={busy}
                onClick={() => void handleOpenCreateMatch(null)}
              >
                <Plus size={18} aria-hidden="true" />
                Start Your First Match
              </button>
              <button
                type="button"
                className="btn btn-accent"
                disabled={busy}
                onClick={() => void handleLoadSample()}
              >
                <Sparkles size={18} aria-hidden="true" />
                Load Sample T20 Thriller
              </button>
            </div>
            <div style={{ width: '100%', maxWidth: 960, marginTop: '1.25rem', textAlign: 'left' }}>
              <TeamsManager
                teams={savedTeams}
                isSignedIn={Boolean(user)}
                onAddTeam={() => setTeamModal({ open: true, editing: null })}
                onEditTeam={(t) => setTeamModal({ open: true, editing: t })}
                onDeleteTeam={(t) =>
                  setConfirmModal({
                    open: true,
                    title: 'Delete Team?',
                    message: `Remove "${t.name}" from your saved teams library? Existing matches keep their team names.`,
                    confirmLabel: 'Delete Team',
                    onConfirm: async () => {
                      setConfirmModal((c) => ({ ...c, open: false }));
                      await removeSavedTeam(t.id);
                      pushToast('Team deleted', t.name, 'info');
                    }
                  })
                }
                onQuickMatch={(t) => void handleOpenCreateMatch(t)}
                onSignIn={() => void ensureSignedIn()}
              />
            </div>
          </section>
        ) : (
          <>
            <HeroScoreboard
              match={activeMatch}
              inn1={inn1}
              inn2={inn2}
              isOwner={isOwner}
              flashEvent={flashEvent}
              onShare={() => void handleShareLink()}
              onEditMatch={() => setMatchModal({ open: true, mode: 'edit', presetTeam: null })}
              onEditPlayers={() => setPlayersModalOpen(true)}
            />

            <LiveScorerConsole
              match={activeMatch}
              isOwner={isOwner}
              isSignedIn={Boolean(user)}
              busy={busy}
              canUndo={activeInnBalls.length > 0}
              onScoreBall={(p) => void handleScoreBall(p)}
              onOpenWicket={() => setWicketModalOpen(true)}
              onUndo={() => void handleUndo()}
              onSwapStrike={() => void handleSwapStrike()}
              onOpenPlayers={() => setPlayersModalOpen(true)}
              onOpenAdjust={() => setAdjustModalOpen(true)}
              onStartInnings2={() => {
                if (activeMatch.currentInnings === 1) {
                  setStartInn2Open(true);
                }
              }}
              onFinishMatch={() =>
                setConfirmModal({
                  open: true,
                  title: 'End Match as Final?',
                  message: `Mark "${activeMatch.title}" as completed? You can reopen live scoring later if needed.`,
                  confirmLabel: 'End Match',
                  onConfirm: () => {
                    setConfirmModal((c) => ({ ...c, open: false }));
                    const next: MatchDoc = { ...activeMatch, status: 'COMPLETED' };
                    next.resultText = computeLiveStatusText(next, inn1, inn2).slice(0, 180);
                    void handleSaveMatch(next, 'Match marked Final');
                  }
                })
              }
              onReopenMatch={() => {
                const next: MatchDoc = { ...activeMatch, status: 'LIVE' };
                next.resultText = computeLiveStatusText(next, inn1, inn2).slice(0, 180);
                void handleSaveMatch(next, 'Live scoring reopened');
              }}
              onSignInPrompt={() => void ensureSignedIn()}
              onCreateOwnMatch={() => void handleOpenCreateMatch(null)}
            />

            <div className="tabs-container">
              <div role="tablist" aria-label="Match views" className="tablist-bar">
                {(
                  [
                    { id: 'live', label: 'Charts & Feed', icon: Activity },
                    { id: 'scorecard', label: 'Scorecard', icon: ClipboardList },
                    { id: 'commentary', label: 'Commentary', icon: MessageSquareText },
                    { id: 'teams', label: `My Teams (${savedTeams.length})`, icon: Users },
                    { id: 'matches', label: `All Matches (${allMatches.length})`, icon: Trophy }
                  ] as const
                ).map(({ id, label, icon: Icon }) => (
                  <button
                    key={id}
                    type="button"
                    role="tab"
                    id={`tab-${id}`}
                    className="tab-btn"
                    aria-selected={activeTab === id}
                    onClick={() => setActiveTab(id)}
                  >
                    <Icon size={16} aria-hidden="true" />
                    {label}
                  </button>
                ))}
              </div>

              <div role="tabpanel" aria-labelledby="tab-live" hidden={activeTab !== 'live'}>
                <div style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
                  <MatchCharts match={activeMatch} inn1={inn1} inn2={inn2} />
                  <CommentaryView match={activeMatch} inn1={inn1} inn2={inn2} compact />
                </div>
              </div>

              <div role="tabpanel" aria-labelledby="tab-scorecard" hidden={activeTab !== 'scorecard'}>
                <ScorecardView match={activeMatch} inn1={inn1} inn2={inn2} />
              </div>

              <div role="tabpanel" aria-labelledby="tab-commentary" hidden={activeTab !== 'commentary'}>
                <CommentaryView match={activeMatch} inn1={inn1} inn2={inn2} />
              </div>

              <div role="tabpanel" aria-labelledby="tab-teams" hidden={activeTab !== 'teams'}>
                <TeamsManager
                  teams={savedTeams}
                  isSignedIn={Boolean(user)}
                  onAddTeam={() => setTeamModal({ open: true, editing: null })}
                  onEditTeam={(t) => setTeamModal({ open: true, editing: t })}
                  onDeleteTeam={(t) =>
                    setConfirmModal({
                      open: true,
                      title: 'Delete Team?',
                      message: `Remove "${t.name}" from your saved teams library?`,
                      confirmLabel: 'Delete Team',
                      onConfirm: async () => {
                        setConfirmModal((c) => ({ ...c, open: false }));
                        await removeSavedTeam(t.id);
                        pushToast('Team deleted', t.name, 'info');
                      }
                    })
                  }
                  onQuickMatch={(t) => void handleOpenCreateMatch(t)}
                  onSignIn={() => void ensureSignedIn()}
                />
              </div>

              <div role="tabpanel" aria-labelledby="tab-matches" hidden={activeTab !== 'matches'}>
                <div className="panel-card">
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.75rem', flexWrap: 'wrap' }}>
                    <h2 className="section-heading">All Live & Recent Matches</h2>
                    <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap' }}>
                      <button
                        type="button"
                        className="btn btn-sm"
                        disabled={busy}
                        onClick={() => void handleLoadSample()}
                      >
                        <Sparkles size={14} aria-hidden="true" />
                        Load Sample Match
                      </button>
                      <button
                        type="button"
                        className="btn btn-primary btn-sm"
                        onClick={() => void handleOpenCreateMatch(null)}
                      >
                        <Plus size={14} aria-hidden="true" />
                        New Match
                      </button>
                    </div>
                  </div>

                  <search style={{ display: 'flex', gap: '0.75rem', alignItems: 'center', flexWrap: 'wrap' }}>
                    <div className="field" style={{ flex: '1 1 240px' }}>
                      <label htmlFor="match-search" className="visually-hidden">
                        Search matches by team, tournament, or venue
                      </label>
                      <div style={{ position: 'relative' }}>
                        <input
                          id="match-search"
                          type="search"
                          placeholder="Search teams, tournament, or ground..."
                          value={matchQuery}
                          onChange={(e) => setMatchQuery(e.target.value)}
                          style={{ paddingInlineStart: '2.2rem' }}
                        />
                        <Search
                          size={16}
                          aria-hidden="true"
                          style={{ position: 'absolute', left: '0.75rem', top: '50%', transform: 'translateY(-50%)', color: 'var(--muted)' }}
                        />
                      </div>
                    </div>

                    <div className="commentary-filters" role="group" aria-label="Filter matches by status">
                      {(['ALL', 'LIVE', 'COMPLETED'] as const).map((s) => (
                        <button
                          key={s}
                          type="button"
                          className="filter-pill"
                          aria-pressed={matchStatusFilter === s}
                          onClick={() => setMatchStatusFilter(s)}
                        >
                          {s === 'ALL' ? 'All' : s === 'LIVE' ? 'Live' : 'Final'}
                        </button>
                      ))}
                    </div>
                  </search>

                  <div className="cards-grid">
                    {filteredMatchesList.map((m) => {
                      const t1 = getTeamByKey(m, m.innings1.battingTeam);
                      const t2 = getTeamByKey(m, m.innings2.battingTeam);
                      const mine = Boolean(user && m.ownerId === user.uid);
                      return (
                        <article key={m.id} className="entity-card">
                          <div className="entity-card-head">
                            <span className="muted-note" style={{ fontWeight: 700, textTransform: 'uppercase', fontSize: '0.72rem' }}>
                              {m.tournament}
                            </span>
                            {m.status === 'LIVE' ? (
                              <span className="live-pill">
                                <span className="live-dot" aria-hidden="true" />
                                Live
                              </span>
                            ) : m.status === 'COMPLETED' ? (
                              <span className="status-pill completed">Final</span>
                            ) : (
                              <span className="status-pill break">Break</span>
                            )}
                          </div>

                          <div className="ticker-row">
                            <span className="ticker-team">
                              <span className="ticker-team-dot" style={{ background: t1.color }} />
                              {t1.name}
                            </span>
                            <span className="ticker-score tabular">
                              {m.innings1.runs}/{m.innings1.wickets}
                            </span>
                          </div>
                          <div className="ticker-row">
                            <span className="ticker-team">
                              <span className="ticker-team-dot" style={{ background: t2.color }} />
                              {t2.name}
                            </span>
                            <span className="ticker-score tabular">
                              {m.currentInnings === 2 ? `${m.innings2.runs}/${m.innings2.wickets}` : '—'}
                            </span>
                          </div>

                          <p className="muted-note">{m.resultText}</p>

                          <div style={{ display: 'flex', gap: '0.45rem', marginTop: 'auto' }}>
                            <button
                              type="button"
                              className="btn btn-sm btn-primary"
                              style={{ flex: 1 }}
                              onClick={() => {
                                selectMatch(m.id);
                                setActiveTab('live');
                              }}
                            >
                              <Radio size={14} aria-hidden="true" />
                              {activeMatch.id === m.id ? 'Viewing Now' : 'Open Scoreboard'}
                            </button>
                            {mine && (
                              <button
                                type="button"
                                className="btn btn-icon btn-sm btn-danger"
                                aria-label={`Delete ${m.title}`}
                                onClick={() =>
                                  setConfirmModal({
                                    open: true,
                                    title: 'Delete Match?',
                                    message: `Permanently remove "${m.title}" and its scorecard?`,
                                    confirmLabel: 'Delete Match',
                                    onConfirm: async () => {
                                      setConfirmModal((c) => ({ ...c, open: false }));
                                      await removeMatch(m.id);
                                      if (selectedMatchId === m.id) setSelectedMatchId(null);
                                      pushToast('Match deleted', m.title, 'info');
                                    }
                                  })
                                }
                              >
                                <Trash2 size={14} aria-hidden="true" />
                              </button>
                            )}
                          </div>
                        </article>
                      );
                    })}
                  </div>
                </div>
              </div>
            </div>
          </>
        )}
      </main>

      <footer className="site-footer">
        CricPulse Live Cricket Scoreboard — Real-time scoring, custom team rosters, and broadcast match analytics.
      </footer>

      {toasts.length > 0 && (
        <div role="region" aria-label="Notifications" className="toast-region">
          {toasts.map((t) => (
            <div key={t.id} className={`toast-item ${t.tone}`}>
              <div>
                <strong style={{ fontSize: '0.88rem' }}>{t.title}</strong>
                {t.detail && (
                  <div style={{ fontSize: '0.79rem', color: 'var(--muted)', marginTop: 2 }}>
                    {t.detail}
                  </div>
                )}
              </div>
              <button
                type="button"
                className="btn btn-icon btn-ghost btn-sm"
                style={{ inlineSize: 28, minBlockSize: 28 }}
                aria-label="Close notification"
                onClick={() => setToasts((prev) => prev.filter((item) => item.id !== t.id))}
              >
                <X size={14} aria-hidden="true" />
              </button>
            </div>
          ))}
        </div>
      )}

      <MatchFormDialog
        open={matchModal.open}
        mode={matchModal.mode}
        initialMatch={activeMatch}
        presetTeamA={matchModal.presetTeam}
        savedTeams={savedTeams}
        onClose={() => setMatchModal({ open: false, mode: 'create', presetTeam: null })}
        onSubmit={(payload) => void handleMatchFormSubmit(payload)}
      />

      {activeMatch && activeInnData && (
        <>
          <WicketDialog
            open={wicketModalOpen}
            striker={activeInnData.striker}
            nonStriker={activeInnData.nonStriker}
            squadSuggestions={activeBatTeam?.players || []}
            onClose={() => setWicketModalOpen(false)}
            onConfirm={(data) => {
              setWicketModalOpen(false);
              void handleScoreBall({
                runs: data.runsOnBall,
                extra: 'NONE',
                extraRuns: 0,
                isWicket: true,
                wicketType: data.wicketType,
                outPlayer: data.outPlayer,
                fielder: data.fielder,
                nextBatter: data.nextBatter
              });
            }}
          />

          <PlayersDialog
            open={playersModalOpen}
            striker={activeInnData.striker}
            nonStriker={activeInnData.nonStriker}
            bowler={activeInnData.bowler}
            batSquad={activeBatTeam?.players || []}
            bowlSquad={activeBowlTeam?.players || []}
            onClose={() => setPlayersModalOpen(false)}
            onSave={(data) => {
              setPlayersModalOpen(false);
              const next: MatchDoc = {
                ...activeMatch,
                [activeInnKey]: {
                  ...activeInnData,
                  striker: data.striker,
                  nonStriker: data.nonStriker,
                  bowler: data.bowler
                }
              };
              void handleSaveMatch(next, 'Active players updated');
            }}
          />

          <ManualAdjustDialog
            open={adjustModalOpen}
            currentRuns={activeInnData.runs}
            currentWickets={activeInnData.wickets}
            currentBalls={activeInnData.legalBalls}
            onClose={() => setAdjustModalOpen(false)}
            onApply={({ deltaRuns, deltaWickets, deltaBalls }) => {
              setAdjustModalOpen(false);
              const updatedInn = {
                ...activeInnData,
                manualRuns: Math.max(-500, Math.min(500, (activeInnData.manualRuns || 0) + deltaRuns)),
                manualWickets: Math.max(-10, Math.min(10, (activeInnData.manualWickets || 0) + deltaWickets)),
                manualLegalBalls: Math.max(-350, Math.min(350, (activeInnData.manualLegalBalls || 0) + deltaBalls))
              };
              const comp = computeInnings(
                updatedInn,
                activeInnBalls,
                activeMatch.oversPerInnings
              );
              updatedInn.runs = Math.min(999, comp.totalRuns);
              updatedInn.wickets = Math.min(10, comp.totalWickets);
              updatedInn.legalBalls = Math.min(350, comp.legalBalls);
              const next: MatchDoc = {
                ...activeMatch,
                [activeInnKey]: updatedInn
              };
              const i1 = computeInnings(
                next.innings1,
                activeMatch.currentInnings === 1 ? activeInnBalls : inn1Balls,
                next.oversPerInnings
              );
              const i2 = computeInnings(
                next.innings2,
                activeMatch.currentInnings === 2 ? activeInnBalls : inn2Balls,
                next.oversPerInnings
              );
              next.resultText = computeLiveStatusText(next, i1, i2).slice(0, 180);
              void handleSaveMatch(next, 'Score adjusted');
            }}
          />

          <StartInningsDialog
            open={startInn2Open}
            chasingTeamName={chasingTeam?.name || 'Team 2'}
            target={(inn1?.totalRuns || 0) + 1}
            batSquad={chasingTeam?.players || []}
            bowlSquad={bowlingInn2Team?.players || []}
            onClose={() => setStartInn2Open(false)}
            onStart={(data) => {
              setStartInn2Open(false);
              const next = startSecondInnings(
                activeMatch,
                inn1Balls,
                data.striker,
                data.nonStriker,
                data.bowler
              );
              void handleSaveMatch(next, '2nd innings underway!');
            }}
          />
        </>
      )}

      <TeamFormDialog
        open={teamModal.open}
        initialTeam={teamModal.editing}
        onClose={() => setTeamModal({ open: false, editing: null })}
        onSave={(data) => void handleTeamSave(data)}
      />

      <ConfirmDialog
        open={confirmModal.open}
        title={confirmModal.title}
        message={confirmModal.message}
        confirmLabel={confirmModal.confirmLabel}
        onCancel={() => setConfirmModal((c) => ({ ...c, open: false }))}
        onConfirm={() => confirmModal.onConfirm?.()}
      />
    </div>
  );
}
export default App;
