import 'dart:math';
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../app.dart';
import '../models.dart';
import '../providers.dart';
import '../widgets/common.dart';

double zoomHorizontalDirection(Race race) => race.course.contains('左') ? -1 : 1;
double zoomStartLineRatio(Race race) =>
    zoomHorizontalDirection(race) > 0 ? .18 : .82;
double zoomWaitingHorseRatio(Race race) =>
    zoomHorizontalDirection(race) > 0 ? .12 : .88;

({double start, double finish}) courseMarkerFractions(Race race) {
  final profile = _CourseProfile.forRace(race);
  final direction = profile.isLeftHanded ? -1.0 : 1.0;
  return (
    start: (profile.finishFraction - direction * profile.laps) % 1,
    finish: profile.finishFraction,
  );
}

({bool facesLeft, double tilt}) uprightHorsePose(double travelAngle) {
  final horizontal = cos(travelAngle);
  final vertical = sin(travelAngle);
  final facesLeft = horizontal < 0;
  final uprightTilt = atan2(
    vertical * (facesLeft ? -1 : 1),
    horizontal.abs(),
  ).clamp(-.38, .38);
  return (facesLeft: facesLeft, tilt: uprightTilt);
}

double broadcastHorseOffset(double gapFromLeader, double pathLength) =>
    (gapFromLeader / .14) * pathLength * .34;

double broadcastPathDistance({
  required double leaderRatio,
  required double gapFromLeader,
  required double pathLength,
  required bool isLeftHanded,
}) {
  final leaderDistance =
      pathLength * (isLeftHanded ? 1 - leaderRatio : leaderRatio);
  final followerOffset = broadcastHorseOffset(gapFromLeader, pathLength);
  return leaderDistance + (isLeftHanded ? followerOffset : -followerOffset);
}

double broadcastTravelAngle(double pathAngle, bool isLeftHanded) =>
    pathAngle + (isLeftHanded ? pi : 0);

bool usesLegacyBroadcastProjection(bool aerial) => false;

double raceViewScale(bool aerial) => aerial ? 1 : 2.3;

double animatedRaceViewScale(bool aerial, double elapsed) {
  if (aerial || elapsed <= 2.5) return 1;
  final linear = ((elapsed - 2.5) / 4).clamp(0.0, 1.0);
  final eased = linear * linear * (3 - 2 * linear);
  return 1 + (raceViewScale(false) - 1) * eased;
}

double startingLaneOffset(int index, int runnerCount, double courseWidth) {
  if (runnerCount <= 1) return 0;
  final usableWidth = courseWidth * .82;
  return -usableWidth / 2 + usableWidth * index / (runnerCount - 1);
}

Offset verticalStartingPosition(
  int index,
  int runnerCount,
  Offset centre,
  double formationHeight,
) => Offset(
  centre.dx,
  centre.dy + startingLaneOffset(index, runnerCount, formationHeight),
);

String circledHorseNumber(int number) => number >= 1 && number <= 20
    ? String.fromCharCode(0x245F + number)
    : '$number';

class RaceScreen extends StatefulWidget {
  const RaceScreen({
    super.key,
    required this.race,
    required this.condition,
    required this.pace,
    this.trackBias = TrackBias.flat,
    this.simulationMode = SimulationMode.standard,
    this.randomness = RaceRandomness.reproducible,
    this.predictionMarks = const {},
    this.horseConditions = const {},
  });

  final Race race;
  final TrackCondition condition;
  final RacePace pace;
  final TrackBias trackBias;
  final SimulationMode simulationMode;
  final RaceRandomness randomness;
  final Map<int, PredictionMark> predictionMarks;
  final Map<int, HorseCondition> horseConditions;

  @override
  State<RaceScreen> createState() => _RaceScreenState();
}

class _RaceScreenState extends State<RaceScreen>
    with SingleTickerProviderStateMixin {
  late final RaceController controller;
  late final Ticker frameTicker;
  Duration previousFrame = Duration.zero;

  @override
  void initState() {
    super.initState();
    controller = RaceController(
      widget.race,
      widget.condition,
      widget.pace,
      trackBias: widget.trackBias,
      simulationMode: widget.simulationMode,
      randomness: widget.randomness,
      predictionMarks: Map.unmodifiable(widget.predictionMarks),
      horseConditions: Map.unmodifiable(widget.horseConditions),
    );
    controller.addListener(_refresh);
    frameTicker = createTicker(_onFrame)..start();
  }

  void _onFrame(Duration timestamp) {
    final delta = (timestamp - previousFrame).inMicroseconds / 1000000;
    previousFrame = timestamp;
    if (delta <= 0) return;
    controller.tick(delta.clamp(0.0, .05));
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    frameTicker.dispose();
    controller
      ..removeListener(_refresh)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ranking = controller.ranking;
    return Scaffold(
      backgroundColor: const Color(0xFF030A20),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                    child: _topBar(),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: _raceConditions(),
                  ),
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Image.asset(
                            'assets/images/race_horse_pattern_background.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned.fill(
                          child: CustomPaint(
                            painter: RaceTrackPainter(
                              race: widget.race,
                              runners: controller.runners,
                              predictionMarks: widget.predictionMarks,
                              trackBias: widget.trackBias,
                              aerial: controller.aerialView,
                              elapsed: controller.elapsed,
                              leaderNumber: ranking.first.horse.number,
                            ),
                          ),
                        ),
                        Positioned(
                          top: 10,
                          right: 10,
                          child: _courseProgressMap(),
                        ),
                        Positioned(left: 12, bottom: 12, child: _controls()),
                        if (controller.hasStarted && !controller.isFinished)
                          Positioned(
                            bottom: MediaQuery.sizeOf(context).width < 600
                                ? 76
                                : 14,
                            left: MediaQuery.sizeOf(context).width > 700
                                ? 300
                                : 18,
                            right: 18,
                            child: Center(child: _raceCommentary(ranking)),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                    child: _ranking(ranking),
                  ),
                ],
              ),
            ),
            if (!controller.hasStarted)
              Positioned.fill(
                child: Container(
                  color: const Color(0xB3030A20),
                  alignment: Alignment.center,
                  child: Card(
                    color: const Color(0xF20A1535),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: const BorderSide(color: Color(0xFF18CFEA)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10264A),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: const Color(0xFF55E8FF),
                              ),
                            ),
                            child: Text(
                              '${widget.race.venue} ${widget.race.number}R',
                              style: const TextStyle(
                                color: Color(0xFFD7F8FF),
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                letterSpacing: .8,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            widget.race.displayName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${widget.race.venue}・${widget.race.course}',
                            style: const TextStyle(color: Color(0xFF8FEAFF)),
                          ),
                          const SizedBox(height: 22),
                          FilledButton.icon(
                            onPressed: controller.start,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('レース開始'),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: controller.toggleView,
                            icon: Icon(
                              controller.aerialView
                                  ? Icons.map_outlined
                                  : Icons.videocam,
                            ),
                            label: Text(
                              controller.aerialView ? 'ズーム視点に切替' : '全体視点に切替',
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.arrow_back_rounded),
                            label: const Text('条件設定に戻る'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (controller.isFinished)
              Positioned.fill(
                child: Container(
                  color: const Color(0xD6030A20),
                  alignment: Alignment.center,
                  child: Card(
                    color: const Color(0xFA0A1535),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: const BorderSide(color: Color(0xFFFFC857)),
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height - 40,
                      ),
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10264A),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: const Color(0xFF55E8FF),
                                  ),
                                ),
                                child: Text(
                                  '${widget.race.venue} ${widget.race.number}R',
                                  style: const TextStyle(
                                    color: Color(0xFFD7F8FF),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: .8,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFB77900),
                                      Color(0xFFFFD676),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'FINISH!',
                                  style: TextStyle(
                                    color: Color(0xFF241600),
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${widget.race.displayName} レース結果',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _raceReview(),
                              const SizedBox(height: 12),
                              Container(
                                width: (MediaQuery.sizeOf(context).width - 80)
                                    .clamp(280, 430)
                                    .toDouble(),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF116B43),
                                      Color(0xFF1F9360),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x33116B43),
                                      blurRadius: 14,
                                      offset: Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    const Text(
                                      '1着',
                                      style: TextStyle(
                                        color: Color(0xFFFFD86B),
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    GateNumberBadge(
                                      gate: ranking.first.horse.gate,
                                      number: ranking.first.horse.number,
                                      width: 28,
                                      height: 28,
                                      fontSize: 12,
                                    ),
                                    if (widget.predictionMarks[ranking
                                            .first
                                            .horse
                                            .number]
                                        case final mark?) ...[
                                      const SizedBox(width: 7),
                                      PredictionMarkBadge(mark: mark),
                                    ],
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            ranking.first.horse.name,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          Text(
                                            '${ranking.first.horse.jockey}　'
                                            '${_popularity(ranking.first.horse)}番人気　'
                                            '単勝 ${ranking.first.horse.oddsLabel}倍',
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0xFFD8F1E4),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            'タイム ${_formatRaceTime(ranking.first.finishTime ?? controller.winningTime ?? controller.raceTimeSeconds)}',
                                            style: const TextStyle(
                                              color: Color(0xFFFFD86B),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w900,
                                              fontFeatures: [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      width: 76,
                                      height: 76,
                                      padding: const EdgeInsets.all(3),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFF7DF),
                                        borderRadius: BorderRadius.circular(13),
                                        border: Border.all(
                                          color: const Color(0xFFFFD86B),
                                          width: 2,
                                        ),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(9),
                                        child: Image.asset(
                                          ranking.first.horse.jockeyGender ==
                                                  JockeyGender.female
                                              ? 'assets/images/No1_woman.jpg'
                                              : 'assets/images/No1_man.jpg',
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              for (
                                var index = 1;
                                index < min(3, ranking.length);
                                index++
                              )
                                Container(
                                  width: 300,
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: index == 1
                                        ? const Color(0xFFDCE6EB)
                                        : const Color(0xFFF0D2B8),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: index == 1
                                          ? const Color(0xFF91A5AF)
                                          : const Color(0xFFC98B59),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        '${index + 1}着',
                                        style: TextStyle(
                                          color: index == 1
                                              ? const Color(0xFF364A54)
                                              : const Color(0xFF78401F),
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      GateNumberBadge(
                                        gate: ranking[index].horse.gate,
                                        number: ranking[index].horse.number,
                                        width: 24,
                                        height: 24,
                                        borderRadius: 6,
                                      ),
                                      if (widget.predictionMarks[ranking[index]
                                              .horse
                                              .number]
                                          case final mark?) ...[
                                        const SizedBox(width: 7),
                                        PredictionMarkBadge(
                                          mark: mark,
                                          size: 22,
                                          fontSize: 13,
                                        ),
                                      ],
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              ranking[index].horse.name,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Text(
                                              '${ranking[index].horse.jockey}　'
                                              '${_popularity(ranking[index].horse)}番人気　'
                                              '単勝 ${ranking[index].horse.oddsLabel}倍',
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Color(0xFF506B5E),
                                                fontSize: 11,
                                              ),
                                            ),
                                            Text(
                                              '着差 ${_marginLabel(ranking[index], ranking[index - 1])}',
                                              style: const TextStyle(
                                                color: Color(0xFF7B5A45),
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 20),
                              FilledButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Text('条件設定へ戻る'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _topBar() => LayoutBuilder(
    builder: (context, constraints) {
      final mobile = constraints.maxWidth < 600;
      return Row(
        children: [
          IconButton.filledTonal(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xF20A1535),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF18CFEA)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x5500C8FF),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: mobile
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.race.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.timer_outlined,
                              size: 15,
                              color: Color(0xFF55E8FF),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _formatRaceTime(controller.raceTimeSeconds),
                              style: const TextStyle(
                                color: Color(0xFFD7F8FF),
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${controller.isFinished ? '確定　' : ''}'
                          '${controller.coveredMetres}m / ${controller.distanceMeters}m　残り${controller.remainingMetres}m',
                          style: const TextStyle(
                            color: Color(0xFFFFC857),
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.race.displayName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.timer_outlined,
                          size: 17,
                          color: Color(0xFF55E8FF),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _formatRaceTime(controller.raceTimeSeconds),
                          style: const TextStyle(
                            color: Color(0xFFD7F8FF),
                            fontWeight: FontWeight.w900,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          '${controller.isFinished ? '確定　' : ''}'
                          '進行 ${controller.coveredMetres}m / ${controller.distanceMeters}m',
                          style: const TextStyle(
                            color: Color(0xFFFFC857),
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (MediaQuery.sizeOf(context).width > 600) ...[
                          const SizedBox(width: 18),
                          Text(
                            _phaseLabel(),
                            style: const TextStyle(color: Color(0xFF9BBED0)),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ],
      );
    },
  );

  Widget _raceConditions() => SizedBox(
    width: double.infinity,
    height: 34,
    child: ListView(
      scrollDirection: Axis.horizontal,
      children: [
        _conditionChip(Icons.grass, '馬場', widget.condition.label),
        _conditionChip(Icons.speed, 'ペース', widget.pace.label),
        _conditionChip(
          Icons.swap_horiz_rounded,
          'バイアス',
          widget.trackBias.label,
        ),
        _conditionChip(Icons.flag_outlined, '着順', widget.simulationMode.label),
        _conditionChip(Icons.casino_outlined, '展開', widget.randomness.label),
      ],
    ),
  );

  Widget _conditionChip(IconData icon, String label, String value) => Container(
    margin: const EdgeInsets.only(right: 7),
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: const Color(0xE60A1535),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: const Color(0x8847DDF4)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(0xFF67F5D5)),
        const SizedBox(width: 5),
        Text(
          '$label $value',
          style: const TextStyle(
            color: Color(0xFFD7F8FF),
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );

  String _phaseLabel() {
    if (!controller.hasStarted) return 'スタートを待っています';
    final metres = controller.remainingMetres;
    if (metres <= 400) return '最後の直線！';
    if (metres <= 700) return '第4コーナー！';
    if (metres <= 1200) return '向正面';
    return '序盤の攻防';
  }

  Widget _raceCommentary(List<RunnerProgress> ranking) {
    final leader = ranking.first.horse;
    final remaining = controller.remainingMetres;
    final closer = ranking
        .where(
          (runner) =>
              const {'差し', '追込'}.contains(runner.horse.style) &&
              runner.progress < 1,
        )
        .firstOrNull;
    final message = switch (remaining) {
      > 1600 => '${leader.number}番 ${leader.name}が先手を取ります',
      > 800 => '馬群は向正面へ　先頭は${leader.number}番 ${leader.name}',
      > 400 =>
        closer != null
            ? '外から${closer.horse.number}番 ${closer.horse.name}が進出！'
            : '${leader.number}番 ${leader.name}が先頭で第4コーナー！',
      > 150 =>
        closer != null && closer.horse.number != leader.number
            ? '${leader.number}番が粘る！ ${closer.horse.number}番が猛追！'
            : '${leader.number}番 ${leader.name}、先頭で残り${remaining}m！',
      _ => 'ゴール目前！ ${leader.number}番 ${leader.name}が先頭！',
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: Container(
        key: ValueKey('${remaining ~/ 150}-$message'),
        constraints: const BoxConstraints(maxWidth: 620),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xE6101D3B), Color(0xE60B4760)],
          ),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFF55E8FF)),
          boxShadow: const [
            BoxShadow(color: Color(0x7700C8FF), blurRadius: 18),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.campaign_rounded, color: Color(0xFFFFD676)),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _courseProgressMap() {
    final leaderProgress = controller.runners.fold<double>(
      0,
      (value, runner) => max(value, runner.progress),
    );
    final mobile = MediaQuery.sizeOf(context).width < 600;
    return IgnorePointer(
      child: Container(
        width: mobile ? 132 : 190,
        height: mobile ? 92 : 122,
        padding: const EdgeInsets.fromLTRB(9, 7, 9, 5),
        decoration: BoxDecoration(
          color: const Color(0xE60A1535),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x9938E8CB)),
          boxShadow: const [
            BoxShadow(color: Color(0x55000000), blurRadius: 12),
          ],
        ),
        child: CustomPaint(
          painter: CourseProgressPainter(
            race: widget.race,
            progress: leaderProgress,
          ),
        ),
      ),
    );
  }

  Widget _controls() {
    final mobile = MediaQuery.sizeOf(context).width < 600;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xF20A1535),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF18CFEA)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.filled(
            tooltip: controller.isRunning ? '一時停止' : '再生',
            onPressed: controller.hasStarted ? controller.togglePlayback : null,
            icon: Icon(controller.isRunning ? Icons.pause : Icons.play_arrow),
          ),
          const SizedBox(width: 6),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFD7F8FF),
              padding: const EdgeInsets.symmetric(horizontal: 9),
            ),
            onPressed: controller.toggleView,
            icon: Icon(
              controller.aerialView ? Icons.map_outlined : Icons.videocam,
              size: 20,
            ),
            label: Text(
              mobile
                  ? (controller.aerialView ? '全体' : 'ズーム')
                  : (controller.aerialView ? '視点2 全体' : '視点1 ズーム'),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          if (!mobile && !controller.aerialView) ...[
            const SizedBox(width: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0x3325E6C8),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFF38E8CB)),
              ),
              child: const Text(
                'AUTO',
                style: TextStyle(
                  color: Color(0xFF67F5D5),
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
          const SizedBox(width: 2),
          PopupMenuButton<double>(
            tooltip: '再生倍率',
            position: PopupMenuPosition.over,
            offset: const Offset(0, -190),
            initialValue: controller.playbackSpeed,
            onSelected: controller.setPlaybackSpeed,
            itemBuilder: (context) => [
              for (final speed in const [.5, 1.0, 2.0, 4.0])
                PopupMenuItem(
                  value: speed,
                  child: Row(
                    children: [
                      if (controller.playbackSpeed == speed)
                        const Icon(Icons.check, size: 18)
                      else
                        const SizedBox(width: 18),
                      const SizedBox(width: 8),
                      Text(_speedLabel(speed)),
                    ],
                  ),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.speed, size: 20, color: Color(0xFF55E8FF)),
                  const SizedBox(width: 5),
                  Text(
                    _speedLabel(controller.playbackSpeed),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Icon(
                    Icons.arrow_drop_down,
                    size: 18,
                    color: Color(0xFF8FEAFF),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _speedLabel(double speed) {
    final value = speed == speed.roundToDouble()
        ? speed.toInt().toString()
        : speed.toStringAsFixed(1);
    return '$value×';
  }

  String _formatRaceTime(double seconds) {
    final minutes = seconds ~/ 60;
    final remaining = seconds - minutes * 60;
    return '$minutes:${remaining.toStringAsFixed(1).padLeft(4, '0')}';
  }

  Widget _raceReview() {
    final winner = controller.ranking.first.horse;
    final isFrontRunner = const {'逃げ', '先行'}.contains(winner.style);
    final isCloser = const {'差し', '追込'}.contains(winner.style);
    final paceReview = switch (widget.pace) {
      RacePace.high => 'ハイペースで後方勢に有利',
      RacePace.middle => 'ミドルペースで前後の有利差は小さい',
      RacePace.slow => 'スローペースで前方勢に有利',
    };
    final biasReview = switch (widget.trackBias) {
      TrackBias.flat => 'フラットで枠順の有利差なし',
      TrackBias.inside => '内枠有利のトラックバイアス',
      TrackBias.outside => '外枠有利のトラックバイアス',
    };
    final paceHelped =
        (widget.pace == RacePace.high && isCloser) ||
        (widget.pace == RacePace.slow && isFrontRunner);
    final biasHelped =
        (widget.trackBias == TrackBias.inside && winner.gate <= 4) ||
        (widget.trackBias == TrackBias.outside && winner.gate >= 5);
    final condition =
        widget.horseConditions[winner.number] ?? HorseCondition.normal;
    final paceImpact = paceHelped
        ? .10
        : widget.pace == RacePace.middle
        ? 0.0
        : -.10;
    final outsideRatio = (winner.gate - 1) / 7;
    final biasImpact = switch (widget.trackBias) {
      TrackBias.flat => 0.0,
      TrackBias.inside => ((1 - outsideRatio) - .5) * .1,
      TrackBias.outside => (outsideRatio - .5) * .1,
    };
    final winnerReview = switch ((paceHelped || biasHelped, winner.ability)) {
      (true, _) => '勝ち馬には展開が向き、持ち味を発揮',
      (false, >= 92) => '展開は向かなかったが、能力の高さで押し切った',
      _ when winner.style == '自在' => '展開への対応力とコース適性を発揮',
      _ => '展開の恩恵は小さく、地力で勝利',
    };
    return Container(
      constraints: const BoxConstraints(maxWidth: 430),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xB310264A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x6655E8FF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'レース展開レビュー',
            style: TextStyle(
              color: Color(0xFF55E8FF),
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '・$biasReview\n'
            '・$paceReview\n'
            '・$winnerReview（調子：${condition.label}）',
            style: const TextStyle(
              color: Color(0xFFD7F8FF),
              fontSize: 11,
              height: 1.45,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _impactChip('能力', '${winner.ability}/100'),
              _impactChip(
                '調子',
                '${condition.speedAdjustment >= 0 ? '+' : ''}'
                    '${(condition.speedAdjustment * 1000).toStringAsFixed(2)}%',
              ),
              _impactChip(
                'ペース',
                '${paceImpact >= 0 ? '+' : ''}${(paceImpact * 10).toStringAsFixed(2)}%',
              ),
              _impactChip(
                '枠順',
                '${biasImpact >= 0 ? '+' : ''}${(biasImpact * 10).toStringAsFixed(2)}%',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _impactChip(String label, String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xCC07152F),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: const Color(0x5555E8FF)),
    ),
    child: Text(
      '$label $value',
      style: const TextStyle(
        color: Color(0xFFFFD676),
        fontSize: 10,
        fontWeight: FontWeight.w900,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    ),
  );

  int _popularity(Horse horse) {
    final ordered = [...widget.race.activeHorses]
      ..sort((a, b) {
        final oddsComparison = a.odds.compareTo(b.odds);
        return oddsComparison != 0
            ? oddsComparison
            : a.number.compareTo(b.number);
      });
    return ordered.indexWhere((item) => item.number == horse.number) + 1;
  }

  String _marginLabel(RunnerProgress current, RunnerProgress previous) {
    final difference =
        (current.finishTime ?? controller.raceTimeSeconds) -
        (previous.finishTime ?? controller.raceTimeSeconds);
    if (difference <= .08) return 'ハナ';
    if (difference <= .16) return 'アタマ';
    if (difference <= .28) return 'クビ';
    if (difference <= .42) return '1/2馬身';
    final lengths = (difference / .35).clamp(1, 10);
    final label = lengths < 2 ? '1馬身' : '${lengths.round()}馬身';
    return label;
  }

  Widget _ranking(List<RunnerProgress> ranking) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(14, 11, 14, 13),
    decoration: BoxDecoration(
      color: const Color(0xF20A1535),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFF18CFEA)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x5500C8FF),
          blurRadius: 16,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Row(
            children: [
              const Icon(Icons.leaderboard, size: 18, color: SimKeibaApp.gold),
              const SizedBox(width: 7),
              const Text(
                'LIVE 上位3頭',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xAA10264A),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFF38E8CB)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.straighten,
                      size: 15,
                      color: Color(0xFF67F5D5),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '残り ${controller.remainingMetres}m',
                      style: const TextStyle(
                        color: Color(0xFF67F5D5),
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            for (var index = 0; index < min(3, ranking.length); index++) ...[
              if (index > 0) const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: index == 0
                        ? const Color(0xCC3B2D12)
                        : const Color(0xCC101D3B),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: index == 0
                          ? const Color(0xFFFFC857)
                          : const Color(0x6647DDF4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: index == 0
                              ? const Color(0xFFB77900)
                              : const Color(0xFF9BBED0),
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 8),
                      GateNumberBadge(
                        gate: ranking[index].horse.gate,
                        number: ranking[index].horse.number,
                        width: 28,
                        height: 28,
                      ),
                      if (widget.predictionMarks[ranking[index].horse.number]
                          case final mark?) ...[
                        const SizedBox(width: 6),
                        PredictionMarkBadge(mark: mark, size: 22, fontSize: 13),
                      ],
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              ranking[index].horse.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              ranking[index].horse.jockey,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF9BBED0),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    ),
  );
}

class CourseProgressPainter extends CustomPainter {
  const CourseProgressPainter({required this.race, required this.progress});

  final Race race;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final profile = _CourseProfile.forRace(race);
    final labelHeight = 22.0;
    final rect = Rect.fromLTWH(
      7,
      8,
      size.width - 14,
      max(24, size.height - labelHeight - 12),
    );
    final stadium = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.height / 2),
    );
    canvas.drawRRect(
      stadium,
      Paint()
        ..color = const Color(0xFF173E36)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10,
    );
    canvas.drawRRect(
      stadium,
      Paint()
        ..color = race.course.contains('芝')
            ? const Color(0xFF9BC994)
            : const Color(0xFFB89A6A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );

    final direction = profile.isLeftHanded ? -1.0 : 1.0;
    final currentFraction =
        (profile.finishFraction + direction * (progress - 1) * profile.laps) %
        1;
    final startFraction =
        (profile.finishFraction - direction * profile.laps) % 1;
    final start = _pointAt(startFraction, rect);
    final finish = _pointAt(profile.finishFraction, rect);
    final current = _pointAt(currentFraction, rect);

    canvas
      ..drawCircle(start, 3.5, Paint()..color = const Color(0xFF38E8CB))
      ..drawCircle(finish, 3.5, Paint()..color = const Color(0xFFFF5C70))
      ..drawCircle(
        current,
        7,
        Paint()
          ..color = const Color(0xFFFFD257)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      )
      ..drawCircle(current, 3.2, Paint()..color = Colors.white);

    final distance = profile.distanceMeters;
    final covered = (distance * progress.clamp(0.0, 1.0)).round();
    final textPainter = TextPainter(
      text: TextSpan(
        text: '$covered / ${distance}m',
        style: const TextStyle(
          color: Color(0xFFD7F8FF),
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(size.width - textPainter.width, size.height - 15),
    );
  }

  Offset _pointAt(double fraction, Rect rect) {
    final radius = rect.height / 2;
    final leftCentre = Offset(rect.left + radius, rect.center.dy);
    final rightCentre = Offset(rect.right - radius, rect.center.dy);
    final straight = rightCentre.dx - leftCentre.dx;
    final arc = pi * radius;
    final perimeter = straight * 2 + arc * 2;
    var distance = (fraction % 1) * perimeter;
    if (distance < straight) {
      return Offset(rightCentre.dx - distance, rect.bottom);
    }
    distance -= straight;
    if (distance < arc) {
      final angle = pi / 2 + distance / radius;
      return leftCentre + Offset(cos(angle), sin(angle)) * radius;
    }
    distance -= arc;
    if (distance < straight) {
      return Offset(leftCentre.dx + distance, rect.top);
    }
    distance -= straight;
    final angle = -pi / 2 + distance / radius;
    return rightCentre + Offset(cos(angle), sin(angle)) * radius;
  }

  @override
  bool shouldRepaint(covariant CourseProgressPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.race.id != race.id;
}

class RaceTrackPainter extends CustomPainter {
  const RaceTrackPainter({
    required this.race,
    required this.runners,
    required this.predictionMarks,
    required this.trackBias,
    required this.aerial,
    required this.elapsed,
    required this.leaderNumber,
  });
  final Race race;
  final List<RunnerProgress> runners;
  final Map<int, PredictionMark> predictionMarks;
  final TrackBias trackBias;
  final bool aerial;
  final double elapsed;
  final int leaderNumber;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0x22FFFFFF), BlendMode.srcOver);
    final profile = _CourseProfile.forRace(race);
    if (usesLegacyBroadcastProjection(aerial)) {
      _paintZoomView(canvas, size, profile);
      return;
    }
    final trackWidth = max(
      240.0,
      min(min(size.width * .94, size.width - 90), 1460.0),
    );
    final trackHeight = profile.isStraight
        ? min(size.height * .38, 180.0)
        : min(size.height * .62, trackWidth * profile.heightRatio);
    final centre = Offset(size.width / 2, size.height * .52);
    final trackRect = Rect.fromCenter(
      center: centre,
      width: trackWidth,
      height: trackHeight,
    );
    final leaderProgress = runners.fold<double>(
      0,
      (value, runner) => max(value, runner.progress),
    );
    final zoomScale = animatedRaceViewScale(aerial, elapsed);
    if (zoomScale > 1) {
      final focus = _trackPosition(leaderProgress, trackRect, 0, profile).point;
      canvas
        ..save()
        ..clipRect(Offset.zero & size)
        ..translate(size.width / 2, size.height * .48)
        ..scale(zoomScale)
        ..translate(-focus.dx, -focus.dy);
    }
    final remainingMetres =
        profile.distanceMeters * (1 - leaderProgress).clamp(0, 1);
    final cornerRadius = trackHeight / 2;
    final stadium = RRect.fromRectAndRadius(
      trackRect,
      Radius.circular(cornerRadius),
    );

    final courseStrokeWidth = min(
      150.0,
      max(96.0, min(size.height * .27, trackHeight * .40)),
    );
    if (profile.isStraight) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          trackRect.inflate(12),
          const Radius.circular(24),
        ),
        Paint()..color = const Color(0xFF174B48),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(trackRect, const Radius.circular(16)),
        Paint()..color = const Color(0xFF9BC994),
      );
    } else {
      canvas.drawRRect(
        stadium,
        Paint()
          ..color = const Color(0xFF174B48)
          ..style = PaintingStyle.stroke
          ..strokeWidth = courseStrokeWidth + 22,
      );
      canvas.drawRRect(
        stadium,
        Paint()
          ..color = race.course.contains('芝')
              ? const Color(0xFF9BC994)
              : const Color(0xFFB89A6A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = courseStrokeWidth,
      );
    }

    final finish = _trackPosition(1, trackRect, 0, profile);
    final normal = Offset(
      cos(finish.angle + pi / 2),
      sin(finish.angle + pi / 2),
    );
    canvas.drawLine(
      finish.point - normal * 38,
      finish.point + normal * 38,
      Paint()
        ..color = const Color(0xFFD7F8FF)
        ..strokeWidth = 3,
    );
    _paintLabel(canvas, 'GOAL', finish.point + normal * 44);
    final start = _trackPosition(0, trackRect, 0, profile);
    final startNormal = Offset(
      cos(start.angle + pi / 2),
      sin(start.angle + pi / 2),
    );
    final startOpacity = (1 - elapsed / 2.5).clamp(0.0, 1.0);
    if (startOpacity > 0) {
      canvas.drawLine(
        start.point - startNormal * 28,
        start.point + startNormal * 28,
        Paint()
          ..color = const Color(0xFF168A55).withValues(alpha: startOpacity)
          ..strokeWidth = 3,
      );
      _paintLabel(
        canvas,
        '${profile.distanceMeters}m START',
        start.point + startNormal * 34,
        opacity: startOpacity,
      );
    }

    final allFinished = runners.every((runner) => runner.finishTime != null);
    final winningTime = allFinished
        ? runners.map((runner) => runner.finishTime!).reduce(min)
        : null;
    for (final (runnerIndex, runner) in runners.indexed) {
      final isLateRunner = const {'差し', '追込'}.contains(runner.horse.style);
      final isSurging =
          remainingMetres <= 650 &&
          remainingMetres > 0 &&
          isLateRunner &&
          runner.finishTime == null;
      final naturalLane = (runner.horse.number % 6 - 2.5) * 7;
      final biasShift = switch (trackBias) {
        TrackBias.flat => 0.0,
        TrackBias.inside => -18.0,
        TrackBias.outside => 18.0,
      };
      final spread = trackBias == TrackBias.flat ? 1.0 : .55;
      final normalLaneOffset =
          naturalLane * spread + biasShift + runner.laneOffset * 6;
      // 発走時は全頭をスタートライン上に並べ、加速に合わせて通常の
      // 隊列へ滑らかに収束させる。
      final startFormation = (1 - elapsed / 1.4).clamp(0.0, 1.0);
      final startLane = startingLaneOffset(
        runnerIndex,
        runners.length,
        courseStrokeWidth,
      );
      final laneOffset =
          normalLaneOffset * (1 - startFormation) + startLane * startFormation;
      final displayProgress = winningTime == null
          ? runner.progress
          : (1 -
                    ((runner.finishTime! - winningTime) *
                            6.86 /
                            profile.distanceMeters)
                        .clamp(0.0, .08))
                .clamp(0.0, 1.0);
      final position = _trackPosition(
        displayProgress,
        trackRect,
        laneOffset,
        profile,
      );
      final startScale = min(
        .74,
        max(.42, courseStrokeWidth * .72 / max(1, runners.length) / 12),
      );
      final scale = startScale * startFormation + .74 * (1 - startFormation);
      final phase = elapsed * 12 + runner.horse.number * .7;
      final markerRadius = 15 * startScale;
      final formationHeight = max(
        0.0,
        (courseStrokeWidth - markerRadius * 2 - 8) / .82,
      );
      final formationPoint = verticalStartingPosition(
        runnerIndex,
        runners.length,
        start.point,
        formationHeight,
      );
      final alignedPoint = Offset(
        position.point.dx * (1 - startFormation) +
            formationPoint.dx * startFormation,
        position.point.dy * (1 - startFormation) +
            formationPoint.dy * startFormation,
      );
      final waitingOffset =
          (1 - elapsed / .35).clamp(0.0, 1.0) * 12 * (1 - startFormation);
      final waitingPoint =
          alignedPoint -
          Offset(cos(position.angle), sin(position.angle)) * waitingOffset;
      final bobbedPoint = waitingPoint.translate(0, sin(phase) * 2.2);
      if (isSurging) {
        canvas.drawCircle(
          bobbedPoint,
          24 * scale,
          Paint()
            ..color = const Color(0x4455E8FF)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
      }
      final trailCount = isSurging ? 6 : 3;
      for (var trail = trailCount; trail >= 1; trail--) {
        final trailPosition = _trackPosition(
          max(0, runner.progress - trail * (isSurging ? .0065 : .0045)),
          trackRect,
          laneOffset,
          profile,
        );
        canvas.drawCircle(
          trailPosition.point,
          max(1, (trailCount + 2 - trail) * .9),
          Paint()
            ..color =
                (isSurging
                        ? const Color(0xFF55E8FF)
                        : gateColor(runner.horse.gate))
                    .withValues(alpha: .05 * (trailCount + 1 - trail)),
        );
      }
      _paintHorse(
        canvas,
        bobbedPoint,
        position.angle,
        scale,
        runner.horse.gate,
        runner.horse.number,
        gateColor(runner.horse.gate),
        phase,
        runner.horse.number == leaderNumber,
        predictionMarks[runner.horse.number],
      );
    }
    if (zoomScale > 1) canvas.restore();
  }

  void _paintZoomView(Canvas canvas, Size size, _CourseProfile profile) {
    if (profile.isStraight) {
      _paintLegacyZoomView(canvas, size, profile);
      return;
    }
    final leaderProgress = runners.fold<double>(
      0,
      (value, runner) => max(value, runner.progress),
    );
    final remaining = (profile.distanceMeters * (1 - leaderProgress))
        .clamp(0, profile.distanceMeters)
        .round();
    final courseRect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(courseRect, Paint()..color = const Color(0xFF41904A));
    _paintTurfPattern(canvas, size);

    final referenceRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * .8,
      height: size.height * .65,
    );
    final actualPosition = _trackPosition(
      leaderProgress,
      referenceRect,
      0,
      profile,
    );
    final isCorner = sin(actualPosition.angle).abs() > .24;
    final localCourse = _broadcastCoursePath(size, profile, isCorner);
    final metric = localCourse.computeMetrics().first;
    final surfaceColor = race.course.contains('芝')
        ? const Color(0xFFA8C86B)
        : const Color(0xFFC5A451);
    canvas.drawPath(
      localCourse,
      Paint()
        ..color = const Color(0xFFF3F2DA)
        ..style = PaintingStyle.stroke
        ..strokeWidth = min(190, size.height * .46)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      localCourse,
      Paint()
        ..color = surfaceColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = min(180, size.height * .43)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final travelled = profile.distanceMeters - remaining;
    final leaderRatio = travelled < 150
        ? .12 + travelled / 150 * .52
        : remaining < 400
        ? .64 + (400 - remaining) / 400 * .22
        : .64;
    if (elapsed < 2.8) {
      _paintCourseMarker(
        canvas,
        metric,
        metric.length * .18,
        'START',
        (1 - elapsed / 2.8).clamp(0.0, 1.0),
      );
    }
    if (remaining <= 700) {
      _paintCourseMarker(canvas, metric, metric.length * .91, 'GOAL', 1);
    }

    for (final runner in runners.reversed) {
      final gap = leaderProgress - runner.progress;
      final distance = broadcastPathDistance(
        leaderRatio: leaderRatio,
        gapFromLeader: gap,
        pathLength: metric.length,
        isLeftHanded: profile.isLeftHanded,
      ).clamp(0.0, metric.length);
      final tangent = metric.getTangentForOffset(distance);
      if (tangent == null) continue;
      final naturalLane = (runner.horse.number - 1) % 9 / 8 - .5;
      final biasShift = switch (trackBias) {
        TrackBias.flat => 0.0,
        TrackBias.inside => -.18,
        TrackBias.outside => .18,
      };
      final lane =
          (naturalLane * .82 + biasShift) * min(130, size.height * .30);
      final travelAngle = broadcastTravelAngle(
        tangent.angle,
        profile.isLeftHanded,
      );
      final normal = Offset(-sin(travelAngle), cos(travelAngle));
      final point = tangent.position + normal * lane;
      _paintBroadcastHorse(
        canvas,
        point,
        travelAngle,
        runner,
        elapsed * 8 + runner.horse.number * .7,
      );
    }

    _paintZoomLabel(canvas, const Offset(22, 24), remaining);
    _paintBroadcastMiniMap(canvas, size, profile, leaderProgress);
  }

  Path _broadcastCoursePath(Size size, _CourseProfile profile, bool isCorner) {
    final leftHanded = profile.isLeftHanded;
    if (!isCorner) {
      final y = size.height * .52;
      return Path()
        ..moveTo(leftHanded ? size.width + 70 : -70, y)
        ..lineTo(leftHanded ? -70 : size.width + 70, y);
    }
    final top = size.height * .28;
    final bottom = size.height * .72;
    final bendX = leftHanded ? size.width * .20 : size.width * .80;
    final outerX = leftHanded ? size.width + 90 : -90.0;
    final radius = (bottom - top) / 2;
    final path = Path()..moveTo(outerX, top);
    path.lineTo(bendX, top);
    path.arcToPoint(
      Offset(bendX, bottom),
      radius: Radius.circular(radius),
      clockwise: !leftHanded,
    );
    path.lineTo(outerX, bottom);
    return path;
  }

  void _paintTurfPattern(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x224B6F2A);
    for (var x = 24.0; x < size.width; x += 92) {
      for (var y = 18.0; y < size.height; y += 78) {
        if (((x + y) ~/ 70).isEven) {
          canvas.drawRect(Rect.fromLTWH(x, y, 15, 15), paint);
        }
      }
    }
  }

  void _paintCourseMarker(
    Canvas canvas,
    PathMetric metric,
    double distance,
    String label,
    double opacity,
  ) {
    final tangent = metric.getTangentForOffset(distance);
    if (tangent == null) return;
    final normal = Offset(-sin(tangent.angle), cos(tangent.angle));
    canvas.drawLine(
      tangent.position - normal * 82,
      tangent.position + normal * 82,
      Paint()
        ..color = const Color(0xFFF7F7F2).withValues(alpha: opacity)
        ..strokeWidth = 4,
    );
    _paintMarkerText(
      canvas,
      label,
      tangent.position + normal * 88 - const Offset(18, 0),
      opacity,
    );
  }

  void _paintBroadcastMiniMap(
    Canvas canvas,
    Size size,
    _CourseProfile profile,
    double progress,
  ) {
    final panel = Rect.fromLTWH(size.width - 190, 18, 168, 104);
    canvas.drawRRect(
      RRect.fromRectAndRadius(panel, const Radius.circular(12)),
      Paint()..color = const Color(0xCC174522),
    );
    final miniRect = Rect.fromLTWH(panel.left + 19, panel.top + 18, 130, 60);
    canvas.drawRRect(
      RRect.fromRectAndRadius(miniRect, const Radius.circular(30)),
      Paint()
        ..color = const Color(0xFFDDE8CF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    final marker = _trackPosition(progress, miniRect, 0, profile).point;
    canvas.drawCircle(marker, 6, Paint()..color = const Color(0xFFFF3B4F));
    _paintMarkerText(
      canvas,
      race.course,
      Offset(panel.left + 12, panel.bottom - 19),
      1,
    );
  }

  void _paintBroadcastHorse(
    Canvas canvas,
    Offset point,
    double angle,
    RunnerProgress runner,
    double phase,
  ) {
    final saddle = gateColor(runner.horse.gate);
    final horseColor = runner.horse.number.isEven
        ? const Color(0xFF5B3925)
        : const Color(0xFF8B5933);
    canvas.save();
    canvas.translate(point.dx, point.dy);
    final pose = uprightHorsePose(angle);
    canvas.rotate(pose.tilt);
    if (pose.facesLeft) canvas.scale(-1, 1);
    final stride = sin(phase) * 4.5;
    final body = Paint()
      ..color = horseColor
      ..isAntiAlias = false;
    final dark = Paint()
      ..color = const Color(0xFF332218)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.square
      ..isAntiAlias = false;
    canvas.drawRect(const Rect.fromLTWH(-22, -9, 38, 20), body);
    canvas.drawRect(const Rect.fromLTWH(12, -17, 11, 18), body);
    canvas.drawRect(const Rect.fromLTWH(19, -22, 13, 12), body);
    canvas.drawLine(Offset(-14, 9), Offset(-18 - stride, 25), dark);
    canvas.drawLine(Offset(-4, 9), Offset(1 + stride, 24), dark);
    canvas.drawLine(Offset(10, 8), Offset(15 - stride, 24), dark);
    canvas.drawLine(const Offset(-21, -3), const Offset(-31, -12), dark);
    canvas.drawRect(
      const Rect.fromLTWH(-9, -14, 18, 15),
      Paint()..color = saddle,
    );
    canvas.restore();

    final badge = Rect.fromCenter(
      center: point.translate(0, -31),
      width: 23,
      height: 23,
    );
    canvas.drawRect(badge, Paint()..color = saddle);
    canvas.drawRect(
      badge,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final number = TextPainter(
      text: TextSpan(
        text: '${runner.horse.number}',
        style: TextStyle(
          color: gateTextColor(runner.horse.gate),
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    number.paint(
      canvas,
      badge.center - Offset(number.width / 2, number.height / 2),
    );
  }

  void _paintLegacyZoomView(Canvas canvas, Size size, _CourseProfile profile) {
    final horizontalDirection = zoomHorizontalDirection(race);
    final courseRect = Rect.fromLTRB(
      6,
      size.height * .10,
      size.width - 6,
      size.height * .90,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(courseRect, const Radius.circular(24)),
      Paint()..color = const Color(0xFF174B48),
    );
    final runningRect = courseRect.deflate(12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(runningRect, const Radius.circular(18)),
      Paint()
        ..color = race.course.contains('芝')
            ? const Color(0xFF8FC989)
            : const Color(0xFFB89A6A),
    );

    final railPaint = Paint()
      ..color = const Color(0xFFD9F4DF)
      ..strokeWidth = 3;
    canvas
      ..drawLine(
        Offset(runningRect.left, runningRect.top + 7),
        Offset(runningRect.right, runningRect.top + 7),
        railPaint,
      )
      ..drawLine(
        Offset(runningRect.left, runningRect.bottom - 7),
        Offset(runningRect.right, runningRect.bottom - 7),
        railPaint,
      );

    final leaderProgress = runners.fold<double>(
      0,
      (value, runner) => max(value, runner.progress),
    );
    final left = runningRect.left + 55;
    final right = runningRect.right - 70;
    final laneTop = runningRect.top + 34;
    final laneBottom = runningRect.bottom - 34;
    final remaining = (profile.distanceMeters * (1 - leaderProgress))
        .clamp(0, profile.distanceMeters)
        .round();
    final travelled = profile.distanceMeters - remaining;
    final rightMovingLeaderRatio = travelled < 150
        ? .12 + travelled / 150 * .58
        : remaining < 400
        ? .70 + (400 - remaining) / 400 * .25
        : .70;
    final rightMovingLeaderX = left + (right - left) * rightMovingLeaderRatio;
    final leaderX = horizontalDirection > 0
        ? rightMovingLeaderX
        : left + right - rightMovingLeaderX;

    final startOpacity = (1 - elapsed / 2.8).clamp(0.0, 1.0);
    if (startOpacity > 0) {
      final startX = left + (right - left) * zoomStartLineRatio(race);
      _paintStartLine(
        canvas,
        Offset(startX, runningRect.center.dy),
        runningRect.height - 54,
        startOpacity,
      );
    }
    if (remaining <= 700) {
      _paintGoalPost(
        canvas,
        Offset(
          horizontalDirection > 0 ? right + 24 : left - 24,
          runningRect.center.dy,
        ),
        runningRect.height - 28,
        horizontalDirection,
      );
    }

    _paintZoomLabel(
      canvas,
      Offset(runningRect.left + 18, runningRect.top + 18),
      remaining,
    );

    for (final runner in runners) {
      final gapFromLeader = leaderProgress - runner.progress;
      final naturalLane = (runner.horse.number - 1) % 9 / 8;
      final biasPosition = switch (trackBias) {
        TrackBias.flat => naturalLane,
        TrackBias.inside => naturalLane * .66,
        TrackBias.outside => .34 + naturalLane * .66,
      };
      final point = Offset(
        (leaderX -
                horizontalDirection *
                    broadcastHorseOffset(gapFromLeader, right - left))
            .clamp(left, right),
        laneTop + (laneBottom - laneTop) * biasPosition,
      );
      final phase = elapsed * 8 + runner.horse.number * .7;
      final isSurging =
          remaining <= 650 &&
          remaining > 0 &&
          const {'差し', '追込'}.contains(runner.horse.style);
      if (isSurging) {
        canvas.drawLine(
          point.translate(-horizontalDirection * 42, 0),
          point.translate(-horizontalDirection * 12, 0),
          Paint()
            ..color = const Color(0xAA55E8FF)
            ..strokeWidth = 3,
        );
        canvas.drawCircle(
          point,
          19,
          Paint()
            ..color = const Color(0x4455E8FF)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
        );
      }
      _paintHorse(
        canvas,
        point.translate(0, sin(phase) * 2.4),
        horizontalDirection > 0 ? 0 : pi,
        .78,
        runner.horse.gate,
        runner.horse.number,
        gateColor(runner.horse.gate),
        phase,
        runner.horse.number == leaderNumber,
        predictionMarks[runner.horse.number],
      );
    }
  }

  void _paintStartLine(
    Canvas canvas,
    Offset centre,
    double height,
    double opacity,
  ) {
    final top = centre.dy - height / 2;
    final bottom = centre.dy + height / 2;
    final paint = Paint()
      ..color = const Color(0xFFF7F7F2).withValues(alpha: opacity)
      ..strokeWidth = 4;
    canvas.drawLine(Offset(centre.dx, top), Offset(centre.dx, bottom), paint);
    _paintMarkerText(
      canvas,
      'START',
      Offset(centre.dx - 18, bottom + 8),
      opacity,
    );
  }

  void _paintGoalPost(
    Canvas canvas,
    Offset centre,
    double height,
    double horizontalDirection,
  ) {
    final paint = Paint()
      ..color = const Color(0xFFF7F7F2)
      ..strokeWidth = 5;
    canvas.drawLine(
      Offset(centre.dx, centre.dy - height / 2),
      Offset(centre.dx, centre.dy + height / 2),
      paint,
    );
    final flagPaint = Paint()..color = const Color(0xFFFFD057);
    canvas.drawPath(
      Path()
        ..moveTo(centre.dx, centre.dy - height / 2)
        ..lineTo(
          centre.dx + horizontalDirection * 28,
          centre.dy - height / 2 + 10,
        )
        ..lineTo(centre.dx, centre.dy - height / 2 + 20)
        ..close(),
      flagPaint,
    );
    _paintMarkerText(
      canvas,
      'GOAL',
      Offset(centre.dx - 18, centre.dy + height / 2 + 8),
      1,
    );
  }

  void _paintMarkerText(
    Canvas canvas,
    String text,
    Offset point,
    double opacity,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: const Color(0xFFD7F8FF).withValues(alpha: opacity),
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, point);
  }

  void _paintZoomLabel(Canvas canvas, Offset point, int remaining) {
    final painter = TextPainter(
      text: TextSpan(
        text: '追従カメラ  残り ${remaining}m',
        style: const TextStyle(
          color: Color(0xFFD7F8FF),
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final rect = Rect.fromLTWH(
      point.dx - 8,
      point.dy - 7,
      painter.width + 16,
      painter.height + 14,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(9)),
      Paint()..color = const Color(0xCC07152F),
    );
    painter.paint(canvas, point);
  }

  _TrackPosition _trackPosition(
    double progress,
    Rect rect,
    double laneOffset,
    _CourseProfile profile,
  ) {
    if (profile.isStraight) {
      final startX = rect.left + 34;
      final finishX = rect.right - 34;
      return _TrackPosition(
        Offset(
          startX + (finishX - startX) * progress.clamp(0.0, 1.0),
          rect.center.dy + laneOffset,
        ),
        0,
      );
    }
    final radius = rect.height / 2 + laneOffset;
    final leftCentre = Offset(rect.left + rect.height / 2, rect.center.dy);
    final rightCentre = Offset(rect.right - rect.height / 2, rect.center.dy);
    final straight = rightCentre.dx - leftCentre.dx;
    final arc = pi * radius;
    final perimeter = straight * 2 + arc * 2;
    final direction = profile.isLeftHanded ? -1.0 : 1.0;
    final courseProgress =
        profile.finishFraction + direction * (progress - 1) * profile.laps;
    var distance = (courseProgress % 1) * perimeter;

    if (distance < straight) {
      return _TrackPosition(
        Offset(rightCentre.dx - distance, rect.bottom + laneOffset),
        _travelAngle(pi, direction),
      );
    }
    distance -= straight;
    if (distance < arc) {
      final angle = pi / 2 + distance / radius;
      return _TrackPosition(
        leftCentre + Offset(cos(angle), sin(angle)) * radius,
        _travelAngle(angle + pi / 2, direction),
      );
    }
    distance -= arc;
    if (distance < straight) {
      return _TrackPosition(
        Offset(leftCentre.dx + distance, rect.top - laneOffset),
        _travelAngle(0, direction),
      );
    }
    distance -= straight;
    final angle = -pi / 2 + distance / radius;
    return _TrackPosition(
      rightCentre + Offset(cos(angle), sin(angle)) * radius,
      _travelAngle(angle + pi / 2, direction),
    );
  }

  double _travelAngle(double clockwiseAngle, double direction) =>
      direction > 0 ? clockwiseAngle : clockwiseAngle + pi;

  void _paintHorse(
    Canvas canvas,
    Offset point,
    double angle,
    double scale,
    int gate,
    int number,
    Color saddleColor,
    double phase,
    bool isLeader,
    PredictionMark? predictionMark,
  ) {
    final radius = 15.0 * scale.clamp(.4, 1.15);
    if (predictionMark != null && predictionMark != PredictionMark.none) {
      canvas.drawCircle(
        point,
        radius + 5,
        Paint()
          ..color = predictionMarkColor(predictionMark).withValues(alpha: .8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
    if (isLeader) {
      canvas.drawCircle(
        point,
        radius + 7,
        Paint()
          ..color = const Color(0x66FFD257)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }
    canvas.drawCircle(
      point.translate(1.5, 2.5),
      radius,
      Paint()..color = const Color(0x55000000),
    );
    canvas.drawCircle(point, radius, Paint()..color = const Color(0xFFF8FAF6));
    canvas.drawCircle(
      point,
      radius,
      Paint()
        ..color = saddleColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = gatePatternIndex(gate, number) == 1 ? 4.5 : 3,
    );
    final painter = TextPainter(
      text: TextSpan(
        text: circledHorseNumber(number),
        style: TextStyle(
          color: gate == 2 ? const Color(0xFF111820) : const Color(0xFF10231A),
          fontSize: radius * .95,
          height: 1,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      point - Offset(painter.width / 2, painter.height / 2),
    );
  }

  // ignore: unused_element
  void _paintHorseLegacy(
    Canvas canvas,
    Offset point,
    double angle,
    double scale,
    int gate,
    int number,
    Color saddleColor,
    double phase,
    bool isLeader,
    PredictionMark? predictionMark,
  ) {
    final showPredictionMark =
        predictionMark != null &&
        predictionMark != PredictionMark.none &&
        (!aerial || predictionMark.priority <= PredictionMark.third.priority);
    if (showPredictionMark) {
      canvas.drawCircle(
        point,
        22 * scale,
        Paint()
          ..color = predictionMarkColor(predictionMark).withValues(alpha: .72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }
    if (isLeader) {
      canvas.drawCircle(
        point,
        24 * scale,
        Paint()
          ..color = const Color(0xFFFFC83D).withValues(alpha: .22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
    canvas.save();
    canvas.translate(point.dx, point.dy);
    final pose = uprightHorsePose(angle);
    canvas.rotate(pose.tilt);
    if (pose.facesLeft) canvas.scale(-1, 1);
    canvas.scale(scale);
    canvas.drawOval(
      const Rect.fromLTWH(-17, -7, 36, 17).shift(const Offset(2, 4)),
      Paint()..color = const Color(0x30000000),
    );
    final body = Paint()..color = const Color(0xFF8B542F);
    final dark = Paint()
      ..color = const Color(0xFF5B321E)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;
    canvas.drawOval(const Rect.fromLTWH(-16, -7, 30, 15), body);
    canvas.drawLine(const Offset(11, -4), const Offset(19, -12), dark);
    canvas.drawCircle(const Offset(20, -13), 7, body);
    canvas.drawPath(
      Path()
        ..moveTo(18, -18)
        ..lineTo(20, -24)
        ..lineTo(23, -17)
        ..close(),
      dark,
    );
    canvas.drawLine(const Offset(-15, -3), const Offset(-23, -12), dark);
    final stride = sin(phase) * 7;
    canvas.drawLine(Offset(-12, 5), Offset(-16 - stride, 17), dark);
    canvas.drawLine(Offset(-3, 6), Offset(1 + stride, 17), dark);
    canvas.drawLine(Offset(8, 5), Offset(13 - stride, 16), dark);
    canvas.drawLine(Offset(14, 3), Offset(21 + stride, 13), dark);
    final pattern = gatePatternIndex(gate, number);
    final saddleRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-7, -9, 15, 14),
      const Radius.circular(3),
    );
    canvas.drawRRect(saddleRect, Paint()..color = saddleColor);
    if (pattern == 2) {
      canvas
        ..save()
        ..clipRRect(saddleRect);
      final stripe = Paint()
        ..color = gateTextColor(gate).withValues(alpha: .42)
        ..strokeWidth = 1.5;
      for (var x = -18.0; x < 18; x += 5) {
        canvas.drawLine(Offset(x, 7), Offset(x + 14, -9), stripe);
      }
      canvas.restore();
    }
    canvas.drawRRect(
      saddleRect,
      Paint()
        ..color = pattern == 1 ? const Color(0xFF111A15) : Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = pattern == 1 ? 2.5 : .8,
    );
    canvas.restore();

    final badgePattern = gatePatternIndex(gate, number);
    final badgeRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: point, width: 15, height: 13),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      badgeRect,
      Paint()
        ..color = saddleColor
        ..style = PaintingStyle.fill,
    );
    if (badgePattern == 2) {
      canvas
        ..save()
        ..clipRRect(badgeRect);
      final stripe = Paint()
        ..color = gateTextColor(gate).withValues(alpha: .38)
        ..strokeWidth = 1.5;
      for (var x = point.dx - 18; x < point.dx + 18; x += 5) {
        canvas.drawLine(
          Offset(x, point.dy + 8),
          Offset(x + 15, point.dy - 8),
          stripe,
        );
      }
      canvas.restore();
    }
    canvas.drawRRect(
      badgeRect,
      Paint()
        ..color = badgePattern == 1 ? const Color(0xFF111A15) : Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = badgePattern == 1 ? 2.2 : 1,
    );
    final numberPainter = TextPainter(
      text: TextSpan(
        text: '$number',
        style: TextStyle(
          color: gateTextColor(gate),
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    numberPainter.paint(
      canvas,
      point - Offset(numberPainter.width / 2, numberPainter.height / 2),
    );
    if (showPredictionMark) {
      final markPoint = point + const Offset(11, -12);
      canvas.drawCircle(markPoint, 7, Paint()..color = const Color(0xF7FFFFFF));
      canvas.drawCircle(
        markPoint,
        7,
        Paint()
          ..color = predictionMarkColor(predictionMark)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      final markPainter = TextPainter(
        text: TextSpan(
          text: predictionMark.symbol,
          style: TextStyle(
            color: predictionMarkColor(predictionMark),
            fontSize: 9,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      markPainter.paint(
        canvas,
        markPoint - Offset(markPainter.width / 2, markPainter.height / 2),
      );
    }
  }

  void _paintLabel(
    Canvas canvas,
    String text,
    Offset point, {
    double opacity = 1,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: const Color(0xFFD7F8FF).withValues(alpha: opacity),
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, point);
  }

  @override
  bool shouldRepaint(covariant RaceTrackPainter oldDelegate) => true;
}

class _TrackPosition {
  const _TrackPosition(this.point, this.angle);
  final Offset point;
  final double angle;
}

class _CourseProfile {
  const _CourseProfile({
    required this.heightRatio,
    required this.isLeftHanded,
    required this.laps,
    required this.finishFraction,
    required this.distanceMeters,
    required this.isStraight,
    required this.straightMetres,
    required this.circumferenceMetres,
  });

  final double heightRatio;
  final bool isLeftHanded;
  final double laps;
  final double finishFraction;
  final int distanceMeters;
  final bool isStraight;
  final double straightMetres;
  final double circumferenceMetres;

  factory _CourseProfile.forRace(Race race) {
    final distanceText = race.course.replaceAll(RegExp(r'[^0-9]'), '');
    final distance = int.tryParse(distanceText) ?? 2000;
    final isStraight = race.course.contains('直線');
    final isSapporo = race.venue == '札幌';
    final isNiigata = race.venue == '新潟';
    final isDirt = race.course.contains('ダート');
    final fallbackCircumference = isSapporo
        ? (isDirt ? 1487.0 : 1640.9)
        : isNiigata
        ? (isDirt ? 1472.5 : 2223.0)
        : race.venue == '中京'
        ? (isDirt ? 1530.0 : 1705.9)
        : 2000.0;
    final circumference = race.courseCircumference > 0
        ? race.courseCircumference
        : fallbackCircumference;
    final fallbackStraight = isStraight
        ? 1000.0
        : isSapporo
        ? (isDirt ? 264.3 : 266.1)
        : isNiigata
        ? (isDirt ? 353.9 : 658.7)
        : race.venue == '中京'
        ? (isDirt ? 410.7 : 412.5)
        : 400.0;

    return _CourseProfile(
      heightRatio: isSapporo && isDirt
          ? .56
          : (isSapporo ? .62 : (isDirt ? .54 : .45)),
      isLeftHanded: race.course.contains('左'),
      laps: isStraight ? 1 : distance / circumference,
      finishFraction: isSapporo && isDirt && distance == 1700
          ? .158
          : isSapporo && !isDirt && distance == 2000
          ? (distance - circumference) / circumference
          : isSapporo
          ? .08
          : .035,
      distanceMeters: distance,
      isStraight: isStraight,
      straightMetres: race.courseStraight > 0
          ? race.courseStraight
          : fallbackStraight,
      circumferenceMetres: circumference,
    );
  }
}
