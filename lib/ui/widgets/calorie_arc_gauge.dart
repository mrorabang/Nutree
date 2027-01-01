import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/nutree_theme.dart';

/// 240-degree Nutree-style calorie arc gauge with outer tick marks and knob.
class CalorieArcGauge extends StatelessWidget {
  const CalorieArcGauge({
    super.key,
    required this.consumed,
    required this.target,
    this.size = 200,
  });

  final int consumed;
  final int target;
  final double size;

  @override
  Widget build(BuildContext context) {
    final remaining = target - consumed;
    final over = remaining < 0;
    final progress = target <= 0 ? 0.0 : (consumed / target).clamp(0.0, 1.0);

    return SizedBox(
      width: size,
      height: size * 0.86,
      child: CustomPaint(
        painter: _CalorieArcPainter(
          progress: progress,
          activeColor: over ? NutreeColors.over : NutreeColors.teal,
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  over ? '+${remaining.abs()}' : _formatNumber(remaining),
                  style: TextStyle(
                    fontSize: 38,
                    height: 1.05,
                    fontWeight: FontWeight.w700,
                    color: over ? NutreeColors.over : NutreeColors.ink,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  over ? 'kcal vượt mức' : 'kcal còn lại',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: NutreeColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: NutreeColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Đã nạp ${_formatNumber(consumed)} / ${_formatNumber(target)}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: NutreeColors.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatNumber(int n) {
    final s = n.toString();
    if (s.length <= 3) return s;
    return '${s.substring(0, s.length - 3)}.${s.substring(s.length - 3)}';
  }
}

class _CalorieArcPainter extends CustomPainter {
  _CalorieArcPainter({required this.progress, required this.activeColor});

  final double progress;
  final Color activeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.56);
    final radius = math.min(size.width, size.height) * 0.44;
    const startAngle = 150 * math.pi / 180;
    const sweepTotal = 240 * math.pi / 180;

    // Outer radial ticks (matches Nutree widget / overview gauge)
    const tickCount = 36;
    for (var i = 0; i <= tickCount; i++) {
      final t = i / tickCount;
      final angle = startAngle + sweepTotal * t;
      final isMajor = i % 6 == 0;
      final innerR = radius + 11;
      final outerR = radius + (isMajor ? 18 : 15);
      final p1 = Offset(
        center.dx + math.cos(angle) * innerR,
        center.dy + math.sin(angle) * innerR,
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * outerR,
        center.dy + math.sin(angle) * outerR,
      );
      final tickPaint = Paint()
        ..color = t <= progress
            ? activeColor.withValues(alpha: isMajor ? 0.9 : 0.55)
            : const Color(0x332D2926)
        ..strokeWidth = isMajor ? 2.0 : 1.3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p1, p2, tickPaint);
    }

    // Track arc
    final trackPaint = Paint()
      ..color = const Color(0xFFECEAE4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepTotal,
      false,
      trackPaint,
    );

    // Active progress arc
    final activeSweep = sweepTotal * progress;
    if (activeSweep > 0.001) {
      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        activeSweep,
        false,
        activePaint,
      );
    }

    // Knob circle at current progress angle
    final knobAngle = startAngle + activeSweep;
    final knobPos = Offset(
      center.dx + math.cos(knobAngle) * radius,
      center.dy + math.sin(knobAngle) * radius,
    );
    canvas.drawCircle(
      knobPos,
      8.5,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      knobPos,
      8.5,
      Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
  }

  @override
  bool shouldRepaint(covariant _CalorieArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.activeColor != activeColor;
}

class MiniScoreRing extends StatelessWidget {
  const MiniScoreRing({super.key, required this.score, this.size = 44});

  final int score;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = score >= 70
        ? NutreeColors.teal
        : score >= 45
            ? NutreeColors.fat
            : NutreeColors.protein;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: (score / 100).clamp(0.0, 1.0),
              strokeWidth: 4.5,
              backgroundColor: const Color(0xFFE6E3DB),
              color: color,
              strokeCap: StrokeCap.round,
            ),
          ),
          Text(
            '$score',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: NutreeColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class BmiRangeBar extends StatelessWidget {
  const BmiRangeBar({super.key, required this.bmi});
  final double bmi;

  @override
  Widget build(BuildContext context) {
    // Map BMI 15..35 to 0..1
    final pos = ((bmi - 15.0) / 20.0).clamp(0.02, 0.98);

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final knobX = pos * w;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 24,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 18,
                        child: Container(
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF5B9CF6),
                            borderRadius: BorderRadius.horizontal(
                              left: Radius.circular(999),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        flex: 32,
                        child: Container(
                          height: 8,
                          color: const Color(0xFF28B884),
                        ),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        flex: 25,
                        child: Container(
                          height: 8,
                          color: const Color(0xFFF5B727),
                        ),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        flex: 25,
                        child: Container(
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEB5769),
                            borderRadius: BorderRadius.horizontal(
                              right: Radius.circular(999),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    left: (knobX - 9).clamp(0.0, w - 18),
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: NutreeColors.teal,
                          width: 3.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x22000000),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Thiếu cân',
                    style: TextStyle(fontSize: 10, color: NutreeColors.inkMuted)),
                Text('Bình thường',
                    style: TextStyle(fontSize: 10, color: NutreeColors.inkMuted)),
                Text('Thừa cân',
                    style: TextStyle(fontSize: 10, color: NutreeColors.inkMuted)),
                Text('Béo phì',
                    style: TextStyle(fontSize: 10, color: NutreeColors.inkMuted)),
              ],
            ),
          ],
        );
      },
    );
  }
}
