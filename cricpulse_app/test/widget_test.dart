import 'package:flutter_test/flutter_test.dart';
import 'package:cricpulse_app/core/cricket_engine.dart';
import 'package:cricpulse_app/data/models.dart';

void main() {
  test('CricketEngine calculates runs, wickets, overs, and strike rotation', () {
    final match = CricketEngine.buildNewMatch(
      ownerId: 'u1',
      ownerName: 'Scorer',
      tournament: 'Test Cup',
      venue: 'Ground',
      format: MatchFormat.t20,
      oversPerInnings: 2,
      wicketsPerInnings: 10,
      tossWinner: TeamKey.a,
      tossDecision: TossDecision.bat,
      isPublic: true,
      teamA: const TeamInfo(name: 'Mumbai', shortName: 'MUM', color: '#2563EB', players: ['A', 'B']),
      teamB: const TeamInfo(name: 'Delhi', shortName: 'DEL', color: '#DC2626', players: ['X', 'Y']),
      striker: 'A',
      nonStriker: 'B',
      bowler: 'X',
    );

    final r1 = CricketEngine.applyBall(
      match: match,
      inn1Balls: const [],
      inn2Balls: const [],
      runs: 1,
      extra: ExtraType.none,
      extraRuns: 0,
    );
    expect(r1.updatedMatch.innings1.runs, 1);
    expect(r1.updatedMatch.innings1.legalBalls, 1);
    expect(r1.updatedMatch.innings1.striker, 'B'); // odd run swaps strike

    final r2 = CricketEngine.applyBall(
      match: r1.updatedMatch,
      inn1Balls: [r1.newBall],
      inn2Balls: const [],
      runs: 0,
      extra: ExtraType.wd,
      extraRuns: 1,
    );
    expect(r2.updatedMatch.innings1.runs, 2);
    expect(r2.updatedMatch.innings1.legalBalls, 1); // wide is illegal delivery
  });

  test('buildSampleMatch produces valid summary and balls', () {
    final sample = CricketEngine.buildSampleMatch(ownerId: 'u1', ownerName: 'a@b.com');
    expect(sample.match.ownerName, 'Match Scorer'); // never leaks email
    expect(sample.balls.isNotEmpty, true);
    expect(sample.match.currentInnings, 2);
    expect(sample.match.target, greaterThan(0));
  });
}
