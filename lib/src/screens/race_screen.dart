import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import '../providers.dart';
import '../widgets/common.dart';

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

class _RaceScreenState extends State<RaceScreen> {
  late final RaceController controller;
  Timer? timer;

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
    timer = Timer.periodic(
      const Duration(milliseconds: 50),
      (_) => controller.tick(.05),
    );
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    timer?.cancel();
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
                              aerial: controller.aerialView,
                              elapsed: controller.elapsed,
                              leaderNumber: ranking.first.horse.number,
                            ),
                          ),
                        ),
                        Positioned(left: 12, bottom: 12, child: _controls()),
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
                              '視点切替：${controller.aerialView ? '視点2' : '視点1'}',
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
                                            '単勝 ${ranking.first.horse.odds.toStringAsFixed(1)}倍',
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
                                              '単勝 ${ranking[index].horse.odds.toStringAsFixed(1)}倍',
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

  Widget _topBar() => Row(
    children: [
      IconButton.filledTonal(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back),
      ),
      const SizedBox(width: 10),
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
          child: Row(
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

  String _phaseLabel() {
    if (!controller.hasStarted) return 'スタートを待っています';
    final metres = controller.remainingMetres;
    if (metres <= 400) return '最後の直線！';
    if (metres <= 700) return '第4コーナー！';
    if (metres <= 1200) return '向正面';
    return '序盤の攻防';
  }

  Widget _controls() => Container(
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
            controller.aerialView ? '視点2' : '視点1',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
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

class RaceTrackPainter extends CustomPainter {
  const RaceTrackPainter({
    required this.race,
    required this.runners,
    required this.predictionMarks,
    required this.aerial,
    required this.elapsed,
    required this.leaderNumber,
  });
  final Race race;
  final List<RunnerProgress> runners;
  final Map<int, PredictionMark> predictionMarks;
  final bool aerial;
  final double elapsed;
  final int leaderNumber;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0x22FFFFFF), BlendMode.srcOver);
    final profile = _CourseProfile.forRace(race);
    final trackWidth = max(
      240.0,
      min(min(size.width * .94, size.width - 90), 1460.0),
    );
    final trackHeight = min(
      size.height * (aerial ? .70 : .58),
      trackWidth * profile.heightRatio,
    );
    final centre = Offset(size.width / 2, size.height * .43);
    final trackRect = Rect.fromCenter(
      center: centre,
      width: trackWidth,
      height: trackHeight,
    );
    final leaderProgress = runners.fold<double>(
      0,
      (value, runner) => max(value, runner.progress),
    );
    final remainingMetres =
        profile.distanceMeters * (1 - leaderProgress).clamp(0, 1);
    final homestretchProgress = ((400 - remainingMetres) / 400).clamp(0.0, 1.0);
    final zoomFactor = aerial ? 1.0 : 1.38 + homestretchProgress * .37;
    if (zoomFactor > 1) {
      final focus = _stadiumPosition(
        leaderProgress,
        trackRect,
        0,
        profile,
      ).point;
      canvas
        ..save()
        ..clipRect(Offset.zero & size)
        ..translate(centre.dx, centre.dy)
        ..scale(zoomFactor)
        ..translate(-focus.dx, -focus.dy);
    }
    final cornerRadius = trackHeight / 2;
    final stadium = RRect.fromRectAndRadius(
      trackRect,
      Radius.circular(cornerRadius),
    );

    canvas.drawRRect(
      stadium,
      Paint()
        ..color = const Color(0xFF174B48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 90,
    );
    canvas.drawRRect(
      stadium,
      Paint()
        ..color = race.course.contains('芝')
            ? const Color(0xFF9BC994)
            : const Color(0xFFB89A6A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 68,
    );

    final finish = _stadiumPosition(1, trackRect, 0, profile);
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
    final start = _stadiumPosition(0, trackRect, 0, profile);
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
    for (final runner in runners) {
      final laneOffset =
          (runner.horse.number % 6 - 2.5) * 7 + runner.laneOffset * 8;
      final displayProgress = winningTime == null
          ? runner.progress
          : (1 -
                    ((runner.finishTime! - winningTime) *
                            6.86 /
                            profile.distanceMeters)
                        .clamp(0.0, .08))
                .clamp(0.0, 1.0);
      final position = _stadiumPosition(
        displayProgress,
        trackRect,
        laneOffset,
        profile,
      );
      final scale = aerial
          ? .74
          : .61 + (position.point.dy / size.height) * .36;
      final phase = elapsed * 12 + runner.horse.number * .7;
      final bobbedPoint = position.point.translate(0, sin(phase) * 2.2);
      for (var trail = 3; trail >= 1; trail--) {
        final trailPosition = _stadiumPosition(
          max(0, runner.progress - trail * .0045),
          trackRect,
          laneOffset,
          profile,
        );
        canvas.drawCircle(
          trailPosition.point,
          (5 - trail).toDouble(),
          Paint()
            ..color = gateColor(
              runner.horse.gate,
            ).withValues(alpha: .08 * (4 - trail)),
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
    if (zoomFactor > 1) canvas.restore();
  }

  _TrackPosition _stadiumPosition(
    double progress,
    Rect rect,
    double laneOffset,
    _CourseProfile profile,
  ) {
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
    canvas.rotate(angle);
    if (cos(angle) < 0) {
      canvas.scale(1, -1);
    }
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
  });

  final double heightRatio;
  final bool isLeftHanded;
  final double laps;
  final double finishFraction;
  final int distanceMeters;

  factory _CourseProfile.forRace(Race race) {
    final distanceText = race.course.replaceAll(RegExp(r'[^0-9]'), '');
    final distance = int.tryParse(distanceText) ?? 2000;
    final isTokyo = race.venue == '東京';
    final isKyotoOuter = race.venue == '京都' && race.course.contains('外');
    final circumference = isTokyo
        ? 2083.1
        : isKyotoOuter
        ? 1894.3
        : 1782.8;

    return _CourseProfile(
      heightRatio: isTokyo
          ? .45
          : isKyotoOuter
          ? .42
          : .47,
      isLeftHanded: race.course.contains('左'),
      laps: distance / circumference,
      finishFraction: .035,
      distanceMeters: distance,
    );
  }
}
