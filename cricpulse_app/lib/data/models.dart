enum MatchFormat { t20, odi, t10, custom }

enum MatchStatus { upcoming, live, inningsBreak, completed }

enum TeamKey { a, b }

enum TossDecision { bat, bowl }

enum ExtraType { none, wd, nb, b, lb }

enum WicketType {
  none,
  bowled,
  caught,
  lbw,
  runOut,
  stumped,
  hitWicket,
  retired,
}

enum BallCategory { dot, run, four, six, wicket, extra }

class EnumCodec {
  static String formatToWire(MatchFormat f) => switch (f) {
        MatchFormat.t20 => 'T20',
        MatchFormat.odi => 'ODI',
        MatchFormat.t10 => 'T10',
        MatchFormat.custom => 'CUSTOM',
      };

  static MatchFormat formatFromWire(String? s) => switch (s) {
        'ODI' => MatchFormat.odi,
        'T10' => MatchFormat.t10,
        'CUSTOM' => MatchFormat.custom,
        _ => MatchFormat.t20,
      };

  static String statusToWire(MatchStatus s) => switch (s) {
        MatchStatus.upcoming => 'UPCOMING',
        MatchStatus.live => 'LIVE',
        MatchStatus.inningsBreak => 'INNINGS_BREAK',
        MatchStatus.completed => 'COMPLETED',
      };

  static MatchStatus statusFromWire(String? s) => switch (s) {
        'UPCOMING' => MatchStatus.upcoming,
        'INNINGS_BREAK' => MatchStatus.inningsBreak,
        'COMPLETED' => MatchStatus.completed,
        _ => MatchStatus.live,
      };

  static String teamKeyToWire(TeamKey k) => k == TeamKey.a ? 'A' : 'B';

  static TeamKey teamKeyFromWire(String? s) => s == 'B' ? TeamKey.b : TeamKey.a;

  static String tossToWire(TossDecision t) => t == TossDecision.bat ? 'BAT' : 'BOWL';

  static TossDecision tossFromWire(String? s) =>
      s == 'BOWL' ? TossDecision.bowl : TossDecision.bat;

  static String extraToWire(ExtraType e) => switch (e) {
        ExtraType.none => 'NONE',
        ExtraType.wd => 'WD',
        ExtraType.nb => 'NB',
        ExtraType.b => 'B',
        ExtraType.lb => 'LB',
      };

  static ExtraType extraFromWire(String? s) => switch (s) {
        'WD' => ExtraType.wd,
        'NB' => ExtraType.nb,
        'B' => ExtraType.b,
        'LB' => ExtraType.lb,
        _ => ExtraType.none,
      };

  static String wicketToWire(WicketType w) => switch (w) {
        WicketType.none => 'NONE',
        WicketType.bowled => 'BOWLED',
        WicketType.caught => 'CAUGHT',
        WicketType.lbw => 'LBW',
        WicketType.runOut => 'RUN_OUT',
        WicketType.stumped => 'STUMPED',
        WicketType.hitWicket => 'HIT_WICKET',
        WicketType.retired => 'RETIRED',
      };

  static WicketType wicketFromWire(String? s) => switch (s) {
        'BOWLED' => WicketType.bowled,
        'CAUGHT' => WicketType.caught,
        'LBW' => WicketType.lbw,
        'RUN_OUT' => WicketType.runOut,
        'STUMPED' => WicketType.stumped,
        'HIT_WICKET' => WicketType.hitWicket,
        'RETIRED' => WicketType.retired,
        _ => WicketType.none,
      };

  static String wicketLabel(WicketType w) => switch (w) {
        WicketType.bowled => 'Bowled',
        WicketType.caught => 'Caught',
        WicketType.lbw => 'LBW',
        WicketType.runOut => 'Run Out',
        WicketType.stumped => 'Stumped',
        WicketType.hitWicket => 'Hit Wicket',
        WicketType.retired => 'Retired Hurt',
        WicketType.none => 'None',
      };
}

class TeamInfo {
  const TeamInfo({
    required this.name,
    required this.shortName,
    required this.color,
    required this.players,
  });

  final String name;
  final String shortName;
  final String color;
  final List<String> players;

  factory TeamInfo.fromMap(Map<String, dynamic> m) {
    final rawPlayers = m['players'];
    final list = rawPlayers is List
        ? rawPlayers
            .whereType<String>()
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .take(15)
            .toList()
        : <String>[];
    return TeamInfo(
      name: (m['name'] as String?)?.trim().isNotEmpty == true
          ? (m['name'] as String).trim()
          : 'Team',
      shortName: (m['shortName'] as String?)?.trim().isNotEmpty == true
          ? (m['shortName'] as String).trim().toUpperCase()
          : 'TM',
      color: (m['color'] as String?)?.trim().length == 7
          ? (m['color'] as String).trim()
          : '#2563EB',
      players: list,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name.trim().substring(0, name.trim().length.clamp(0, 60)),
        'shortName': shortName.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), ''),
        'color': color,
        'players': players.take(15).toList(),
      };
}

class SavedTeam {
  const SavedTeam({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.shortName,
    required this.color,
    this.homeGround,
    required this.players,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String name;
  final String shortName;
  final String color;
  final String? homeGround;
  final List<String> players;
  final int createdAt;
  final int updatedAt;

  factory SavedTeam.fromMap(String id, Map<String, dynamic> m) {
    final rawPlayers = m['players'];
    return SavedTeam(
      id: id,
      ownerId: (m['ownerId'] as String?) ?? '',
      name: (m['name'] as String?) ?? 'Team',
      shortName: (m['shortName'] as String?) ?? 'TM',
      color: (m['color'] as String?) ?? '#2563EB',
      homeGround: m['homeGround'] as String?,
      players: rawPlayers is List
          ? rawPlayers.whereType<String>().take(15).toList()
          : <String>[],
      createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
      updatedAt: (m['updatedAt'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'ownerId': ownerId,
        'name': name,
        'shortName': shortName,
        'color': color,
        if (homeGround != null && homeGround!.trim().isNotEmpty)
          'homeGround': homeGround!.trim(),
        'players': players.take(15).toList(),
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };
}

class StoredBallEvent {
  const StoredBallEvent({
    this.id,
    required this.innings,
    required this.seq,
    required this.runs,
    required this.extra,
    required this.extraRuns,
    required this.isWicket,
    required this.wicketType,
    required this.batter,
    required this.nonStriker,
    required this.bowler,
    required this.ts,
    this.outPlayer,
    this.fielder,
    this.note,
  });

  final String? id;
  final int innings; // 1 or 2
  final int seq;
  final int runs;
  final ExtraType extra;
  final int extraRuns;
  final bool isWicket;
  final WicketType wicketType;
  final String batter;
  final String nonStriker;
  final String bowler;
  final int ts;
  final String? outPlayer;
  final String? fielder;
  final String? note;

  String get docId => 'i${innings}_${seq.toString().padLeft(4, '0')}';

  factory StoredBallEvent.fromMap(String id, Map<String, dynamic> m) {
    return StoredBallEvent(
      id: id,
      innings: ((m['innings'] as num?)?.toInt() ?? 1).clamp(1, 2),
      seq: ((m['seq'] as num?)?.toInt() ?? 0).clamp(0, 449),
      runs: ((m['runs'] as num?)?.toInt() ?? 0).clamp(0, 7),
      extra: EnumCodec.extraFromWire(m['extra'] as String?),
      extraRuns: ((m['extraRuns'] as num?)?.toInt() ?? 0).clamp(0, 7),
      isWicket: m['isWicket'] == true,
      wicketType: EnumCodec.wicketFromWire(m['wicketType'] as String?),
      batter: ((m['batter'] as String?)?.trim().isNotEmpty == true)
          ? (m['batter'] as String).trim()
          : 'Batter',
      nonStriker: ((m['nonStriker'] as String?)?.trim().isNotEmpty == true)
          ? (m['nonStriker'] as String).trim()
          : 'Non-Striker',
      bowler: ((m['bowler'] as String?)?.trim().isNotEmpty == true)
          ? (m['bowler'] as String).trim()
          : 'Bowler',
      ts: (m['ts'] as num?)?.toInt() ?? 0,
      outPlayer: (m['outPlayer'] as String?)?.trim().isNotEmpty == true
          ? (m['outPlayer'] as String).trim()
          : null,
      fielder: (m['fielder'] as String?)?.trim().isNotEmpty == true
          ? (m['fielder'] as String).trim()
          : null,
      note: (m['note'] as String?)?.trim().isNotEmpty == true
          ? (m['note'] as String).trim()
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
        'innings': innings,
        'seq': seq,
        'runs': runs,
        'extra': EnumCodec.extraToWire(extra),
        'extraRuns': extraRuns,
        'isWicket': isWicket,
        'wicketType': EnumCodec.wicketToWire(wicketType),
        'batter': batter,
        'nonStriker': nonStriker,
        'bowler': bowler,
        'ts': ts,
        if (isWicket && outPlayer != null && outPlayer!.isNotEmpty) 'outPlayer': outPlayer,
        if (isWicket && fielder != null && fielder!.isNotEmpty) 'fielder': fielder,
        if (note != null && note!.isNotEmpty) 'note': note,
      };
}

class InningsData {
  const InningsData({
    required this.battingTeam,
    required this.bowlingTeam,
    required this.runs,
    required this.wickets,
    required this.legalBalls,
    required this.manualRuns,
    required this.manualWickets,
    required this.manualLegalBalls,
    required this.striker,
    required this.nonStriker,
    required this.bowler,
  });

  final TeamKey battingTeam;
  final TeamKey bowlingTeam;
  final int runs;
  final int wickets;
  final int legalBalls;
  final int manualRuns;
  final int manualWickets;
  final int manualLegalBalls;
  final String striker;
  final String nonStriker;
  final String bowler;

  InningsData copyWith({
    int? runs,
    int? wickets,
    int? legalBalls,
    int? manualRuns,
    int? manualWickets,
    int? manualLegalBalls,
    String? striker,
    String? nonStriker,
    String? bowler,
  }) =>
      InningsData(
        battingTeam: battingTeam,
        bowlingTeam: bowlingTeam,
        runs: runs ?? this.runs,
        wickets: wickets ?? this.wickets,
        legalBalls: legalBalls ?? this.legalBalls,
        manualRuns: manualRuns ?? this.manualRuns,
        manualWickets: manualWickets ?? this.manualWickets,
        manualLegalBalls: manualLegalBalls ?? this.manualLegalBalls,
        striker: striker ?? this.striker,
        nonStriker: nonStriker ?? this.nonStriker,
        bowler: bowler ?? this.bowler,
      );

  factory InningsData.fromMap(Map<String, dynamic> m) => InningsData(
        battingTeam: EnumCodec.teamKeyFromWire(m['battingTeam'] as String?),
        bowlingTeam: EnumCodec.teamKeyFromWire(m['bowlingTeam'] as String?),
        runs: (m['runs'] as num?)?.toInt() ?? 0,
        wickets: (m['wickets'] as num?)?.toInt() ?? 0,
        legalBalls: (m['legalBalls'] as num?)?.toInt() ?? 0,
        manualRuns: (m['manualRuns'] as num?)?.toInt() ?? 0,
        manualWickets: (m['manualWickets'] as num?)?.toInt() ?? 0,
        manualLegalBalls: (m['manualLegalBalls'] as num?)?.toInt() ?? 0,
        striker: (m['striker'] as String?) ?? '',
        nonStriker: (m['nonStriker'] as String?) ?? '',
        bowler: (m['bowler'] as String?) ?? '',
      );

  Map<String, dynamic> toMap() => {
        'battingTeam': EnumCodec.teamKeyToWire(battingTeam),
        'bowlingTeam': EnumCodec.teamKeyToWire(bowlingTeam),
        'runs': runs.clamp(0, 999),
        'wickets': wickets.clamp(0, 10),
        'legalBalls': legalBalls.clamp(0, 350),
        'manualRuns': manualRuns.clamp(-500, 500),
        'manualWickets': manualWickets.clamp(-10, 10),
        'manualLegalBalls': manualLegalBalls.clamp(-350, 350),
        'striker': striker.length > 45 ? striker.substring(0, 45) : striker,
        'nonStriker': nonStriker.length > 45 ? nonStriker.substring(0, 45) : nonStriker,
        'bowler': bowler.length > 45 ? bowler.substring(0, 45) : bowler,
      };
}

class MatchDoc {
  const MatchDoc({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.isPublic,
    required this.title,
    required this.tournament,
    required this.venue,
    required this.format,
    required this.oversPerInnings,
    required this.wicketsPerInnings,
    required this.status,
    required this.tossWinner,
    required this.tossDecision,
    required this.currentInnings,
    required this.target,
    required this.resultText,
    required this.teamA,
    required this.teamB,
    required this.innings1,
    required this.innings2,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String ownerName;
  final bool isPublic;
  final String title;
  final String tournament;
  final String venue;
  final MatchFormat format;
  final int oversPerInnings;
  final int wicketsPerInnings;
  final MatchStatus status;
  final TeamKey tossWinner;
  final TossDecision tossDecision;
  final int currentInnings; // 1 or 2
  final int target;
  final String resultText;
  final TeamInfo teamA;
  final TeamInfo teamB;
  final InningsData innings1;
  final InningsData innings2;
  final int createdAt;
  final int updatedAt;

  TeamInfo teamByKey(TeamKey k) => k == TeamKey.a ? teamA : teamB;

  InningsData get activeInnings => currentInnings == 2 ? innings2 : innings1;

  MatchDoc copyWith({
    bool? isPublic,
    String? title,
    String? tournament,
    String? venue,
    MatchFormat? format,
    int? oversPerInnings,
    int? wicketsPerInnings,
    MatchStatus? status,
    int? currentInnings,
    int? target,
    String? resultText,
    TeamInfo? teamA,
    TeamInfo? teamB,
    InningsData? innings1,
    InningsData? innings2,
    int? updatedAt,
  }) =>
      MatchDoc(
        id: id,
        ownerId: ownerId,
        ownerName: ownerName,
        isPublic: isPublic ?? this.isPublic,
        title: title ?? this.title,
        tournament: tournament ?? this.tournament,
        venue: venue ?? this.venue,
        format: format ?? this.format,
        oversPerInnings: oversPerInnings ?? this.oversPerInnings,
        wicketsPerInnings: wicketsPerInnings ?? this.wicketsPerInnings,
        status: status ?? this.status,
        tossWinner: tossWinner,
        tossDecision: tossDecision,
        currentInnings: currentInnings ?? this.currentInnings,
        target: target ?? this.target,
        resultText: resultText ?? this.resultText,
        teamA: teamA ?? this.teamA,
        teamB: teamB ?? this.teamB,
        innings1: innings1 ?? this.innings1,
        innings2: innings2 ?? this.innings2,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  factory MatchDoc.fromMap(String id, Map<String, dynamic> m) => MatchDoc(
        id: id,
        ownerId: (m['ownerId'] as String?) ?? '',
        ownerName: (m['ownerName'] as String?) ?? 'Match Scorer',
        isPublic: m['isPublic'] == true,
        title: (m['title'] as String?) ?? 'Cricket Match',
        tournament: (m['tournament'] as String?) ?? 'Live Match',
        venue: (m['venue'] as String?) ?? 'Ground',
        format: EnumCodec.formatFromWire(m['format'] as String?),
        oversPerInnings: ((m['oversPerInnings'] as num?)?.toInt() ?? 20).clamp(1, 50),
        wicketsPerInnings: ((m['wicketsPerInnings'] as num?)?.toInt() ?? 10).clamp(1, 10),
        status: EnumCodec.statusFromWire(m['status'] as String?),
        tossWinner: EnumCodec.teamKeyFromWire(m['tossWinner'] as String?),
        tossDecision: EnumCodec.tossFromWire(m['tossDecision'] as String?),
        currentInnings: ((m['currentInnings'] as num?)?.toInt() ?? 1).clamp(1, 2),
        target: ((m['target'] as num?)?.toInt() ?? 0).clamp(0, 1000),
        resultText: (m['resultText'] as String?) ?? '',
        teamA: TeamInfo.fromMap((m['teamA'] as Map?)?.cast<String, dynamic>() ?? {}),
        teamB: TeamInfo.fromMap((m['teamB'] as Map?)?.cast<String, dynamic>() ?? {}),
        innings1:
            InningsData.fromMap((m['innings1'] as Map?)?.cast<String, dynamic>() ?? {}),
        innings2:
            InningsData.fromMap((m['innings2'] as Map?)?.cast<String, dynamic>() ?? {}),
        createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
        updatedAt: (m['updatedAt'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'ownerId': ownerId,
        'ownerName': ownerName,
        'isPublic': isPublic,
        'title': title.length > 130 ? title.substring(0, 130) : title,
        'tournament': tournament.length > 80 ? tournament.substring(0, 80) : tournament,
        'venue': venue.length > 100 ? venue.substring(0, 100) : venue,
        'format': EnumCodec.formatToWire(format),
        'oversPerInnings': oversPerInnings.clamp(1, 50),
        'wicketsPerInnings': wicketsPerInnings.clamp(1, 10),
        'status': EnumCodec.statusToWire(status),
        'tossWinner': EnumCodec.teamKeyToWire(tossWinner),
        'tossDecision': EnumCodec.tossToWire(tossDecision),
        'currentInnings': currentInnings.clamp(1, 2),
        'target': target.clamp(0, 1000),
        'resultText': resultText.length > 180 ? resultText.substring(0, 180) : resultText,
        'teamA': teamA.toMap(),
        'teamB': teamB.toMap(),
        'innings1': innings1.toMap(),
        'innings2': innings2.toMap(),
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };
}

class BatterStat {
  BatterStat({
    required this.name,
    required this.order,
    this.runs = 0,
    this.balls = 0,
    this.fours = 0,
    this.sixes = 0,
    this.out = false,
    this.dismissalText = 'not out',
    this.isOnStrike = false,
    this.isAtCrease = false,
  });

  final String name;
  final int order;
  int runs;
  int balls;
  int fours;
  int sixes;
  bool out;
  String dismissalText;
  bool isOnStrike;
  bool isAtCrease;

  double get strikeRate => balls > 0 ? (runs / balls) * 100.0 : 0.0;
}

class BowlerStat {
  BowlerStat({
    required this.name,
    this.legalBalls = 0,
    this.maidens = 0,
    this.runs = 0,
    this.wickets = 0,
    this.wides = 0,
    this.noBalls = 0,
    this.isCurrent = false,
  });

  final String name;
  int legalBalls;
  int maidens;
  int runs;
  int wickets;
  int wides;
  int noBalls;
  bool isCurrent;

  String get overs => '${legalBalls ~/ 6}.${legalBalls % 6}';
  double get economy => legalBalls > 0 ? runs / (legalBalls / 6.0) : 0.0;
}

class FallOfWicket {
  const FallOfWicket({
    required this.wicketNumber,
    required this.score,
    required this.overText,
    required this.batter,
    required this.dismissalText,
  });

  final int wicketNumber;
  final int score;
  final String overText;
  final String batter;
  final String dismissalText;
}

class EnrichedBall {
  const EnrichedBall({
    required this.index,
    required this.overNumber,
    required this.overLabel,
    required this.badge,
    required this.category,
    required this.totalBallRuns,
    required this.isLegal,
    required this.cumulativeRuns,
    required this.cumulativeWickets,
    required this.commentary,
    required this.event,
  });

  final int index;
  final int overNumber;
  final String overLabel;
  final String badge;
  final BallCategory category;
  final int totalBallRuns;
  final bool isLegal;
  final int cumulativeRuns;
  final int cumulativeWickets;
  final String commentary;
  final StoredBallEvent event;
}

class OverSummary {
  OverSummary({
    required this.overNumber,
    required this.bowler,
    this.runs = 0,
    this.wickets = 0,
    this.cumulativeRuns = 0,
    this.cumulativeWickets = 0,
  });

  final int overNumber;
  String bowler;
  int runs;
  int wickets;
  int cumulativeRuns;
  int cumulativeWickets;
  final List<EnrichedBall> balls = [];
}

class ComputedInnings {
  const ComputedInnings({
    required this.totalRuns,
    required this.totalWickets,
    required this.legalBalls,
    required this.crr,
    required this.wides,
    required this.noBalls,
    required this.byes,
    required this.legByes,
    required this.batters,
    required this.bowlers,
    required this.fallOfWickets,
    required this.overs,
    required this.enrichedBalls,
    required this.currentOverBalls,
    required this.lastOverRuns,
    required this.partnershipRuns,
    required this.partnershipBalls,
    required this.projectedScore,
    this.strikerStat,
    this.nonStrikerStat,
    this.bowlerStat,
  });

  final int totalRuns;
  final int totalWickets;
  final int legalBalls;
  final double crr;
  final int wides;
  final int noBalls;
  final int byes;
  final int legByes;
  final List<BatterStat> batters;
  final List<BowlerStat> bowlers;
  final List<FallOfWicket> fallOfWickets;
  final List<OverSummary> overs;
  final List<EnrichedBall> enrichedBalls;
  final List<EnrichedBall> currentOverBalls;
  final int lastOverRuns;
  final int partnershipRuns;
  final int partnershipBalls;
  final int projectedScore;
  final BatterStat? strikerStat;
  final BatterStat? nonStrikerStat;
  final BowlerStat? bowlerStat;

  int get totalExtras => wides + noBalls + byes + legByes;
  String get oversText => '${legalBalls ~/ 6}.${legalBalls % 6}';
}
