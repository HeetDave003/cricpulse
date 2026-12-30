import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'models.dart';

class CricPulseRepository {
  CricPulseRepository()
      : _db = FirebaseFirestore.instanceFor(
          app: Firebase.app(),
          databaseId: 'cricpulse-db',
        ),
        _auth = FirebaseAuth.instance,
        _googleSignIn = GoogleSignIn(
          serverClientId:
              '223262626829-6oodh1iba1qruqcjlagfmgq7vj91veo1.apps.googleusercontent.com',
        );

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;

  static const String webShareBase = 'https://cricpulse-uxg7vmfb6q-as.a.run.app';

  Stream<User?> authChanges() => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  /// Uses Firebase Auth's built-in Google OAuth provider flow first so sign-in
  /// works immediately inside the APK without requiring manual SHA-1 setup,
  /// and falls back to native GoogleSignIn if needed.
  Future<({User? user, String? error})> signInWithGoogle() async {
    try {
      final provider = GoogleAuthProvider()
        ..setCustomParameters({'prompt': 'select_account'});
      final res = await _auth.signInWithProvider(provider);
      if (res.user != null) {
        return (user: res.user, error: null);
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'web-context-canceled' ||
          e.code == 'user-cancelled' ||
          e.code == 'cancelled-popup-request') {
        return (user: null, error: 'Sign-in cancelled.');
      }
      final native = await _tryNativeGoogleSignIn();
      if (native.user != null) return native;
      return (
        user: null,
        error: e.message ?? native.error ?? 'Sign-in failed (${e.code}).',
      );
    } catch (_) {
      // Fall through to native GoogleSignIn backup
    }

    return _tryNativeGoogleSignIn();
  }

  Future<({User? user, String? error})> _tryNativeGoogleSignIn() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) {
        return (user: null, error: 'Sign-in cancelled.');
      }
      final gAuth = await account.authentication;
      if (gAuth.idToken == null && gAuth.accessToken == null) {
        return (
          user: null,
          error: 'Could not retrieve Google credentials. Please try again.',
        );
      }
      final cred = GoogleAuthProvider.credential(
        accessToken: gAuth.accessToken,
        idToken: gAuth.idToken,
      );
      final res = await _auth.signInWithCredential(cred);
      return (user: res.user, error: null);
    } catch (e) {
      return (
        user: null,
        error:
            'Could not complete Google Sign-In. Check your internet connection and try again.',
      );
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  Stream<List<MatchDoc>> watchPublicMatches() {
    return _db
        .collection('matches')
        .where('isPublic', isEqualTo: true)
        .limit(40)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => MatchDoc.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    });
  }

  Stream<List<MatchDoc>> watchOwnerMatches(String ownerId) {
    return _db
        .collection('matches')
        .where('ownerId', isEqualTo: ownerId)
        .limit(40)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => MatchDoc.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    });
  }

  Stream<List<StoredBallEvent>> watchMatchBalls(String matchId) {
    return _db
        .collection('matches')
        .doc(matchId)
        .collection('balls')
        .limit(900)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => StoredBallEvent.fromMap(d.id, d.data()))
          .toList();
      list.sort((a, b) {
        final c = a.innings.compareTo(b.innings);
        return c != 0 ? c : a.seq.compareTo(b.seq);
      });
      return list;
    });
  }

  Stream<List<SavedTeam>> watchOwnerTeams(String ownerId) {
    return _db
        .collection('teams')
        .where('ownerId', isEqualTo: ownerId)
        .limit(50)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => SavedTeam.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    });
  }

  Future<String> createMatch(MatchDoc match, List<StoredBallEvent> initialBalls) async {
    final ref = _db.collection('matches').doc();
    final batch = _db.batch();
    batch.set(ref, match.toMap());
    for (final b in initialBalls) {
      batch.set(ref.collection('balls').doc(b.docId), b.toMap());
    }
    await batch.commit();
    return ref.id;
  }

  Future<void> recordBall(MatchDoc updated, StoredBallEvent ball) async {
    final matchRef = _db.collection('matches').doc(updated.id);
    final ballRef = matchRef.collection('balls').doc(ball.docId);
    final batch = _db.batch();
    batch.set(ballRef, ball.toMap());
    batch.update(matchRef, _matchUpdateMap(updated));
    await batch.commit();
  }

  Future<void> undoBall(MatchDoc updated, StoredBallEvent removed) async {
    final matchRef = _db.collection('matches').doc(updated.id);
    final ballRef = matchRef.collection('balls').doc(removed.id ?? removed.docId);
    final batch = _db.batch();
    batch.delete(ballRef);
    batch.update(matchRef, _matchUpdateMap(updated));
    await batch.commit();
  }

  Future<void> saveMatch(MatchDoc updated) async {
    await _db
        .collection('matches')
        .doc(updated.id)
        .update(_matchUpdateMap(updated));
  }

  Map<String, dynamic> _matchUpdateMap(MatchDoc m) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final safeUpdated = now < m.updatedAt ? m.updatedAt : now;
    return m.copyWith(updatedAt: safeUpdated).toMap();
  }

  Future<void> deleteMatch(String matchId) async {
    final ballsRef = _db.collection('matches').doc(matchId).collection('balls');
    while (true) {
      final snap = await ballsRef.limit(450).get();
      if (snap.docs.isEmpty) break;
      final batch = _db.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      if (snap.docs.length < 450) {
        batch.delete(_db.collection('matches').doc(matchId));
        await batch.commit();
        return;
      }
      await batch.commit();
    }
    await _db.collection('matches').doc(matchId).delete();
  }

  Future<String> createTeam(SavedTeam team) async {
    final ref = await _db.collection('teams').add(team.toMap());
    return ref.id;
  }

  Future<void> updateTeam(SavedTeam team) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final safeUpdated = now < team.updatedAt ? team.updatedAt : now;
    final updated = SavedTeam(
      id: team.id,
      ownerId: team.ownerId,
      name: team.name,
      shortName: team.shortName,
      color: team.color,
      homeGround: team.homeGround,
      players: team.players,
      createdAt: team.createdAt,
      updatedAt: safeUpdated,
    );
    await _db.collection('teams').doc(team.id).update(updated.toMap());
  }

  Future<void> deleteTeam(String teamId) async {
    await _db.collection('teams').doc(teamId).delete();
  }
}
