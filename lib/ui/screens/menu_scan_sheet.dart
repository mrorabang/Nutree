import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/nutrition_models.dart';
import '../../state/app_controller.dart';
import '../theme/nutree_theme.dart';

Future<void> showMenuScanModal(
  BuildContext context,
  AppController controller, {
  MealType? initialMealType,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: NutreeColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _MenuScanSheet(
      controller: controller,
      initialMealType:
          initialMealType ?? MealType.inferFromTime(DateTime.now()),
    ),
  );
}

class _MenuScanSheet extends StatefulWidget {
  const _MenuScanSheet({
    required this.controller,
    required this.initialMealType,
  });

  final AppController controller;
  final MealType initialMealType;

  @override
  State<_MenuScanSheet> createState() => _MenuScanSheetState();
}

class _MenuScanSheetState extends State<_MenuScanSheet> {
  final _picker = ImagePicker();
  bool _busy = false;
  String? _error;
  List<MenuScanDish> _dishes = const [];

  Future<void> _scan(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 88,
      );
      if (picked == null) return;
      setState(() {
        _busy = true;
        _error = null;
      });
      final bytes = await picked.readAsBytes();
      final result = await widget.controller.ai.scanMenuPhoto(
        profile: widget.controller.profile,
        rawImageBytes: bytes,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _dishes = result;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final remainCal = (widget.controller.effectiveCalorieBudget -
            widget.controller.summary.calories.round())
        .clamp(0, 9999);

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.86,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
                const Expanded(
                  child: Text(
                    'Từ thực đơn',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: NutreeColors.ink,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                'Hôm nay còn $remainCal kcal',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: NutreeColors.inkSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy ? null : () => _scan(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Chụp thực đơn'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : () => _scan(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Chọn ảnh menu'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_busy)
              const Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: NutreeColors.teal),
                      SizedBox(height: 12),
                      Text('AI đang đọc thực đơn & ước lượng calo...'),
                    ],
                  ),
                ),
              )
            else if (_error != null)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: nutreeCardDecoration(
                    color: const Color(0xFFFEE2E2), radius: 18),
                child: Text(
                  _error!,
                  style: const TextStyle(color: NutreeColors.danger),
                ),
              )
            else if (_dishes.isEmpty)
              Expanded(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: nutreeCardDecoration(),
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.restaurant_menu,
                            size: 42, color: NutreeColors.teal),
                        SizedBox(height: 10),
                        Text(
                          'Chụp menu quán ăn để chọn món hợp calo',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Nutries AI sẽ ước tính calo, P/C/F và đánh dấu món nào vừa với phần calo còn lại hôm nay.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: NutreeColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.separated(
                  itemCount: _dishes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final d = _dishes[idx];
                    final isOver = d.calories > remainCal;
                    final isTight = !isOver && d.calories > remainCal * 0.75;
                    final tagText = isOver
                        ? 'Nhiều hơn phần còn lại'
                        : isTight
                            ? 'Gần hết phần còn lại'
                            : 'Phù hợp mục tiêu';
                    final tagBg = isOver
                        ? NutreeColors.surfaceMuted
                        : isTight
                            ? const Color(0xFFFDE6C4)
                            : NutreeColors.tealSoft;
                    final tagFg = isOver
                        ? NutreeColors.inkSecondary
                        : isTight
                            ? NutreeColors.over
                            : NutreeColors.teal;

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: nutreeCardDecoration(radius: 22),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (d.description.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    d.description,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: NutreeColors.inkMuted,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Text(
                                  'P ${d.proteinG.round()}  C ${d.carbsG.round()}  F ${d.fatG.round()}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: NutreeColors.inkSecondary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: tagBg,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        tagText,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: tagFg,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton(
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 2),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () async {
                                        await widget.controller.addMeal(
                                          MealLog(
                                            loggedAt: DateTime.now(),
                                            mealType: widget.initialMealType,
                                            name: d.name,
                                            portionDesc: '1 phần (từ thực đơn)',
                                            calories: d.calories,
                                            proteinG: d.proteinG,
                                            carbsG: d.carbsG,
                                            fatG: d.fatG,
                                            fiberG: d.fiberG,
                                            source: 'menu_scan',
                                            notes: d.description,
                                          ),
                                        );
                                        if (context.mounted) {
                                          Navigator.pop(context);
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                                content: Text(
                                                    'Đã ghi "${d.name}"')),
                                          );
                                        }
                                      },
                                      child: const Text('+ Ghi bữa'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '~${d.calories.round()}',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: NutreeColors.ink,
                                ),
                              ),
                              const Text(
                                'kcal\nƯớc tính',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: NutreeColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
