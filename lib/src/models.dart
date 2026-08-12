class RaceMeeting {
  const RaceMeeting({
    required this.weekend,
    required this.venues,
    required this.races,
    required this.updatedAt,
  });

  final String weekend;
  final List<String> venues;
  final List<Race> races;
  final String updatedAt;

  factory RaceMeeting.fromJson(Map<String, dynamic> json) => RaceMeeting(
    weekend: json['weekend'] as String,
    venues: (json['venues'] as List).cast<String>(),
    updatedAt: json['updatedAt'] as String? ?? '更新時刻未取得',
    races: (json['races'] as List)
        .map((item) => Race.fromJson(item as Map<String, dynamic>))
        .toList(),
  );
}

class Race {
  const Race({
    required this.id,
    required this.venue,
    required this.number,
    required this.grade,
    required this.name,
    required this.course,
    required this.starters,
    required this.startTime,
    required this.weather,
    required this.horses,
    this.courseRecordHorse = 'コースレコード未登録',
    this.courseRecordTime = '--',
    this.entryOrderProvisional = false,
    this.courseCircumference = 0,
    this.courseStraight = 0,
    this.courseWidth = '--',
    this.courseElevation = 0,
    this.startToFirstCorner = 0,
  });

  final String id;
  final String venue;
  final int number;
  final String grade;
  final String name;
  final String course;
  final int starters;
  final String startTime;
  final String weather;
  final List<Horse> horses;
  final String courseRecordHorse;
  final String courseRecordTime;
  final bool entryOrderProvisional;
  final double courseCircumference;
  final double courseStraight;
  final String courseWidth;
  final double courseElevation;
  final double startToFirstCorner;

  String get courseDataLabel {
    final direction = course.contains('左') ? '左回り' : '右回り';
    final values = <String>[
      direction,
      if (courseCircumference > 0)
        '1周 ${courseCircumference.toStringAsFixed(courseCircumference % 1 == 0 ? 0 : 1)}m',
      if (courseStraight > 0) '直線 ${courseStraight.toStringAsFixed(1)}m',
      if (courseElevation > 0) '高低差 ${courseElevation.toStringAsFixed(1)}m',
      if (startToFirstCorner > 0)
        '1角まで 約${startToFirstCorner.toStringAsFixed(0)}m',
    ];
    return values.join('・');
  }

  bool get isGradedRace => const {'G1', 'G2', 'G3'}.contains(grade);
  String get displayName => isGradedRace ? '$name（$grade）' : name;
  List<Horse> get activeHorses =>
      horses.where((horse) => !horse.isWithdrawn).toList(growable: false);
  int get activeStarters => activeHorses.length;

  factory Race.fromJson(Map<String, dynamic> json) => Race(
    id: json['id'] as String,
    venue: json['venue'] as String,
    number: json['number'] as int,
    grade: json['grade'] as String,
    name: json['name'] as String,
    course: json['course'] as String,
    starters: json['starters'] as int,
    startTime: json['startTime'] as String,
    weather: json['weather'] as String,
    horses: (json['horses'] as List)
        .map((item) => Horse.fromJson(item as Map<String, dynamic>))
        .toList(),
    courseRecordHorse: json['courseRecordHorse'] as String? ?? 'コースレコード未登録',
    courseRecordTime: json['courseRecordTime'] as String? ?? '--',
    entryOrderProvisional: json['entryOrderProvisional'] as bool? ?? false,
    courseCircumference: (json['courseCircumference'] as num?)?.toDouble() ?? 0,
    courseStraight: (json['courseStraight'] as num?)?.toDouble() ?? 0,
    courseWidth: json['courseWidth'] as String? ?? '--',
    courseElevation: (json['courseElevation'] as num?)?.toDouble() ?? 0,
    startToFirstCorner: (json['startToFirstCorner'] as num?)?.toDouble() ?? 0,
  );
}

class Horse {
  const Horse({
    required this.gate,
    required this.number,
    required this.name,
    required this.sexAge,
    required this.jockey,
    required this.odds,
    required this.style,
    required this.ability,
    this.weight = 57,
    this.affiliation = '美浦',
    this.trainer = '調教師未設定',
    this.jockeyGender = JockeyGender.male,
    this.condition = HorseCondition.normal,
    this.isWithdrawn = false,
  });

  final int gate;
  final int number;
  final String name;
  final String sexAge;
  final String jockey;
  final double odds;
  final String style;
  final int ability;
  final double weight;
  final String affiliation;
  final String trainer;
  final JockeyGender jockeyGender;
  final HorseCondition condition;
  final bool isWithdrawn;

  String get oddsLabel => odds > 0 ? odds.toStringAsFixed(1) : '--';

  factory Horse.fromJson(Map<String, dynamic> json) => Horse(
    gate: json['gate'] as int,
    number: json['number'] as int,
    name: json['name'] as String,
    sexAge: json['sexAge'] as String,
    jockey: json['jockey'] as String,
    odds: (json['odds'] as num).toDouble(),
    style: json['style'] as String,
    ability: json['ability'] as int,
    weight: (json['weight'] as num?)?.toDouble() ?? 57,
    affiliation: json['affiliation'] as String? ?? '美浦',
    trainer: json['trainer'] as String? ?? '調教師未設定',
    jockeyGender: json['jockeyGender'] == 'female'
        ? JockeyGender.female
        : JockeyGender.male,
    condition: HorseCondition.fromJson(json['condition'] as String?),
    isWithdrawn: json['isWithdrawn'] as bool? ?? false,
  );
}

enum JockeyGender { male, female }

enum HorseCondition {
  excellent('絶好調', .001),
  good('好調', .0005),
  normal('普通', 0),
  poor('不調', -.00075);

  const HorseCondition(this.label, this.speedAdjustment);
  final String label;
  final double speedAdjustment;

  static HorseCondition fromJson(String? value) => switch (value) {
    'excellent' => excellent,
    'good' => good,
    'poor' => poor,
    _ => normal,
  };
}

enum TrackCondition {
  firm('良'),
  goodToSoft('稍重'),
  soft('重'),
  heavy('不良');

  const TrackCondition(this.label);
  final String label;
}

enum RacePace {
  high('ハイ'),
  middle('ミドル'),
  slow('スロー');

  const RacePace(this.label);
  final String label;
}

enum TrackBias {
  flat('フラット'),
  inside('内有利'),
  outside('外有利');

  const TrackBias(this.label);
  final String label;
}

enum SimulationMode {
  standard('通常', '能力・脚質・展開から着順を計算'),
  predictionOrder('予想印', '◎→○→▲→△→☆→無印の順でゴール');

  const SimulationMode(this.label, this.description);
  final String label;
  final String description;
}

enum RaceRandomness {
  reproducible('再現', '同じ条件なら同じ結果'),
  variable('ランダム', '実行ごとに展開が変化');

  const RaceRandomness(this.label, this.description);
  final String label;
  final String description;
}

enum PredictionMark {
  none('印', 'なし', 99),
  favorite('◎', '本命', 0),
  second('○', '対抗', 1),
  third('▲', '単穴', 2),
  fourth('△', '連下', 3),
  star('☆', '注目', 4);

  const PredictionMark(this.symbol, this.label, this.priority);
  final String symbol;
  final String label;
  final int priority;
}
