import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models.dart';
import '../providers.dart';
import '../widgets/common.dart';
import 'setup_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String? venue;
  bool isRefreshing = false;

  Future<void> _refreshData() async {
    if (isRefreshing) return;
    setState(() => isRefreshing = true);
    try {
      await ref.read(raceDataRepositoryProvider).refresh();
      ref.invalidate(meetingProvider);
      await ref.read(meetingProvider.future);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('最新のレースデータを取得しました')));
    } on RaceDataSourceNotConfigured {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('実データAPIが未設定です。現在はモックデータを表示しています')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('データを更新できませんでした。再度お試しください')));
    } finally {
      if (mounted) setState(() => isRefreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final meeting = ref.watch(meetingProvider);
    return Scaffold(
      backgroundColor: const Color(0xFF030A20),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/setup_neon_background.png',
              fit: BoxFit.cover,
            ),
          ),
          const Positioned.fill(child: ColoredBox(color: Color(0x55030A20))),
          SafeArea(
            child: meeting.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: Color(0xFF55E8FF)),
              ),
              error: (error, stack) => Center(
                child: Text(
                  'データを読み込めませんでした\n$error',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              data: (data) {
                venue ??= data.venues.first;
                final venueRaces = data.races
                    .where((race) => race.venue == venue)
                    .toList();
                final mainRace = venueRaces.firstWhere(
                  (race) => race.grade.startsWith('G'),
                  orElse: () => venueRaces.last,
                );
                final otherRaces =
                    venueRaces.where((race) => race.id != mainRace.id).toList()
                      ..sort((a, b) => a.number.compareTo(b.number));
                final races = [mainRace, ...otherRaces];
                void openRace(Race race) => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SetupScreen(
                      race: race.horses.isEmpty ? data.races.first : race,
                    ),
                  ),
                );

                return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: _header(context, data)),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
                      sliver: SliverToBoxAdapter(
                        child: SectionTitle(
                          '$venue 開催',
                          subtitle: '${data.weekend}　全${venueRaces.length}レース',
                          foregroundColor: Colors.white,
                          subtitleColor: const Color(0xFF8FEAFF),
                        ),
                      ),
                    ),
                    if (races.isNotEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverToBoxAdapter(
                          child: _HeroRaceCard(
                            race: races.first,
                            onTap: () => openRace(races.first),
                          ),
                        ),
                      ),
                    if (races.length > 1)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                        sliver: SliverLayoutBuilder(
                          builder: (context, constraints) {
                            final columns = constraints.crossAxisExtent > 760
                                ? 2
                                : 1;
                            return SliverGrid(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    childAspectRatio: columns == 2 ? 3.2 : 2.8,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                  ),
                              delegate: SliverChildBuilderDelegate((
                                context,
                                index,
                              ) {
                                final race = races[index + 1];
                                return _CompactRaceCard(
                                  race: race,
                                  onTap: () => openRace(race),
                                );
                              }, childCount: races.length - 1),
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, RaceMeeting data) => Container(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
    decoration: const BoxDecoration(
      color: Color(0xE607102B),
      border: Border(bottom: BorderSide(color: Color(0xFF18CFEA))),
      boxShadow: [BoxShadow(color: Color(0x5500C8FF), blurRadius: 18)],
    ),
    child: Wrap(
      spacing: 24,
      runSpacing: 18,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Brand(foregroundColor: Colors.white),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width - 40,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xB310264A),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFF38E8CB)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_done_outlined,
                    size: 16,
                    color: Color(0xFF67F5D5),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      '最新データ取得済み　${data.updatedAt}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFD7F8FF),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: isRefreshing ? null : _refreshData,
              icon: isRefreshing
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded, size: 18),
              label: Text(isRefreshing ? '取得中…' : '最新データ取得'),
              style: FilledButton.styleFrom(
                foregroundColor: const Color(0xFF031426),
                backgroundColor: const Color(0xFF67F5D5),
              ),
            ),
          ],
        ),
        SizedBox(
          width: (MediaQuery.sizeOf(context).width - 40)
              .clamp(280, 390)
              .toDouble(),
          child: SegmentedButton<String>(
            expandedInsets: EdgeInsets.zero,
            segments: [
              for (final item in data.venues)
                ButtonSegment(
                  value: item,
                  label: Text(item, maxLines: 1, softWrap: false),
                ),
            ],
            selected: {venue!},
            onSelectionChanged: (selection) =>
                setState(() => venue = selection.first),
            style: ButtonStyle(
              foregroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? const Color(0xFF031426)
                    : Colors.white,
              ),
              backgroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? const Color(0xFF55E8FF)
                    : const Color(0x80101B38),
              ),
              side: WidgetStateProperty.all(
                const BorderSide(color: Color(0xFF18CFEA)),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _HeroRaceCard extends StatelessWidget {
  const _HeroRaceCard({required this.race, required this.onTap});
  final Race race;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = _gradeColor(race.grade);
    return Container(
      height: 340,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xF0122854), Color(0xF0081533)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent, width: 1.4),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: .32), blurRadius: 22),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final showMap = constraints.maxWidth > 560;
              return Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _GradeBadge(grade: race.grade),
                            const SizedBox(width: 9),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x33FF4DA6),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: const Color(0xAAFF4DA6),
                                ),
                              ),
                              child: const Text(
                                'MAIN RACE',
                                style: TextStyle(
                                  color: Color(0xFFFF8DC4),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          race.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          '${race.course}　${race.activeStarters}頭　天候 ${race.weather}',
                          style: const TextStyle(color: Color(0xFFB9EFFF)),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            _InfoChip(
                              icon: Icons.schedule,
                              label: '${race.startTime} 発走',
                            ),
                            _InfoChip(
                              icon: Icons.timer_outlined,
                              label:
                                  '${race.courseRecordHorse} ${race.courseRecordTime}',
                            ),
                          ],
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            FilledButton.icon(
                              onPressed: onTap,
                              icon: const Icon(Icons.list_alt),
                              label: const Text('出馬表を見る'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (showMap) ...[
                    const SizedBox(width: 24),
                    SizedBox(
                      width: 230,
                      child: _CourseMiniMap(race: race, accent: accent),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CompactRaceCard extends StatelessWidget {
  const _CompactRaceCard({required this.race, required this.onTap});
  final Race race;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = _gradeColor(race.grade);
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xE60A1535),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: .8)),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: .18), blurRadius: 14),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _GradeBadge(grade: race.grade),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${race.number}R　${race.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '${race.course}　${race.activeStarters}頭',
                      style: const TextStyle(
                        color: Color(0xFF9CCDDD),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${race.startTime} 発走',
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Color(0xFF8FEAFF)),
            ],
          ),
        ),
      ),
    );
  }
}

class _GradeBadge extends StatelessWidget {
  const _GradeBadge({required this.grade});
  final String grade;

  @override
  Widget build(BuildContext context) {
    final color = _gradeColor(grade);
    return Container(
      width: 54,
      height: 54,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color),
      ),
      child: Text(
        grade,
        style: TextStyle(
          color: color,
          fontSize: grade.length > 2 ? 11 : 17,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0x88101C3B),
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: const Color(0x6647DDF4)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: const Color(0xFF55E8FF)),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: Color(0xFFD7F8FF), fontSize: 11),
        ),
      ],
    ),
  );
}

class _CourseMiniMap extends StatelessWidget {
  const _CourseMiniMap({required this.race, required this.accent});
  final Race race;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    height: 150,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xAA071129),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: accent.withValues(alpha: .7)),
    ),
    child: Column(
      children: [
        Expanded(
          child: CustomPaint(
            painter: _MiniCoursePainter(accent, race),
            child: const SizedBox.expand(),
          ),
        ),
        Text(
          race.course.contains('直線')
              ? '芝・直線 1,000m'
              : race.courseCircumference > 0
              ? race.courseDataLabel
              : '${race.venue} COURSE',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF8FEAFF),
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
      ],
    ),
  );
}

class _MiniCoursePainter extends CustomPainter {
  const _MiniCoursePainter(this.accent, this.race);
  final Color accent;
  final Race race;

  @override
  void paint(Canvas canvas, Size size) {
    if (race.course.contains('直線')) {
      final rect = Rect.fromLTWH(12, 24, size.width - 24, 34);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.inflate(7), const Radius.circular(14)),
        Paint()..color = const Color(0xFF193153),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        Paint()..color = accent,
      );
      _miniLabel(canvas, 'START', Offset(rect.left, rect.bottom + 8));
      _miniLabel(canvas, 'GOAL', Offset(rect.right - 27, rect.bottom + 8));
      return;
    }
    final courseWidth = race.venue == '札幌'
        ? min(size.width - 24, (size.height - 20) * 1.65)
        : size.width - 24;
    final rect = Rect.fromLTWH(
      (size.width - courseWidth) / 2,
      10,
      courseWidth,
      size.height - 24,
    );
    final track = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.height / 2),
    );
    canvas.drawRRect(
      track,
      Paint()
        ..color = const Color(0xFF193153)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14,
    );
    canvas.drawRRect(
      track,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _miniLabel(Canvas canvas, String text, Offset point) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Color(0xFFD7F8FF),
          fontSize: 8,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, point);
  }

  @override
  bool shouldRepaint(covariant _MiniCoursePainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.race.id != race.id;
}

Color _gradeColor(String grade) => switch (grade) {
  'G1' => const Color(0xFFFFC857),
  'G2' => const Color(0xFF55E8FF),
  'G3' => const Color(0xFF67F5D5),
  _ => const Color(0xFFB9C9FF),
};
