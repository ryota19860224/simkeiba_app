import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';

class Brand extends StatelessWidget {
  const Brand({super.key, this.compact = false, this.foregroundColor});
  final bool compact;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: compact ? 42 : 52,
        height: compact ? 42 : 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: SimKeibaApp.green.withValues(alpha: .7),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: SimKeibaApp.green.withValues(alpha: .22),
              blurRadius: 10,
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(
          'assets/images/app_title_icon.png',
          fit: BoxFit.cover,
        ),
      ),
      const SizedBox(width: 12),
      Text(
        '競馬シュミレータR',
        style: TextStyle(
          color: foregroundColor,
          fontWeight: FontWeight.w900,
          letterSpacing: .5,
          fontSize: compact ? 17 : 22,
        ),
      ),
    ],
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.title, {
    super.key,
    this.subtitle,
    this.foregroundColor,
    this.subtitleColor,
  });
  final String title;
  final String? subtitle;
  final Color? foregroundColor;
  final Color? subtitleColor;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: foregroundColor,
          fontWeight: FontWeight.w900,
        ),
      ),
      if (subtitle != null) ...[
        const SizedBox(height: 4),
        Text(
          subtitle!,
          style: TextStyle(color: subtitleColor ?? const Color(0xFF63756B)),
        ),
      ],
    ],
  );
}

Color gateColor(int gate) => const [
  Color(0xFFF7F7F7), // 1枠 白
  Color(0xFF24272B), // 2枠 黒
  Color(0xFFD93B3B), // 3枠 赤
  Color(0xFF2864C7), // 4枠 青
  Color(0xFFF0CF32), // 5枠 黄
  Color(0xFF299654), // 6枠 緑
  Color(0xFFF07A24), // 7枠 橙
  Color(0xFFE987AF), // 8枠 桃
][(gate - 1).clamp(0, 7)];

Color gateTextColor(int gate) =>
    const {1, 5, 7, 8}.contains(gate) ? const Color(0xFF171A18) : Colors.white;

int gatePatternIndex(int gate, int horseNumber) {
  final firstNumber = gate <= 6
      ? (gate - 1) * 2 + 1
      : gate == 7
      ? 13
      : 16;
  return (horseNumber - firstNumber).clamp(0, 2);
}

Color predictionMarkColor(PredictionMark mark) => switch (mark) {
  PredictionMark.favorite => const Color(0xFFD33F49),
  PredictionMark.second => const Color(0xFF2D63C8),
  PredictionMark.third => const Color(0xFFE08A21),
  PredictionMark.fourth => const Color(0xFF168A55),
  PredictionMark.star => const Color(0xFF8A55C5),
  PredictionMark.none => const Color(0xFF718178),
};

class PredictionMarkBadge extends StatelessWidget {
  const PredictionMarkBadge({
    super.key,
    required this.mark,
    this.size = 24,
    this.fontSize = 15,
  });

  final PredictionMark mark;
  final double size;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: predictionMarkColor(mark).withValues(alpha: .12),
      shape: BoxShape.circle,
      border: Border.all(
        color: predictionMarkColor(mark).withValues(alpha: .7),
      ),
    ),
    child: Text(
      mark.symbol,
      style: TextStyle(
        color: predictionMarkColor(mark),
        fontSize: fontSize,
        height: 1,
        fontWeight: FontWeight.w900,
      ),
    ),
  );
}

class GateNumberBadge extends StatelessWidget {
  const GateNumberBadge({
    super.key,
    required this.gate,
    required this.number,
    this.width = 28,
    this.height = 28,
    this.fontSize = 11,
    this.borderRadius = 7,
  });

  final int gate;
  final int number;
  final double width;
  final double height;
  final double fontSize;
  final double borderRadius;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _GateBadgePainter(
      color: gateColor(gate),
      pattern: gatePatternIndex(gate, number),
      borderRadius: borderRadius,
    ),
    child: SizedBox(
      width: width,
      height: height,
      child: Center(
        child: Text(
          '$number',
          style: TextStyle(
            color: gateTextColor(gate),
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    ),
  );
}

class _GateBadgePainter extends CustomPainter {
  const _GateBadgePainter({
    required this.color,
    required this.pattern,
    required this.borderRadius,
  });

  final Color color;
  final int pattern;
  final double borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rounded = RRect.fromRectAndRadius(
      rect.deflate(pattern == 1 ? 1.5 : .5),
      Radius.circular(borderRadius),
    );
    canvas.drawRRect(rounded, Paint()..color = color);
    if (pattern == 2) {
      canvas.save();
      canvas.clipRRect(rounded);
      final stripe = Paint()
        ..color = (color.computeLuminance() > .35 ? Colors.black : Colors.white)
            .withValues(alpha: .28)
        ..strokeWidth = 2;
      for (var x = -size.height; x < size.width; x += 7) {
        canvas.drawLine(
          Offset(x, size.height),
          Offset(x + size.height, 0),
          stripe,
        );
      }
      canvas.restore();
    }
    canvas.drawRRect(
      rounded,
      Paint()
        ..color = pattern == 1 ? const Color(0xFF111A15) : Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = pattern == 1 ? 3 : 1,
    );
  }

  @override
  bool shouldRepaint(covariant _GateBadgePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.pattern != pattern ||
      oldDelegate.borderRadius != borderRadius;
}
