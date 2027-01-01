import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../state/app_controller.dart';
import '../theme/nutree_theme.dart';

class WaterGlassGrid extends StatelessWidget {
  const WaterGlassGrid({
    super.key,
    required this.waterMl,
    required this.targetMl,
    required this.onTapAddCup,
  });

  final int waterMl;
  final int targetMl;
  final VoidCallback onTapAddCup;

  @override
  Widget build(BuildContext context) {
    const cupSize = 250;
    final totalCups = (targetMl / cupSize).ceil().clamp(8, 12);
    final filledCups = (waterMl / cupSize).floor().clamp(0, totalCups);

    return Wrap(
      spacing: 14,
      runSpacing: 10,
      children: List.generate(totalCups, (index) {
        final filled = index < filledCups;
        final isNext = index == filledCups;
        return GestureDetector(
          onTap: onTapAddCup,
          child: SizedBox(
            width: 34,
            height: 42,
            child: CustomPaint(
              painter: _GlassPainter(filled: filled, showPlus: isNext),
            ),
          ),
        );
      }),
    );
  }
}

class _GlassPainter extends CustomPainter {
  _GlassPainter({required this.filled, required this.showPlus});
  final bool filled;
  final bool showPlus;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(3, 2)
      ..lineTo(size.width - 3, 2)
      ..lineTo(size.width - 7, size.height - 2)
      ..lineTo(7, size.height - 2)
      ..close();

    if (filled) {
      canvas.drawPath(
        path,
        Paint()..color = NutreeColors.water,
      );
    } else {
      canvas.drawPath(
        path,
        Paint()..color = const Color(0xFFFAF8F5),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = NutreeColors.waterLight
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      if (showPlus) {
        final cx = size.width / 2;
        final cy = size.height / 2;
        final p = Paint()
          ..color = NutreeColors.water
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(cx - 4.5, cy), Offset(cx + 4.5, cy), p);
        canvas.drawLine(Offset(cx, cy - 4.5), Offset(cx, cy + 4.5), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GlassPainter old) =>
      old.filled != filled || old.showPlus != showPlus;
}

Future<void> showHydrationModal(BuildContext context, AppController controller) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: NutreeColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _HydrationSheet(controller: controller),
  );
}

class _HydrationSheet extends StatelessWidget {
  const _HydrationSheet({required this.controller});
  final AppController controller;

  static const _drinks = [
    (
      name: 'Nước lọc',
      desc: '250 ml, 100% nước',
      badge: '0 kcal',
      ml: 250,
      caff: 0,
      asset: 'assets/images/hydration/drink-water.png',
    ),
    (
      name: 'Coca/Pepsi Zero',
      desc: '330 ml, 100% nước',
      badge: '0 kcal',
      ml: 330,
      caff: 34,
      asset: 'assets/images/hydration/drink-coke-zero.png',
    ),
    (
      name: 'Nước có ga',
      desc: '250 ml, 100% nước',
      badge: '0 kcal',
      ml: 250,
      caff: 0,
      asset: 'assets/images/hydration/drink-sparkling.png',
    ),
    (
      name: 'Nước dừa tươi',
      desc: '330 ml, bù điện giải',
      badge: '65 kcal',
      ml: 330,
      caff: 0,
      asset: 'assets/images/hydration/drink-coconut.png',
    ),
    (
      name: 'Cà phê đen / đá',
      desc: '200 ml, ~80mg caffeine',
      badge: '5 kcal',
      ml: 200,
      caff: 80,
      asset: 'assets/images/hydration/drink-coffee.png',
    ),
    (
      name: 'Trà xanh / Ô long',
      desc: '250 ml, ~35mg caffeine',
      badge: '0 kcal',
      ml: 250,
      caff: 35,
      asset: 'assets/images/hydration/drink-tea.png',
    ),
    (
      name: 'Điện giải',
      desc: '350 ml, hồi phục vận động',
      badge: '25 kcal',
      ml: 350,
      caff: 0,
      asset: 'assets/images/hydration/drink-electrolyte.png',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final waterMl = controller.summary.waterMl;
        final targetMl = controller.profile.targetWaterMl;
        final pct = targetMl <= 0
            ? 0
            : ((waterMl / targetMl) * 100).round().clamp(0, 200);
        final remain = (targetMl - waterMl).clamp(0, 9999);
        final dateStr =
            DateFormat('dd \'thg\' M').format(controller.selectedDate);

        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          const Text(
                            'Thêm nước',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Ghi nhận cho $dateStr',
                            style: const TextStyle(
                              fontSize: 12,
                              color: NutreeColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: nutreeCardDecoration(),
                  child: Column(
                    children: [
                      Text(
                        '$waterMl ml',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: NutreeColors.water,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: 112,
                        height: 132,
                        decoration: BoxDecoration(
                          color: NutreeColors.waterSoft,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                              color: NutreeColors.waterLight, width: 1.5),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            FractionallySizedBox(
                              heightFactor: (pct / 100).clamp(0.08, 1.0),
                              widthFactor: 1,
                              child: Container(
                                color:
                                    NutreeColors.water.withValues(alpha: 0.78),
                              ),
                            ),
                            Center(
                              child: Text(
                                '$pct%',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: pct > 45
                                      ? Colors.white
                                      : NutreeColors.water,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: NutreeColors.waterSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          remain == 0 ? 'Đã đạt mục tiêu!' : 'còn $remain ml',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: NutreeColors.water,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _pillInfo('Mục tiêu', '$targetMl ml'),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _pillInfo('Cốc', '250 ml'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => controller.addWater(
                      drinkType: 'Nước lọc',
                      volumeMl: 250,
                    ),
                    child: const Text('Thêm 250 ml nước'),
                  ),
                ),
                if (controller.summary.caffeineMg > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Caffeine hôm nay: ${controller.summary.caffeineMg} mg',
                    style: const TextStyle(
                        fontSize: 12, color: NutreeColors.inkMuted),
                  ),
                ],
                const SizedBox(height: 14),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Đồ uống',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 8),
                ..._drinks.map(
                  (d) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: nutreeCardDecoration(radius: 18),
                    child: ListTile(
                      leading: Container(
                        width: 42,
                        height: 42,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: NutreeColors.surfaceSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Image.asset(
                          d.asset,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                              Icons.local_drink,
                              color: NutreeColors.water),
                        ),
                      ),
                      title: Text(d.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 14)),
                      subtitle:
                          Text(d.desc, style: const TextStyle(fontSize: 12)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: NutreeColors.tealSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              d.badge,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: NutreeColors.teal,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton.filledTonal(
                            style: IconButton.styleFrom(
                              backgroundColor: NutreeColors.waterSoft,
                              foregroundColor: NutreeColors.water,
                            ),
                            icon: const Icon(Icons.add),
                            onPressed: () => controller.addWater(
                              drinkType: d.name,
                              volumeMl: d.ml,
                              caffeineMg: d.caff,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Xong'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _pillInfo(String label, String val) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: NutreeColors.waterSoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(label,
              style:
                  const TextStyle(fontSize: 11, color: NutreeColors.inkMuted)),
          Text(val,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
