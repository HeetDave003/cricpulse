import {
  addDoc,
  collection,
  deleteDoc,
  doc,
  getDocs,
  limit,
  onSnapshot,
  query,
  updateDoc,
  where,
  writeBatch,
  type Unsubscribe
} from 'firebase/firestore';
import { db, handleFirestoreError, OperationType } from '../firebase';
import type { MatchDoc, SavedTeam, StoredBallEvent } from '../types';

const MATCHES_COL = 'matches';
const TEAMS_COL = 'teams';
const BALLS_SUBCOL = 'balls';

function sortByUpdatedDesc<T extends { updatedAt: number }>(items: T[]): T[] {
  return [...items].sort((a, b) => (b.updatedAt || 0) - (a.updatedAt || 0));
}

function mapMatchDoc(id: string, data: Record<string, unknown>): MatchDoc {
  return {
    ...(data as Omit<MatchDoc, 'id'>),
    id
  };
}

function mapTeamDoc(id: string, data: Record<string, unknown>): SavedTeam {
  return {
    ...(data as Omit<SavedTeam, 'id'>),
    id
  };
}

function serializeBall(ball: StoredBallEvent): Record<string, unknown> {
  return {
    innings: ball.innings,
    seq: ball.seq,
    runs: ball.runs,
    extra: ball.extra,
    extraRuns: ball.extraRuns,
    isWicket: ball.isWicket,
    wicketType: ball.wicketType,
    batter: ball.batter,
    nonStriker: ball.nonStriker,
    bowler: ball.bowler,
    ts: ball.ts,
    ...(ball.outPlayer ? { outPlayer: ball.outPlayer } : {}),
    ...(ball.fielder ? { fielder: ball.fielder } : {}),
    ...(ball.note ? { note: ball.note } : {})
  };
}

function makeBallDocId(ball: StoredBallEvent): string {
  const padded = String(ball.seq).padStart(4, '0');
  return `i${ball.innings}_${padded}`;
}

/** Public live matches listener — works for unauthenticated viewers. */
export function subscribePublicMatches(
  onData: (matches: MatchDoc[]) => void,
  onError?: (err: Error) => void
): Unsubscribe {
  const q = query(
    collection(db, MATCHES_COL),
    where('isPublic', '==', true),
    limit(40)
  );
  return onSnapshot(
    q,
    (snapshot) => {
      const items = snapshot.docs.map((d) => mapMatchDoc(d.id, d.data()));
      onData(sortByUpdatedDesc(items));
    },
    (err) => {
      try {
        handleFirestoreError(err, OperationType.LIST, MATCHES_COL);
      } catch (wrapped) {
        onError?.(wrapped instanceof Error ? wrapped : new Error(String(wrapped)));
      }
    }
  );
}

/** Authenticated owner matches listener (includes private/unlisted matches). */
export function subscribeOwnerMatches(
  ownerId: string,
  onData: (matches: MatchDoc[]) => void,
  onError?: (err: Error) => void
): Unsubscribe {
  const q = query(
    collection(db, MATCHES_COL),
    where('ownerId', '==', ownerId),
    limit(40)
  );
  return onSnapshot(
    q,
    (snapshot) => {
      const items = snapshot.docs.map((d) => mapMatchDoc(d.id, d.data()));
      onData(sortByUpdatedDesc(items));
    },
    (err) => {
      try {
        handleFirestoreError(err, OperationType.LIST, MATCHES_COL);
      } catch (wrapped) {
        onError?.(wrapped instanceof Error ? wrapped : new Error(String(wrapped)));
      }
    }
  );
}

/** Real-time ball-by-ball subcollection listener for the active match. */
export function subscribeMatchBalls(
  matchId: string,
  onData: (balls: StoredBallEvent[]) => void,
  onError?: (err: Error) => void
): Unsubscribe {
  const q = query(collection(db, MATCHES_COL, matchId, BALLS_SUBCOL), limit(900));
  return onSnapshot(
    q,
    (snapshot) => {
      const items: StoredBallEvent[] = snapshot.docs.map((d) => ({
        ...(d.data() as StoredBallEvent),
        id: d.id
      }));
      items.sort((a, b) => a.innings - b.innings || a.seq - b.seq);
      onData(items);
    },
    (err) => {
      try {
        handleFirestoreError(err, OperationType.LIST, `${MATCHES_COL}/${matchId}/${BALLS_SUBCOL}`);
      } catch (wrapped) {
        onError?.(wrapped instanceof Error ? wrapped : new Error(String(wrapped)));
      }
    }
  );
}

/** Authenticated owner teams listener. */
export function subscribeOwnerTeams(
  ownerId: string,
  onData: (teams: SavedTeam[]) => void,
  onError?: (err: Error) => void
): Unsubscribe {
  const q = query(
    collection(db, TEAMS_COL),
    where('ownerId', '==', ownerId),
    limit(50)
  );
  return onSnapshot(
    q,
    (snapshot) => {
      const items = snapshot.docs.map((d) => mapTeamDoc(d.id, d.data()));
      onData(sortByUpdatedDesc(items));
    },
    (err) => {
      try {
        handleFirestoreError(err, OperationType.LIST, TEAMS_COL);
      } catch (wrapped) {
        onError?.(wrapped instanceof Error ? wrapped : new Error(String(wrapped)));
      }
    }
  );
}

export async function createMatch(
  matchData: Omit<MatchDoc, 'id'>,
  initialBalls: StoredBallEvent[] = []
): Promise<string> {
  try {
    const matchRef = doc(collection(db, MATCHES_COL));
    const batch = writeBatch(db);
    batch.set(matchRef, matchData);
    initialBalls.forEach((ball) => {
      const ballRef = doc(db, MATCHES_COL, matchRef.id, BALLS_SUBCOL, makeBallDocId(ball));
      batch.set(ballRef, serializeBall(ball));
    });
    await batch.commit();
    return matchRef.id;
  } catch (err) {
    handleFirestoreError(err, OperationType.CREATE, MATCHES_COL);
  }
}

export async function recordBallUpdate(
  match: MatchDoc,
  ball: StoredBallEvent
): Promise<void> {
  const { id, ownerId, createdAt, ownerName, tossWinner, tossDecision, ...rest } = match;
  try {
    const batch = writeBatch(db);
    const matchRef = doc(db, MATCHES_COL, id);
    const ballRef = doc(db, MATCHES_COL, id, BALLS_SUBCOL, makeBallDocId(ball));
    batch.set(ballRef, serializeBall(ball));
    batch.update(matchRef, {
      ...rest,
      ownerId,
      ownerName,
      tossWinner,
      tossDecision,
      createdAt,
      updatedAt: Date.now()
    });
    await batch.commit();
  } catch (err) {
    handleFirestoreError(err, OperationType.UPDATE, `${MATCHES_COL}/${id}`);
  }
}

export async function undoBallUpdate(
  match: MatchDoc,
  removedBall: StoredBallEvent
): Promise<void> {
  const { id, ownerId, createdAt, ownerName, tossWinner, tossDecision, ...rest } = match;
  const ballId = removedBall.id || makeBallDocId(removedBall);
  try {
    const batch = writeBatch(db);
    const matchRef = doc(db, MATCHES_COL, id);
    const ballRef = doc(db, MATCHES_COL, id, BALLS_SUBCOL, ballId);
    batch.delete(ballRef);
    batch.update(matchRef, {
      ...rest,
      ownerId,
      ownerName,
      tossWinner,
      tossDecision,
      createdAt,
      updatedAt: Date.now()
    });
    await batch.commit();
  } catch (err) {
    handleFirestoreError(err, OperationType.UPDATE, `${MATCHES_COL}/${id}`);
  }
}

export async function saveMatchUpdate(match: MatchDoc): Promise<void> {
  const { id, ownerId, createdAt, ownerName, tossWinner, tossDecision, ...rest } = match;
  try {
    await updateDoc(doc(db, MATCHES_COL, id), {
      ...rest,
      ownerId,
      ownerName,
      tossWinner,
      tossDecision,
      createdAt,
      updatedAt: Date.now()
    });
  } catch (err) {
    handleFirestoreError(err, OperationType.UPDATE, `${MATCHES_COL}/${id}`);
  }
}

export async function removeMatch(matchId: string): Promise<void> {
  try {
    const ballsRef = collection(db, MATCHES_COL, matchId, BALLS_SUBCOL);
    while (true) {
      const ballsSnap = await getDocs(query(ballsRef, limit(450)));
      if (ballsSnap.empty) break;
      const batch = writeBatch(db);
      ballsSnap.docs.forEach((b) => batch.delete(b.ref));
      if (ballsSnap.size < 450) {
        batch.delete(doc(db, MATCHES_COL, matchId));
        await batch.commit();
        return;
      }
      await batch.commit();
    }
    await deleteDoc(doc(db, MATCHES_COL, matchId));
  } catch (err) {
    handleFirestoreError(err, OperationType.DELETE, `${MATCHES_COL}/${matchId}`);
  }
}

export async function createSavedTeam(
  team: Omit<SavedTeam, 'id'>
): Promise<string> {
  try {
    const ref = await addDoc(collection(db, TEAMS_COL), team);
    return ref.id;
  } catch (err) {
    handleFirestoreError(err, OperationType.CREATE, TEAMS_COL);
  }
}

export async function updateSavedTeam(team: SavedTeam): Promise<void> {
  const { id, ownerId, createdAt, ...rest } = team;
  try {
    await updateDoc(doc(db, TEAMS_COL, id), {
      ...rest,
      ownerId,
      createdAt,
      updatedAt: Date.now()
    });
  } catch (err) {
    handleFirestoreError(err, OperationType.UPDATE, `${TEAMS_COL}/${id}`);
  }
}

export async function removeSavedTeam(teamId: string): Promise<void> {
  try {
    await deleteDoc(doc(db, TEAMS_COL, teamId));
  } catch (err) {
    handleFirestoreError(err, OperationType.DELETE, `${TEAMS_COL}/${teamId}`);
  }
}
