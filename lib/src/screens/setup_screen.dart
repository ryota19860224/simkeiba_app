import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app.dart';
import '../models.dart';
import '../providers.dart';
import '../widgets/common.dart';
import 'bet_screen.dart';
import 'race_screen.dart';

class SetupScreen extends ConsumerWidget {
  const SetupScreen({super.key, required this.race});
  final Race race;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setup = ref.watch(setupProvider);
    return Scaffold(
      backgroundColor: const Color(0xFF030A20),
      appBar: AppBar(
        backgroundColor: const Color(0xF207102B),
        foregroundColor: Colors.white,
        title: const Brand(compact: true),
      ),
      bottomNavigationBar: ColoredBox(
        color: const Color(0xF207102B),
        child: SafeArea(
          minimum: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final mobile = constraints.maxWidth < 560;
              final betButton = OutlinedButton.icon(
                icon: const Icon(Icons.confirmation_number_outlined),
                label: const Text('馬券を選ぶ'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => BetScreen(race: race)),
                ),
              );
              final raceButton = FilledButton.icon(
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('3Dレースを発走する'),
                onPressed: () {
                  if (setup.simulationMode == SimulationMode.predictionOrder &&
                      !setup.hasAllPredictionMarks(race.activeHorses)) {
                    _showPredictionMarkError(context);
                    return;
                  }
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => RaceScreen(
                        race: race,
                        condition: setup.condition,
                        pace: setup.pace,
                        trackBias: setup.trackBias,
                        simulationMode: setup.simulationMode,
                        randomness: setup.randomness,
                        predictionMarks: Map.unmodifiable(
                          setup.predictionMarks,
                        ),
                        horseConditions: Map.unmodifiable(
                          setup.horseConditions,
                        ),
                      ),
                    ),
                  );
                },
              );
              if (mobile) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(width: double.infinity, child: raceButton),
                    const SizedBox(height: 8),
                    SizedBox(width: double.infinity, child: betButton),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: betButton),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: raceButton),
                ],
              );
            },
          ),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/setup_neon_background.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(child: ColoredBox(color: Color(0x33030A20))),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 850;
              final table = _HorseTable(race: race, setup: setup);
              final settings = _Settings(race: race, setup: setup);
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _RaceHeader(race: race, wide: false),
                        if (race.courseCircumference > 0) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _CourseDatum(
                                icon: Icons.sync,
                                label: race.courseDataLabel,
                              ),
                              _CourseDatum(
                                icon: Icons.swap_horiz,
                                label: '幅員 ${race.courseWidth}',
                              ),
                            ],
                          ),
                        ],
                        if (race.entryOrderProvisional) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xCC3A2A12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFFFC857),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  color: Color(0xFFFFD676),
                                  size: 18,
                                ),
                                SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    '出馬表確定前のため、出走馬・枠順・馬番・オッズはモック表示です',
                                    style: TextStyle(
                                      color: Color(0xFFFFE7A8),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        SizedBox(
                          width: wide ? 280 : double.infinity,
                          child: FilledButton.tonalIcon(
                            onPressed: () =>
                                _showConditionSettings(context, settings),
                            icon: const Icon(Icons.tune_rounded),
                            label: const Text('条件設定'),
                            style: FilledButton.styleFrom(
                              foregroundColor: const Color(0xFF031426),
                              backgroundColor: const Color(0xFF67F5D5),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        table,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

Future<void> _showConditionSettings(BuildContext context, Widget settings) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FractionallySizedBox(
        heightFactor: .9,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
          decoration: const BoxDecoration(
            color: Color(0xFF07102B),
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            border: Border(top: BorderSide(color: Color(0xFF18CFEA))),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF668A9C),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const SizedBox(width: 48),
                  const Expanded(
                    child: Text(
                      '条件設定',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Expanded(
                child: SingleChildScrollView(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: settings,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

class _CourseDatum extends StatelessWidget {
  const _CourseDatum({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width - 32,
    ),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xAA10264A),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: const Color(0x6655E8FF)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(0xFF55E8FF)),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFFD7F8FF),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

Future<void> _showPredictionMarkError(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: const BoxDecoration(
                color: Color(0xFFFFF2D4),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.fact_check_outlined,
                color: Color(0xFFB77900),
                size: 30,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              '予想印を確認してください',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 9),
            const Text(
              '◎・○・▲・△・☆をすべて設定してください',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF63756B),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('出馬表に戻る'),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);

class _RaceHeader extends StatelessWidget {
  const _RaceHeader({required this.race, required this.wide});

  final Race race;
  final bool wide;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final title = SectionTitle(
        race.displayName,
        subtitle:
            '${race.venue} ${race.number}R　${race.course}　${race.startTime}発走',
        foregroundColor: Colors.white,
        subtitleColor: const Color(0xFF8FEAFF),
      );
      final content = constraints.maxWidth < 620
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: _CourseRecord(race: race),
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: title),
                const SizedBox(width: 20),
                _CourseRecord(race: race),
              ],
            );
      if (!wide) return content;
      return Row(
        children: [
          Expanded(flex: 3, child: content),
          const SizedBox(width: 16),
          const SizedBox(width: 320),
        ],
      );
    },
  );
}

class _Settings extends StatelessWidget {
  const _Settings({required this.race, required this.setup});
  final Race race;
  final SetupController setup;

  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xE60A1535),
    shadowColor: const Color(0xAA00D9FF),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: Color(0xFF18CFEA), width: 1.2),
    ),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'シミュレーション条件',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 20),
          const Text('馬場状態', style: TextStyle(color: Color(0xFF8FEAFF))),
          const SizedBox(height: 8),
          SegmentedButton<TrackCondition>(
            segments: [
              for (final item in TrackCondition.values)
                ButtonSegment(value: item, label: Text(item.label)),
            ],
            selected: {setup.condition},
            onSelectionChanged: (value) => setup.setCondition(value.first),
            style: _neonSegmentedStyle(),
          ),
          const SizedBox(height: 20),
          const Text('想定ペース', style: TextStyle(color: Color(0xFF8FEAFF))),
          const SizedBox(height: 8),
          SegmentedButton<RacePace>(
            segments: [
              for (final item in RacePace.values)
                ButtonSegment(value: item, label: Text(item.label)),
            ],
            selected: {setup.pace},
            onSelectionChanged: (value) => setup.setPace(value.first),
            style: _neonSegmentedStyle(),
          ),
          const SizedBox(height: 18),
          const Text('トラックバイアス', style: TextStyle(color: Color(0xFF8FEAFF))),
          const SizedBox(height: 8),
          SegmentedButton<TrackBias>(
            segments: [
              for (final bias in TrackBias.values)
                ButtonSegment(value: bias, label: Text(bias.label)),
            ],
            selected: {setup.trackBias},
            onSelectionChanged: (value) => setup.setTrackBias(value.first),
            style: _neonSegmentedStyle(),
          ),
          const SizedBox(height: 18),
          const Text('着順モード', style: TextStyle(color: Color(0xFF8FEAFF))),
          const SizedBox(height: 8),
          SegmentedButton<SimulationMode>(
            segments: [
              for (final mode in SimulationMode.values)
                ButtonSegment(
                  value: mode,
                  icon: Icon(
                    mode == SimulationMode.standard
                        ? Icons.auto_graph
                        : Icons.format_list_numbered,
                  ),
                  label: Text(mode.label),
                ),
            ],
            selected: {setup.simulationMode},
            onSelectionChanged: (value) => setup.setSimulationMode(value.first),
            style: _neonSegmentedStyle(),
          ),
          const SizedBox(height: 8),
          Text(
            setup.simulationMode.description,
            style: const TextStyle(fontSize: 11, color: Color(0xFF9BBED0)),
          ),
          const SizedBox(height: 18),
          const Text('展開の再現性', style: TextStyle(color: Color(0xFF8FEAFF))),
          const SizedBox(height: 8),
          SegmentedButton<RaceRandomness>(
            segments: [
              for (final item in RaceRandomness.values)
                ButtonSegment(
                  value: item,
                  icon: Icon(
                    item == RaceRandomness.reproducible
                        ? Icons.replay
                        : Icons.casino_outlined,
                  ),
                  label: Text(item.label),
                ),
            ],
            selected: {setup.randomness},
            onSelectionChanged: (value) => setup.setRandomness(value.first),
            style: _neonSegmentedStyle(),
          ),
          const SizedBox(height: 8),
          Text(
            setup.randomness.description,
            style: const TextStyle(fontSize: 11, color: Color(0xFF9BBED0)),
          ),
          const SizedBox(height: 18),
          const Row(
            children: [
              Icon(Icons.info_outline, size: 17, color: SimKeibaApp.gold),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '条件に応じて脚質と能力値を補正します',
                  style: TextStyle(fontSize: 12, color: Color(0xFF9BBED0)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () =>
                  setup.randomizeHorseConditions(race.activeHorses),
              icon: const Icon(Icons.casino_outlined),
              label: const Text('全頭の調子をランダム設定'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF67F5D5),
                side: const BorderSide(color: Color(0xFF38E8CB)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: setup.resetHorseConditions,
              icon: const Icon(Icons.restart_alt),
              label: const Text('全頭を普通に戻す'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFB9EFFF),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

ButtonStyle _neonSegmentedStyle() => ButtonStyle(
  foregroundColor: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.selected)
        ? const Color(0xFF041425)
        : const Color(0xFFD7F8FF),
  ),
  backgroundColor: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.selected)
        ? const Color(0xFF55E8FF)
        : const Color(0x80111D3D),
  ),
  side: WidgetStateProperty.all(const BorderSide(color: Color(0x8847DDF4))),
);

class _HorseTable extends StatelessWidget {
  const _HorseTable({required this.race, required this.setup});
  final Race race;
  final SetupController setup;

  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xE60A1535),
    shadowColor: const Color(0xAA00D9FF),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: Color(0xFF18CFEA), width: 1.2),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (var i = 0; i < race.horses.length; i++) ...[
          _HorseRow(horse: race.horses[i], setup: setup),
          if (i < race.horses.length - 1)
            const Divider(height: 1, color: Color(0x6647DDF4)),
        ],
      ],
    ),
  );
}

class _CourseRecord extends StatelessWidget {
  const _CourseRecord({required this.race});

  final Race race;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: 310),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xE60A1535),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFF18CFEA)),
      boxShadow: const [BoxShadow(color: Color(0x5500C8FF), blurRadius: 14)],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.timer_outlined, color: Color(0xFF55E8FF), size: 21),
        const SizedBox(width: 9),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'COURSE RECORD',
                style: TextStyle(
                  color: Color(0xFF8FEAFF),
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
              Text(
                race.courseRecordHorse,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          race.courseRecordTime,
          style: const TextStyle(
            color: Color(0xFFFFC857),
            fontSize: 18,
            fontWeight: FontWeight.w900,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}

class _HorseRow extends StatelessWidget {
  const _HorseRow({required this.horse, required this.setup});
  final Horse horse;
  final SetupController setup;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        constraints.maxWidth < 600 ? _mobileRow() : _desktopRow(),
  );

  Widget _desktopRow() => Container(
    margin: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: horse.isWithdrawn
            ? const [Color(0xCC343B47), Color(0xCC1B2029)]
            : horse.number.isEven
            ? const [Color(0xCC102550), Color(0xCC08162F)]
            : const [Color(0xCC171746), Color(0xCC09162F)],
      ),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(
        color: horse.number.isEven
            ? const Color(0xAA18CFEA)
            : const Color(0x999C4DFF),
      ),
      boxShadow: [
        BoxShadow(
          color:
              (horse.number.isEven
                      ? const Color(0xFF00D9FF)
                      : const Color(0xFFB540FF))
                  .withValues(alpha: .12),
          blurRadius: 10,
        ),
      ],
    ),
    child: Row(
      children: [
        _PredictionMarkButton(
          selected: setup.predictionMarks[horse.number],
          onSelected: (mark) {
            if (!horse.isWithdrawn) {
              setup.setPredictionMark(horse.number, mark);
            }
          },
        ),
        const SizedBox(width: 9),
        GateNumberBadge(
          gate: horse.gate,
          number: horse.number,
          width: 38,
          height: 44,
          fontSize: 14,
          borderRadius: 11,
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      horse.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: horse.isWithdrawn
                            ? const Color(0xFF9AA5B1)
                            : Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .1,
                        decoration: horse.isWithdrawn
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                  if (horse.isWithdrawn)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF5B2530),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        '出走取消',
                        style: TextStyle(
                          color: Color(0xFFFFA7B5),
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                ],
              ),
              Row(
                children: [
                  Text(
                    '${horse.sexAge}　${horse.style}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF9BBED0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _HorseConditionButton(
                    condition: setup.horseCondition(horse.number),
                    onSelected: (condition) {
                      if (!horse.isWithdrawn) {
                        setup.setHorseCondition(horse.number, condition);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x3329E6C1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0x6638E8CB)),
                    ),
                    child: Text(
                      horse.affiliation,
                      style: const TextStyle(
                        color: Color(0xFF67F5D5),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      '調 ${horse.trainer}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF9BBED0),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          flex: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                horse.jockey,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFE8FAFF),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${horse.weight.toStringAsFixed(1)}kg',
                style: const TextStyle(color: Color(0xFF9BBED0), fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 58,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6A4710), Color(0xFF2D210C)],
            ),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: const Color(0xFFFFC857)),
            boxShadow: const [
              BoxShadow(color: Color(0x66FFB82E), blurRadius: 8),
            ],
          ),
          child: Text(
            horse.oddsLabel,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFFFD676),
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _mobileRow() => Container(
    margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    padding: const EdgeInsets.fromLTRB(9, 9, 10, 10),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: horse.isWithdrawn
            ? const [Color(0xCC343B47), Color(0xCC1B2029)]
            : horse.number.isEven
            ? const [Color(0xCC102550), Color(0xCC08162F)]
            : const [Color(0xCC171746), Color(0xCC09162F)],
      ),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(
        color: horse.number.isEven
            ? const Color(0xAA18CFEA)
            : const Color(0x999C4DFF),
      ),
    ),
    child: Column(
      children: [
        Row(
          children: [
            _PredictionMarkButton(
              selected: setup.predictionMarks[horse.number],
              onSelected: (mark) {
                if (!horse.isWithdrawn) {
                  setup.setPredictionMark(horse.number, mark);
                }
              },
            ),
            const SizedBox(width: 7),
            GateNumberBadge(
              gate: horse.gate,
              number: horse.number,
              width: 34,
              height: 40,
              fontSize: 13,
              borderRadius: 9,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    horse.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    '${horse.sexAge}　${horse.style}　${horse.jockey}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFB9D6E5),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 7),
            Container(
              width: 52,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF3A2A0C),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFFFFC857)),
              ),
              child: Text(
                horse.oddsLabel,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFFFD676),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            _HorseConditionButton(
              condition: setup.horseCondition(horse.number),
              onSelected: (condition) {
                if (!horse.isWithdrawn) {
                  setup.setHorseCondition(horse.number, condition);
                }
              },
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0x3329E6C1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                horse.affiliation,
                style: const TextStyle(
                  color: Color(0xFF67F5D5),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                '調 ${horse.trainer}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF9BBED0), fontSize: 10),
              ),
            ),
            Text(
              '${horse.weight.toStringAsFixed(1)}kg',
              style: const TextStyle(color: Color(0xFF9BBED0), fontSize: 10),
            ),
          ],
        ),
      ],
    ),
  );
}

Color _conditionColor(HorseCondition condition) => switch (condition) {
  HorseCondition.excellent => const Color(0xFFFF5FA2),
  HorseCondition.good => const Color(0xFF67F5D5),
  HorseCondition.normal => const Color(0xFF8FEAFF),
  HorseCondition.poor => const Color(0xFFFFA05C),
};

class _HorseConditionButton extends StatelessWidget {
  const _HorseConditionButton({
    required this.condition,
    required this.onSelected,
  });

  final HorseCondition condition;
  final ValueChanged<HorseCondition> onSelected;

  @override
  Widget build(BuildContext context) => PopupMenuButton<HorseCondition>(
    tooltip: '調子を変更',
    initialValue: condition,
    onSelected: onSelected,
    itemBuilder: (context) => [
      for (final option in HorseCondition.values)
        PopupMenuItem(
          value: option,
          child: Row(
            children: [
              Icon(
                option == condition
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                size: 17,
                color: _conditionColor(option),
              ),
              const SizedBox(width: 9),
              Text(option.label),
            ],
          ),
        ),
    ],
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: _conditionColor(condition).withValues(alpha: .14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: _conditionColor(condition).withValues(alpha: .55),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '調子 ${condition.label}',
            style: TextStyle(
              color: _conditionColor(condition),
              fontSize: 9,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 2),
          Icon(
            Icons.arrow_drop_down,
            size: 14,
            color: _conditionColor(condition),
          ),
        ],
      ),
    ),
  );
}

class _PredictionMarkButton extends StatelessWidget {
  const _PredictionMarkButton({
    required this.selected,
    required this.onSelected,
  });

  final PredictionMark? selected;
  final ValueChanged<PredictionMark> onSelected;

  @override
  Widget build(BuildContext context) {
    final mark = selected ?? PredictionMark.none;
    return PopupMenuButton<PredictionMark>(
      tooltip: '予想印を設定',
      initialValue: mark,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final option in PredictionMark.values)
          PopupMenuItem(
            value: option,
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Text(
                    option.symbol,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _markColor(option),
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(option.label),
              ],
            ),
          ),
      ],
      child: Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: mark == PredictionMark.none
              ? const Color(0xAA101B38)
              : _markColor(mark).withValues(alpha: .12),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: mark == PredictionMark.none
                ? const Color(0xFF47DDF4)
                : _markColor(mark).withValues(alpha: .45),
          ),
        ),
        child: Text(
          mark.symbol,
          style: TextStyle(
            color: _markColor(mark),
            fontSize: mark == PredictionMark.none ? 12 : 21,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }

  Color _markColor(PredictionMark mark) => predictionMarkColor(mark);
}
