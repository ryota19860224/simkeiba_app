import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

const raceDataApiUrl = String.fromEnvironment('RACE_DATA_URL');

class RaceDataSourceNotConfigured implements Exception {
  const RaceDataSourceNotConfigured();

  @override
  String toString() => '実データAPIが設定されていません';
}

class RaceDataRepository {
  RaceDataRepository({http.Client? client, String? endpoint})
    : client = client ?? http.Client(),
      endpoint = endpoint ?? raceDataApiUrl;

  final http.Client client;
  final String endpoint;
  RaceMeeting? _latest;

  Future<RaceMeeting> load() async {
    if (_latest != null) return _latest!;
    final source = await rootBundle.loadString('assets/data/races.json');
    return RaceMeeting.fromJson(jsonDecode(source) as Map<String, dynamic>);
  }

  Future<RaceMeeting> refresh() async {
    if (endpoint.trim().isEmpty) throw const RaceDataSourceNotConfigured();
    final uri = Uri.parse(endpoint).replace(
      queryParameters: {
        ...Uri.parse(endpoint).queryParameters,
        '_ts': DateTime.now().millisecondsSinceEpoch.toString(),
      },
    );
    final response = await client.get(
      uri,
      headers: const {'Accept': 'application/json'},
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('データAPI応答エラー: ${response.statusCode}');
    }
    _latest = RaceMeeting.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
    return _latest!;
  }

  void dispose() => client.close();
}

final raceDataRepositoryProvider = Provider<RaceDataRepository>((ref) {
  final repository = RaceDataRepository();
  ref.onDispose(repository.dispose);
  return repository;
});

final meetingProvider = FutureProvider<RaceMeeting>((ref) async {
  return ref.watch(raceDataRepositoryProvider).load();
});

final setupProvider = ChangeNotifierProvider<SetupController>(
  (ref) => SetupController(),
);

class SetupController extends ChangeNotifier {
  SetupController({Random? random}) : _conditionRandom = random ?? Random();

  final Random _conditionRandom;
  TrackCondition condition = TrackCondition.firm;
  RacePace pace = RacePace.middle;
  TrackBias trackBias = TrackBias.flat;
  SimulationMode simulationMode = SimulationMode.standard;
  RaceRandomness randomness = RaceRandomness.variable;
  final Map<int, PredictionMark> predictionMarks = {};
  final Map<int, HorseCondition> horseConditions = {};

  void setCondition(TrackCondition value) {
    condition = value;
    notifyListeners();
  }

  void setPace(RacePace value) {
    pace = value;
    notifyListeners();
  }

  void setTrackBias(TrackBias value) {
    trackBias = value;
    notifyListeners();
  }

  HorseCondition horseCondition(int horseNumber) =>
      horseConditions[horseNumber] ?? HorseCondition.normal;

  void setHorseCondition(int horseNumber, HorseCondition value) {
    horseConditions[horseNumber] = value;
    notifyListeners();
  }

  void randomizeHorseConditions(Iterable<Horse> horses) {
    for (final horse in horses) {
      horseConditions[horse.number] = HorseCondition
          .values[_conditionRandom.nextInt(HorseCondition.values.length)];
    }
    notifyListeners();
  }

  void resetHorseConditions() {
    horseConditions.clear();
    notifyListeners();
  }

  void setSimulationMode(SimulationMode value) {
    simulationMode = value;
    notifyListeners();
  }

  void setRandomness(RaceRandomness value) {
    randomness = value;
    notifyListeners();
  }

  void setPredictionMark(int horseNumber, PredictionMark mark) {
    if (mark == PredictionMark.none) {
      predictionMarks.remove(horseNumber);
    } else {
      predictionMarks.removeWhere(
        (number, current) => current == mark && number != horseNumber,
      );
      predictionMarks[horseNumber] = mark;
    }
    notifyListeners();
  }

  bool hasAllPredictionMarks([Iterable<Horse>? horses]) {
    final activeNumbers = horses
        ?.where((horse) => !horse.isWithdrawn)
        .map((horse) => horse.number)
        .toSet();
    final activeMarks = predictionMarks.entries
        .where(
          (entry) => activeNumbers == null || activeNumbers.contains(entry.key),
        )
        .map((entry) => entry.value);
    return PredictionMark.values
        .where((mark) => mark != PredictionMark.none)
        .every(activeMarks.contains);
  }
}

class RunnerProgress {
  RunnerProgress(this.horse);
  final Horse horse;
  double progress = 0;
  double laneOffset = 0;
  double speedNoise = 0;
  double noiseTarget = 0;
  double noiseChangeIn = 0;
  double? finishTime;
}

class RaceController extends ChangeNotifier {
  RaceController(
    this.race,
    this.condition,
    this.pace, {
    this.trackBias = TrackBias.flat,
    this.simulationMode = SimulationMode.standard,
    this.randomness = RaceRandomness.reproducible,
    this.predictionMarks = const {},
    this.horseConditions = const {},
  }) : runners = race.activeHorses.map(RunnerProgress.new).toList(),
       _random = randomness == RaceRandomness.reproducible
           ? Random(2400)
           : Random();

  final Race race;
  final TrackCondition condition;
  final RacePace pace;
  final TrackBias trackBias;
  final SimulationMode simulationMode;
  final RaceRandomness randomness;
  final Map<int, PredictionMark> predictionMarks;
  final Map<int, HorseCondition> horseConditions;
  final List<RunnerProgress> runners;
  final Random _random;
  bool isRunning = false;
  bool hasStarted = false;
  bool isFinished = false;
  bool aerialView = false;
  double elapsed = 0;
  double playbackSpeed = 1;

  int get distanceMeters {
    final value = race.course.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(value) ?? 2400;
  }

  double get raceTimeSeconds => elapsed * (distanceMeters / 330);

  double? get winningTime {
    final times =
        runners.map((runner) => runner.finishTime).whereType<double>().toList()
          ..sort();
    return times.isEmpty ? null : times.first;
  }

  List<RunnerProgress> get ranking => [...runners]
    ..sort((a, b) {
      if (a.finishTime != null && b.finishTime != null) {
        return a.finishTime!.compareTo(b.finishTime!);
      }
      if (a.finishTime != null) return -1;
      if (b.finishTime != null) return 1;
      return b.progress.compareTo(a.progress);
    });

  int get remainingMetres {
    final leader = runners.fold<double>(
      0,
      (value, runner) => max(value, runner.progress),
    );
    return max(0, (distanceMeters * (1 - leader)).round());
  }

  int get coveredMetres => distanceMeters - remainingMetres;

  void tick(double seconds) {
    if (!isRunning || isFinished) return;
    final effectiveSeconds = seconds * playbackSpeed;
    final previousRaceTime = raceTimeSeconds;
    elapsed += effectiveSeconds;
    final raceTimeIncrement = raceTimeSeconds - previousRaceTime;
    final racePhase = runners.fold<double>(
      0,
      (leaderProgress, runner) => max(leaderProgress, runner.progress),
    );
    for (final runner in runners) {
      final previousProgress = runner.progress;
      final isPredictionMode = simulationMode == SimulationMode.predictionOrder;
      final ability = runner.horse.ability / 100;
      final styleBoost =
          _styleBoost(runner.horse.style, racePhase) +
          _courseStyleBoost(runner.horse.style);
      final conditionBoost =
          (horseConditions[runner.horse.number] ?? HorseCondition.normal)
              .speedAdjustment;
      final biasBoost = _trackBiasBoost(runner.horse.gate);
      if (!isPredictionMode) {
        runner.noiseChangeIn -= effectiveSeconds;
        if (runner.noiseChangeIn <= 0) {
          runner.noiseTarget = (_random.nextDouble() - .5) * .0018;
          runner.noiseChangeIn = .35 + _random.nextDouble() * .55;
        }
        final noiseBlend = 1 - exp(-effectiveSeconds * 4.2);
        runner.speedNoise +=
            (runner.noiseTarget - runner.speedNoise) * noiseBlend;
      }
      final noiseSpeed = isPredictionMode ? 0.0 : runner.speedNoise;
      final speed = isPredictionMode
          ? _predictionSpeed(
              runner,
              racePhase,
              styleBoost + conditionBoost + biasBoost,
            )
          : .038 + ability * .008 + styleBoost + conditionBoost + biasBoost;
      runner.progress = min(
        1,
        runner.progress + effectiveSeconds * (speed + noiseSpeed),
      );
      if (previousProgress < 1 && runner.progress >= 1) {
        final progressIncrement = runner.progress - previousProgress;
        final crossingFraction = progressIncrement <= 0
            ? 1.0
            : ((1 - previousProgress) / progressIncrement).clamp(0.0, 1.0);
        // Crossing time is interpolated within this animation tick. The tiny
        // horse-number offset is only a deterministic tie-breaker and is far
        // below the precision shown in the UI.
        runner.finishTime =
            previousRaceTime +
            raceTimeIncrement * crossingFraction +
            runner.horse.number * 0.000001;
      }
      runner.laneOffset = sin(elapsed * 2.4 + runner.horse.number) * .12;
    }
    if (runners.every((runner) => runner.progress >= 1)) {
      isFinished = true;
      isRunning = false;
    }
    notifyListeners();
  }

  int _predictionRank(int horseNumber) {
    final ordered = [...race.activeHorses]
      ..sort((a, b) {
        final aMark = predictionMarks[a.number];
        final bMark = predictionMarks[b.number];
        final aPriority = aMark?.priority ?? 100;
        final bPriority = bMark?.priority ?? 100;
        final markComparison = aPriority.compareTo(bPriority);
        if (markComparison != 0) return markComparison;
        return a.odds.compareTo(b.odds);
      });
    return ordered.indexWhere((horse) => horse.number == horseNumber);
  }

  double _predictionSpeed(
    RunnerProgress runner,
    double racePhase,
    double styleBoost,
  ) {
    final rank = _predictionRank(runner.horse.number);
    if (racePhase < .68) {
      return .050 + styleBoost * .72;
    }

    final desiredProgress = racePhase - rank * .006;
    final correction = ((desiredProgress - runner.progress) * .55).clamp(
      -.018,
      .022,
    );
    final finishOrderBias = (racePhase > .90 ? .0045 : .0025) - rank * .0012;
    return .050 + correction + finishOrderBias;
  }

  double _styleBoost(String style, double racePhase) {
    final isFrontRunner = const {'逃げ', '先行'}.contains(style);
    final isCloser = const {'差し', '追込'}.contains(style);
    final paceAdjustment = switch (pace) {
      RacePace.high => isCloser ? .0025 : (isFrontRunner ? -.002 : 0),
      RacePace.middle => 0.0,
      RacePace.slow => isFrontRunner ? .002 : (isCloser ? -.002 : 0),
    };
    if (style == '逃げ') {
      return (racePhase < .58 ? .010 : -.006) + paceAdjustment;
    }
    if (style == '先行') {
      return (racePhase < .66 ? .005 : -.0025) + paceAdjustment;
    }
    if (style == '差し') {
      if (racePhase < .52) return -.0045 + paceAdjustment;
      return (racePhase < .70 ? .0015 : .012) + paceAdjustment;
    }
    if (style == '追込') {
      return (racePhase < .64 ? -.008 : .016) + paceAdjustment;
    }
    return (racePhase < .65 ? .001 : .006) + paceAdjustment;
  }

  double _courseStyleBoost(String style) {
    final isSapporoDirt1700 =
        race.venue == '札幌' &&
        race.course.contains('ダート') &&
        distanceMeters == 1700;
    if (!isSapporoDirt1700) return 0;
    if (const {'逃げ', '先行'}.contains(style)) return .0006;
    if (const {'差し', '追込'}.contains(style)) return -.0003;
    return 0;
  }

  double _trackBiasBoost(int gate) {
    if (trackBias == TrackBias.flat) return 0;
    final outsideRatio = (gate - 1) / 7;
    final direction = trackBias == TrackBias.inside
        ? 1 - outsideRatio
        : outsideRatio;
    return (direction - .5) * .001;
  }

  void togglePlayback() {
    if (hasStarted && !isFinished) isRunning = !isRunning;
    notifyListeners();
  }

  void start() {
    if (hasStarted || isFinished) return;
    hasStarted = true;
    isRunning = true;
    notifyListeners();
  }

  void toggleView() {
    aerialView = !aerialView;
    notifyListeners();
  }

  void setPlaybackSpeed(double value) {
    playbackSpeed = value;
    notifyListeners();
  }
}
