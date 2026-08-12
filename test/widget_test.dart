import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:simkeiba_app/src/app.dart';
import 'package:simkeiba_app/src/models.dart';
import 'package:simkeiba_app/src/providers.dart';
import 'package:simkeiba_app/src/screens/race_screen.dart';
import 'package:simkeiba_app/src/screens/setup_screen.dart';
import 'package:simkeiba_app/src/widgets/common.dart';

void main() {
  test('視点1と視点2は同じコース投影を使用する', () {
    expect(usesLegacyBroadcastProjection(true), isFalse);
    expect(usesLegacyBroadcastProjection(false), isFalse);
    expect(raceViewScale(true), 1);
    expect(raceViewScale(false), greaterThanOrEqualTo(2.2));
  });

  test('視点1はスタート表示消失後からゆっくりズームする', () {
    expect(animatedRaceViewScale(false, 0), 1);
    expect(animatedRaceViewScale(false, 2.5), 1);
    expect(animatedRaceViewScale(false, 4.5), inExclusiveRange(1, 2.3));
    expect(animatedRaceViewScale(false, 6.5), closeTo(2.3, .001));
    expect(animatedRaceViewScale(true, 10), 1);
  });

  test('レース中の馬は18頭まで丸数字で表示する', () {
    expect(circledHorseNumber(1), '①');
    expect(circledHorseNumber(9), '⑨');
    expect(circledHorseNumber(18), '⑱');
  });

  test('18頭がスタート地点で縦一列に等間隔で並ぶ', () {
    final positions = List.generate(
      18,
      (index) =>
          verticalStartingPosition(index, 18, const Offset(240, 180), 180),
    );
    final gaps = [
      for (var index = 1; index < positions.length; index++)
        positions[index].dy - positions[index - 1].dy,
    ];

    expect(positions.map((position) => position.dx).toSet(), {240});
    expect(positions.map((position) => position.dy).toSet(), hasLength(18));
    expect(gaps.every((gap) => (gap - gaps.first).abs() < .001), isTrue);
  });

  test('スタート整列は馬番アイコンを含めてコース幅内に収まる', () {
    const courseWidth = 150.0;
    const markerRadius = 8.4;
    final formationHeight = (courseWidth - markerRadius * 2 - 8) / .82;
    final positions = List.generate(
      18,
      (index) =>
          verticalStartingPosition(index, 18, Offset.zero, formationHeight),
    );
    final top = positions.first.dy - markerRadius;
    final bottom = positions.last.dy + markerRadius;

    expect(top, greaterThanOrEqualTo(-courseWidth / 2));
    expect(bottom, lessThanOrEqualTo(courseWidth / 2));
  });

  test('視点1の馬群は放送画面相当の密度に収まる', () {
    expect(broadcastHorseOffset(.07, 1000), lessThanOrEqualTo(180));
    expect(broadcastHorseOffset(.14, 1000), lessThanOrEqualTo(360));
  });

  test('視点1は左回りコースを視点2と同じ方向へ進む', () {
    final rightLeader = broadcastPathDistance(
      leaderRatio: .6,
      gapFromLeader: 0,
      pathLength: 1000,
      isLeftHanded: false,
    );
    final rightFollower = broadcastPathDistance(
      leaderRatio: .6,
      gapFromLeader: .03,
      pathLength: 1000,
      isLeftHanded: false,
    );
    final leftLeader = broadcastPathDistance(
      leaderRatio: .6,
      gapFromLeader: 0,
      pathLength: 1000,
      isLeftHanded: true,
    );
    final leftFollower = broadcastPathDistance(
      leaderRatio: .6,
      gapFromLeader: .03,
      pathLength: 1000,
      isLeftHanded: true,
    );

    expect(rightFollower, lessThan(rightLeader));
    expect(leftFollower, greaterThan(leftLeader));
    expect(broadcastTravelAngle(0, true), closeTo(pi, .001));
  });

  test('馬は進行方向を向き、コーナーでも上下反転しない', () {
    final right = uprightHorsePose(0);
    final left = uprightHorsePose(pi);
    final upperLeftCorner = uprightHorsePose(-pi * .75);
    final lowerRightCorner = uprightHorsePose(pi * .35);

    expect(right.facesLeft, isFalse);
    expect(right.tilt, closeTo(0, .001));
    expect(left.facesLeft, isTrue);
    expect(left.tilt.abs(), lessThanOrEqualTo(.38));
    expect(upperLeftCorner.facesLeft, isTrue);
    expect(upperLeftCorner.tilt.abs(), lessThanOrEqualTo(.38));
    expect(lowerRightCorner.facesLeft, isFalse);
    expect(lowerRightCorner.tilt.abs(), lessThanOrEqualTo(.38));
  });

  test('ズーム視点は右回りなら右、左回りなら左へ進む', () {
    const baseHorse = Horse(
      gate: 1,
      number: 1,
      name: '方向テスト馬',
      sexAge: '牡3',
      jockey: 'テスト騎手',
      odds: 2,
      style: '先行',
      ability: 90,
    );
    const rightRace = Race(
      id: 'right-course',
      venue: '札幌',
      number: 11,
      grade: 'G3',
      name: '右回り',
      course: 'ダート 1,700m（右）',
      starters: 1,
      startTime: '15:25',
      weather: '晴',
      horses: [baseHorse],
    );
    const leftRace = Race(
      id: 'left-course',
      venue: '新潟',
      number: 7,
      grade: 'G3',
      name: '左回り',
      course: 'ダート 1,800m（左）',
      starters: 1,
      startTime: '15:35',
      weather: '晴',
      horses: [baseHorse],
    );

    expect(zoomHorizontalDirection(rightRace), 1);
    expect(zoomHorizontalDirection(leftRace), -1);
    expect(
      zoomWaitingHorseRatio(rightRace),
      lessThan(zoomStartLineRatio(rightRace)),
    );
    expect(
      zoomWaitingHorseRatio(leftRace),
      greaterThan(zoomStartLineRatio(leftRace)),
    );
  });

  test('枠色と同枠内の識別パターンがJRA準拠になる', () {
    expect(gateColor(1), const Color(0xFFF7F7F7));
    expect(gateColor(2), const Color(0xFF24272B));
    expect(gateColor(3), const Color(0xFFD93B3B));
    expect(gateColor(4), const Color(0xFF2864C7));
    expect(gateColor(5), const Color(0xFFF0CF32));
    expect(gateColor(6), const Color(0xFF299654));
    expect(gateColor(7), const Color(0xFFF07A24));
    expect(gateColor(8), const Color(0xFFE987AF));
    expect(gateTextColor(1), const Color(0xFF171A18));
    expect(gateTextColor(2), Colors.white);
    expect([13, 14, 15].map((number) => gatePatternIndex(7, number)), [
      0,
      1,
      2,
    ]);
    expect([16, 17, 18].map((number) => gatePatternIndex(8, number)), [
      0,
      1,
      2,
    ]);
  });

  test('札幌D1700はスタートとゴールが正面直線上に配置される', () {
    const race = Race(
      id: 'sapporo-d1700-layout',
      venue: '札幌',
      number: 11,
      grade: 'G3',
      name: 'エルムステークス',
      course: 'ダート 1,700m（右）',
      starters: 1,
      startTime: '15:25',
      weather: '晴',
      courseCircumference: 1487,
      courseStraight: 264.3,
      horses: [
        Horse(
          gate: 1,
          number: 1,
          name: '配置テスト馬',
          sexAge: '牡3',
          jockey: 'テスト騎手',
          odds: 2,
          style: '先行',
          ability: 90,
        ),
      ],
    );
    final markers = courseMarkerFractions(race);

    expect(markers.start, inInclusiveRange(0, .04));
    expect(markers.finish, inInclusiveRange(.12, .17));
    expect(markers.start, lessThan(markers.finish));
  });

  test('札幌芝2000は正面直線右端から発走し中央寄りでゴールする', () {
    const race = Race(
      id: 'sapporo-turf-2000',
      venue: '札幌',
      number: 11,
      grade: 'G2',
      name: '札幌記念',
      course: '芝 2,000m（右・A）',
      starters: 16,
      startTime: '15:45',
      weather: '未発表',
      horses: [],
      courseCircumference: 1640.9,
    );

    final markers = courseMarkerFractions(race);
    expect(markers.start, closeTo(0, .015));
    expect(markers.finish, closeTo(359.1 / 1640.9, .015));
  });

  test('札幌D1700は同能力なら追込一辺倒にならず逃げ先行が優位', () {
    const race = Race(
      id: 'sapporo-front-advantage',
      venue: '札幌',
      number: 11,
      grade: 'G3',
      name: '脚質バランステスト',
      course: 'ダート 1,700m（右）',
      starters: 2,
      startTime: '15:25',
      weather: '晴',
      horses: [
        Horse(
          gate: 1,
          number: 1,
          name: '逃げ馬',
          sexAge: '牡4',
          jockey: '騎手A',
          odds: 2,
          style: '逃げ',
          ability: 88,
        ),
        Horse(
          gate: 8,
          number: 2,
          name: '追込馬',
          sexAge: '牡4',
          jockey: '騎手B',
          odds: 2,
          style: '追込',
          ability: 88,
        ),
      ],
    );
    final controller = RaceController(
      race,
      TrackCondition.firm,
      RacePace.middle,
    )..start();
    while (!controller.isFinished) {
      controller.tick(.05);
    }

    expect(controller.ranking.first.horse.style, '逃げ');
    controller.dispose();
  });

  test('standard mode gives a closer a visible late run', () {
    const horses = [
      Horse(
        gate: 1,
        number: 1,
        name: 'Front runner',
        sexAge: 'M4',
        jockey: 'Front Jockey',
        odds: 2,
        style: '逃げ',
        ability: 88,
      ),
      Horse(
        gate: 2,
        number: 2,
        name: 'Closer',
        sexAge: 'M4',
        jockey: 'Closer Jockey',
        odds: 3,
        style: '追込',
        ability: 88,
      ),
    ];
    const race = Race(
      id: 'style-test',
      venue: 'Tokyo',
      number: 11,
      grade: 'G1',
      name: 'Style test',
      course: 'Turf 2000m',
      starters: 2,
      startTime: '15:40',
      weather: 'Fine',
      horses: horses,
    );
    final controller = RaceController(
      race,
      TrackCondition.firm,
      RacePace.middle,
    )..start();

    while (controller.runners.every((runner) => runner.progress < .55)) {
      controller.tick(.05);
    }
    final escape = controller.runners.singleWhere(
      (runner) => runner.horse.number == 1,
    );
    final closer = controller.runners.singleWhere(
      (runner) => runner.horse.number == 2,
    );
    expect(escape.progress, greaterThan(closer.progress));

    while (!controller.isFinished) {
      controller.tick(.05);
    }
    expect(controller.ranking.first.horse.number, 2);
    controller.dispose();
  });

  test('調子とトラックバイアスが通常モードの結果に影響する', () {
    const horses = [
      Horse(
        gate: 1,
        number: 1,
        name: '内枠好調馬',
        sexAge: '牡3',
        jockey: '騎手A',
        odds: 2,
        style: '先行',
        ability: 88,
        condition: HorseCondition.excellent,
      ),
      Horse(
        gate: 8,
        number: 18,
        name: '外枠不調馬',
        sexAge: '牡3',
        jockey: '騎手B',
        odds: 2,
        style: '先行',
        ability: 88,
        condition: HorseCondition.poor,
      ),
    ];
    const race = Race(
      id: 'condition-bias-test',
      venue: '東京',
      number: 11,
      grade: 'G1',
      name: '状態補正テスト',
      course: '芝 2,000m',
      starters: 2,
      startTime: '15:40',
      weather: '晴',
      horses: horses,
    );
    final controller = RaceController(
      race,
      TrackCondition.firm,
      RacePace.middle,
      trackBias: TrackBias.inside,
      horseConditions: const {
        1: HorseCondition.excellent,
        18: HorseCondition.poor,
      },
    )..start();

    while (!controller.isFinished) {
      controller.tick(.05);
    }

    expect(controller.ranking.first.horse.number, 1);
    controller.dispose();
  });

  testWidgets('ダッシュボードを表示する', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SimKeibaApp()));
    await tester.pumpAndSettle();
    expect(find.text('競馬シュミレータR'), findsOneWidget);
    expect(find.text('新潟'), findsOneWidget);
    expect(find.text('札幌'), findsOneWidget);
    expect(find.text('中京'), findsOneWidget);
    expect(find.textContaining('全1レース'), findsOneWidget);
    expect(find.text('MAIN RACE'), findsOneWidget);
    expect(find.text('データ解析準備完了'), findsNothing);
    expect(find.text('札幌記念'), findsOneWidget);
    expect(find.textContaining('16頭'), findsOneWidget);
    await tester.tap(find.text('札幌記念'));
    await tester.pumpAndSettle();
    expect(find.text('札幌記念（G2）'), findsOneWidget);
    expect(find.text('COURSE RECORD'), findsOneWidget);
    expect(find.text('タスカータソルテ'), findsOneWidget);
    expect(find.text('1:58.6'), findsOneWidget);
    expect(find.text('アドマイヤテラ'), findsOneWidget);
    expect(find.textContaining('出走馬・枠順・馬番・オッズはモック表示'), findsOneWidget);
    expect(find.textContaining('直線 266.1m'), findsOneWidget);
    expect(find.text('条件設定'), findsOneWidget);
    await tester.tap(find.text('条件設定'));
    await tester.pumpAndSettle();
    expect(find.text('トラックバイアス'), findsOneWidget);
    expect(find.text('稍重'), findsOneWidget);
    expect(find.text('調子 普通'), findsWidgets);
    expect(find.text('全頭の調子をランダム設定'), findsOneWidget);
    expect(find.text('全頭を普通に戻す'), findsOneWidget);
  });

  testWidgets('スマホ幅で出馬表とレース画面が収まる', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const race = Race(
      id: 'mobile-layout',
      venue: '中京',
      number: 7,
      grade: 'G3',
      name: 'CBC賞',
      course: '芝 1,200m（左）',
      starters: 1,
      startTime: '15:45',
      weather: '晴・良',
      horses: [
        Horse(
          gate: 1,
          number: 1,
          name: 'スマホ表示確認馬',
          sexAge: '牡4',
          jockey: '確認 騎手',
          odds: 3.2,
          style: '先行',
          ability: 90,
        ),
      ],
    );
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SetupScreen(race: race)),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('3Dレースを発走する'), findsOneWidget);

    await tester.ensureVisible(find.text('3Dレースを発走する'));
    await tester.tap(find.text('3Dレースを発走する'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byType(RaceScreen), findsOneWidget);
    expect(find.text('視点1 ズーム'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is CourseProgressPainter,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('予想印モードは全種類未入力なら遷移せずエラーを表示する', (tester) async {
    const horse = Horse(
      gate: 1,
      number: 1,
      name: '未入力馬',
      sexAge: '牡3',
      jockey: 'テスト騎手',
      odds: 2,
      style: '先行',
      ability: 90,
    );
    const race = Race(
      id: 'error-test',
      venue: '東京',
      number: 11,
      grade: 'G1',
      name: '入力エラーテスト',
      course: '芝 2,000m',
      starters: 1,
      startTime: '15:40',
      weather: '晴',
      horses: [horse],
    );
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SetupScreen(race: race)),
      ),
    );

    await tester.tap(find.text('条件設定'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('予想印'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('予想印'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3Dレースを発走する'));
    await tester.pump();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('予想印を確認してください'), findsOneWidget);
    expect(find.text('◎・○・▲・△・☆をすべて設定してください'), findsOneWidget);
    expect(find.text('出馬表に戻る'), findsOneWidget);
    expect(find.byType(RaceScreen), findsNothing);
  });

  test('予想印は各種類を1回だけ設定し、全種類の入力を判定する', () {
    final setup = SetupController();
    setup.setPredictionMark(1, PredictionMark.favorite);
    setup.setPredictionMark(2, PredictionMark.favorite);
    expect(setup.predictionMarks.containsKey(1), isFalse);
    expect(setup.predictionMarks[2], PredictionMark.favorite);
    expect(setup.hasAllPredictionMarks(), isFalse);

    setup.setPredictionMark(1, PredictionMark.second);
    setup.setPredictionMark(3, PredictionMark.third);
    setup.setPredictionMark(4, PredictionMark.fourth);
    setup.setPredictionMark(5, PredictionMark.star);

    expect(setup.hasAllPredictionMarks(), isTrue);
    expect(setup.predictionMarks.values.toSet().length, 5);
    setup.dispose();
  });

  test('調子は全頭普通で始まり、個別変更と一括ランダム設定ができる', () {
    const horses = [
      Horse(
        gate: 1,
        number: 1,
        name: 'A',
        sexAge: '牡3',
        jockey: '騎手A',
        odds: 2,
        style: '先行',
        ability: 90,
      ),
      Horse(
        gate: 1,
        number: 2,
        name: 'B',
        sexAge: '牡3',
        jockey: '騎手B',
        odds: 3,
        style: '差し',
        ability: 88,
      ),
    ];
    final setup = SetupController();
    expect(setup.horseCondition(1), HorseCondition.normal);
    expect(setup.horseCondition(2), HorseCondition.normal);

    setup.setHorseCondition(1, HorseCondition.excellent);
    expect(setup.horseCondition(1), HorseCondition.excellent);

    setup.randomizeHorseConditions(horses);
    expect(setup.horseConditions.keys.toSet(), {1, 2});
    expect(
      setup.horseConditions.values.every(HorseCondition.values.contains),
      isTrue,
    );
    setup.resetHorseConditions();
    expect(setup.horseConditions, isEmpty);
    expect(setup.horseCondition(1), HorseCondition.normal);
    expect(setup.horseCondition(2), HorseCondition.normal);
    setup.dispose();
  });

  testWidgets('レース中に再生倍率を変更できる', (tester) async {
    const horse = Horse(
      gate: 1,
      number: 1,
      name: 'テストホース',
      sexAge: '牡3',
      jockey: 'テスト騎手',
      odds: 2.5,
      style: '先行',
      ability: 90,
      jockeyGender: JockeyGender.female,
    );
    const secondHorse = Horse(
      gate: 2,
      number: 2,
      name: 'テストホース2',
      sexAge: '牡3',
      jockey: 'テスト騎手2',
      odds: 10,
      style: '先行',
      ability: 60,
    );
    const thirdHorse = Horse(
      gate: 3,
      number: 3,
      name: 'テストホース3',
      sexAge: '牡3',
      jockey: 'テスト騎手3',
      odds: 20,
      style: '先行',
      ability: 50,
    );
    const race = Race(
      id: 'test',
      venue: '東京',
      number: 11,
      grade: 'G1',
      name: 'テストレース',
      course: '芝 2,400m',
      starters: 3,
      startTime: '15:40',
      weather: '晴',
      horses: [horse, secondHorse, thirdHorse],
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: RaceScreen(
          race: race,
          condition: TrackCondition.firm,
          pace: RacePace.middle,
          predictionMarks: {1: PredictionMark.favorite},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('レース開始'), findsOneWidget);
    expect(find.text('条件設定に戻る'), findsOneWidget);
    expect(find.text('LIVE 上位3頭'), findsOneWidget);
    expect(find.text('馬場 良'), findsOneWidget);
    expect(find.text('ペース ミドル'), findsOneWidget);
    expect(find.text('バイアス フラット'), findsOneWidget);
    expect(find.text('着順 通常'), findsOneWidget);
    expect(find.text('展開 再現'), findsOneWidget);
    expect(find.text('◎'), findsOneWidget);
    expect(find.text('進行 0m / 2400m'), findsOneWidget);
    expect(find.text('残り 2400m'), findsOneWidget);
    expect(find.text('視点1 ズーム'), findsOneWidget);
    expect(find.text('全体視点に切替'), findsOneWidget);
    await tester.tap(find.text('全体視点に切替'));
    await tester.pump();
    expect(find.text('ズーム視点に切替'), findsOneWidget);
    await tester.tap(find.text('ズーム視点に切替'));
    await tester.pump();
    expect(find.text('0:00.0'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('0:00.0'), findsOneWidget);

    await tester.tap(find.text('レース開始'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('0:00.0'), findsNothing);
    expect(find.textContaining('残り '), findsOneWidget);
    await tester.tap(find.text('視点1 ズーム'));
    await tester.pump();
    expect(find.text('視点2 全体'), findsOneWidget);
    await tester.tap(find.text('視点2 全体'));
    await tester.pump();

    expect(find.text('1×'), findsOneWidget);
    final speedMenu = tester.widget<PopupMenuButton<double>>(
      find.byType(PopupMenuButton<double>),
    );
    speedMenu.onSelected?.call(2);
    await tester.pump();

    expect(find.text('2×'), findsOneWidget);

    final dynamic raceState = tester.state(find.byType(RaceScreen));
    final RaceController resultController =
        raceState.controller as RaceController;
    while (!resultController.isFinished) {
      resultController.tick(.05);
    }
    await tester.pump();
    expect(find.text('テストレース（G1） レース結果'), findsOneWidget);
    expect(find.textContaining('1番人気'), findsOneWidget);
    expect(find.textContaining('単勝 2.5倍'), findsOneWidget);
    expect(find.textContaining('タイム '), findsOneWidget);
    expect(find.textContaining('着差 '), findsNWidgets(2));
    final winnerImage = tester.widget<Image>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/No1_woman.jpg',
      ),
    );
    expect(
      (winnerImage.image as AssetImage).assetName,
      'assets/images/No1_woman.jpg',
    );
  });

  testWidgets('全頭完走後にフィニッシュ演出から結果へ安全に遷移する', (tester) async {
    final horses = List.generate(
      18,
      (index) => Horse(
        gate: (index ~/ 2 + 1).clamp(1, 8),
        number: index + 1,
        name: '完走テスト馬${index + 1}',
        sexAge: '牡3',
        jockey: '騎手${index + 1}',
        odds: 2 + index.toDouble(),
        style: index % 4 == 0 ? '追込' : '先行',
        ability: 90 - index,
      ),
    );
    final race = Race(
      id: 'finish-view-test',
      venue: '東京',
      number: 11,
      grade: 'G1',
      name: '完走表示テスト',
      course: '芝 2,400m',
      starters: 18,
      startTime: '15:40',
      weather: '晴',
      horses: horses,
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: RaceScreen(
            race: race,
            condition: TrackCondition.firm,
            pace: RacePace.middle,
          ),
        ),
      ),
    );
    final dynamic state = tester.state(find.byType(RaceScreen));
    final RaceController raceController = state.controller as RaceController;
    raceController.start();
    while (!raceController.isFinished) {
      raceController.tick(.05);
    }
    await tester.pump();
    expect(find.text('FINISH!'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.textContaining('レース結果'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('再生中は16msごとの描画フレームで馬の位置が更新される', (tester) async {
    const race = Race(
      id: 'smooth-motion-test',
      venue: '東京',
      number: 11,
      grade: 'G1',
      name: '滑らかさテスト',
      course: '芝 2,000m',
      starters: 1,
      startTime: '15:40',
      weather: '晴',
      horses: [
        Horse(
          gate: 1,
          number: 1,
          name: 'テストホース',
          sexAge: '牡3',
          jockey: 'テスト騎手',
          odds: 2,
          style: '先行',
          ability: 90,
        ),
      ],
    );
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: RaceScreen(
            race: race,
            condition: TrackCondition.firm,
            pace: RacePace.middle,
          ),
        ),
      ),
    );
    final dynamic state = tester.state(find.byType(RaceScreen));
    final RaceController raceController = state.controller as RaceController;
    raceController.start();
    final before = raceController.runners.first.progress;
    await tester.pump(const Duration(milliseconds: 16));
    final firstFrame = raceController.runners.first.progress;
    await tester.pump(const Duration(milliseconds: 16));
    final secondFrame = raceController.runners.first.progress;

    expect(firstFrame, greaterThan(before));
    expect(secondFrame, greaterThan(firstFrame));
  });

  test('予想印モードは印の優先順でゴールする', () {
    const horses = [
      Horse(
        gate: 1,
        number: 1,
        name: '対抗馬',
        sexAge: '牡3',
        jockey: '騎手A',
        odds: 2,
        style: '先行',
        ability: 99,
      ),
      Horse(
        gate: 2,
        number: 2,
        name: '単穴馬',
        sexAge: '牡3',
        jockey: '騎手B',
        odds: 3,
        style: '差し',
        ability: 98,
      ),
      Horse(
        gate: 3,
        number: 3,
        name: '本命馬',
        sexAge: '牡3',
        jockey: '騎手C',
        odds: 20,
        style: '追込',
        ability: 70,
      ),
    ];
    const race = Race(
      id: 'marks-test',
      venue: '東京',
      number: 11,
      grade: 'G1',
      name: '予想印テスト',
      course: '芝 2,400m（左）',
      starters: 3,
      startTime: '15:40',
      weather: '晴',
      horses: horses,
    );
    final controller = RaceController(
      race,
      TrackCondition.firm,
      RacePace.middle,
      simulationMode: SimulationMode.predictionOrder,
      predictionMarks: const {
        3: PredictionMark.favorite,
        1: PredictionMark.second,
        2: PredictionMark.third,
      },
    )..start();

    while (controller.runners.every((runner) => runner.progress < .55)) {
      controller.tick(.05);
    }
    final frontRunner = controller.runners.singleWhere(
      (runner) => runner.horse.number == 1,
    );
    final favoriteCloser = controller.runners.singleWhere(
      (runner) => runner.horse.number == 3,
    );
    expect(frontRunner.progress, greaterThan(favoriteCloser.progress));

    while (!controller.isFinished) {
      controller.tick(.05);
    }

    expect(controller.ranking.map((runner) => runner.horse.number), [3, 1, 2]);
    controller.dispose();
  });
}
