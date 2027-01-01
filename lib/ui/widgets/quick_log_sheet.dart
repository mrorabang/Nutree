import 'package:flutter/material.dart';

import '../../models/nutrition_models.dart';
import '../theme/nutree_theme.dart';

enum QuickLogAction {
  aiPhotoCamera,
  aiPhotoGallery,
  menuPhoto,
  barcode,
  ocrLabel,
  searchDb,
  water,
  workout,
  sleep,
  askCoach,
}

Future<void> showQuickLogOverlay(
  BuildContext context, {
  required MealType initialMealType,
  required List<MealLog> recentMeals,
  required Future<void> Function(String text, MealType mealType) onSubmitText,
  required void Function(MealLog meal, MealType mealType) onRelogMeal,
  required void Function(QuickLogAction action, MealType mealType) onSelectAction,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _QuickLogOverlay(
      initialMealType: initialMealType,
      recentMeals: recentMeals,
      onSubmitText: onSubmitText,
      onRelogMeal: onRelogMeal,
      onSelectAction: onSelectAction,
    ),
  );
}

class _QuickLogOverlay extends StatefulWidget {
  const _QuickLogOverlay({
    required this.initialMealType,
    required this.recentMeals,
    required this.onSubmitText,
    required this.onRelogMeal,
    required this.onSelectAction,
  });

  final MealType initialMealType;
  final List<MealLog> recentMeals;
  final Future<void> Function(String text, MealType mealType) onSubmitText;
  final void Function(MealLog meal, MealType mealType) onRelogMeal;
  final void Function(QuickLogAction action, MealType mealType) onSelectAction;

  @override
  State<_QuickLogOverlay> createState() => _QuickLogOverlayState();
}

class _QuickLogOverlayState extends State<_QuickLogOverlay> {
  late MealType _selectedMeal;
  final _textCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedMeal = widget.initialMealType;
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = {
      MealType.breakfast: 'Sáng',
      MealType.lunch: 'Trưa',
      MealType.dinner: 'Tối',
      MealType.snack: 'Ăn vặt',
    };

    return Padding(
      padding: EdgeInsets.only(
        left: 14,
        right: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xF5EFECE5),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: Colors.white, width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x28000000),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3DFD6),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: MealType.values.map((m) {
                    final active = m == _selectedMeal;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedMeal = m),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: active
                                ? NutreeColors.forest
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            labels[m]!,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: active ? Colors.white : NutreeColors.ink,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),

              // Ghi nhanh card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: nutreeCardDecoration(radius: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: NutreeColors.tealSoft,
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: NutreeColors.teal, width: 1.5),
                          ),
                          child: const Icon(Icons.auto_awesome,
                              size: 18, color: NutreeColors.teal),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ghi nhanh',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Gõ một câu, Nutries AI tính giúp bạn',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: NutreeColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _textCtrl,
                            decoration: InputDecoration(
                              hintText: 'Bạn đã ăn hay uống gì...',
                              hintStyle: const TextStyle(
                                fontSize: 13,
                                color: NutreeColors.inkMuted,
                              ),
                              filled: true,
                              fillColor: NutreeColors.surfaceSoft,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              isDense: true,
                            ),
                            onSubmitted: (val) {
                              if (val.trim().isEmpty) return;
                              Navigator.pop(context);
                              widget.onSubmitText(val.trim(), _selectedMeal);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: NutreeColors.forest,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.send, size: 18),
                          onPressed: () {
                            final val = _textCtrl.text.trim();
                            if (val.isEmpty) return;
                            Navigator.pop(context);
                            widget.onSubmitText(val, _selectedMeal);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'vd: 1 tô phở bò tái + 1 ly cà phê sữa đá',
                      style: TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: NutreeColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),

              if (widget.recentMeals.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text(
                      'Ghi lại',
                      style: TextStyle(
                        fontSize: 12,
                        color: NutreeColors.inkMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: widget.recentMeals.take(4).map((m) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ActionChip(
                                backgroundColor: Colors.white,
                                side:
                                    const BorderSide(color: NutreeColors.border),
                                shape: const StadiumBorder(),
                                label: Text(
                                  '${m.name}, ${m.calories.round()} kcal',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                onPressed: () {
                                  Navigator.pop(context);
                                  widget.onRelogMeal(m, _selectedMeal);
                                },
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 16),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 4,
                mainAxisSpacing: 12,
                crossAxisSpacing: 6,
                childAspectRatio: 0.85,
                children: [
                  _circleAction(
                    Icons.search,
                    'Kho món',
                    () => _trigger(QuickLogAction.searchDb),
                  ),
                  _circleAction(
                    Icons.photo_camera,
                    'Quét món',
                    () => _trigger(QuickLogAction.aiPhotoCamera),
                  ),
                  _circleAction(
                    Icons.restaurant_menu,
                    'Quét menu',
                    () => _trigger(QuickLogAction.menuPhoto),
                  ),
                  _circleAction(
                    Icons.local_drink,
                    'Nước',
                    () => _trigger(QuickLogAction.water),
                  ),
                  _circleAction(
                    Icons.photo_library_outlined,
                    'Chọn ảnh',
                    () => _trigger(QuickLogAction.aiPhotoGallery),
                  ),
                  _circleAction(
                    Icons.qr_code_scanner,
                    'Mã vạch',
                    () => _trigger(QuickLogAction.barcode),
                  ),
                  _circleAction(
                    Icons.document_scanner_outlined,
                    'OCR Nhãn',
                    () => _trigger(QuickLogAction.ocrLabel),
                  ),
                  _circleAction(
                    Icons.fitness_center,
                    'Tập luyện',
                    () => _trigger(QuickLogAction.workout),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: () => _trigger(QuickLogAction.sleep),
                    icon: const Icon(Icons.bedtime_outlined, size: 18),
                    label: const Text('Ghi giấc ngủ'),
                  ),
                  const SizedBox(width: 12),
                  TextButton.icon(
                    onPressed: () => _trigger(QuickLogAction.askCoach),
                    icon: const Icon(Icons.eco, size: 18),
                    label: const Text('Hỏi Nutries'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _trigger(QuickLogAction action) {
    Navigator.pop(context);
    widget.onSelectAction(action, _selectedMeal);
  }

  Widget _circleAction(
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x142D2926),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, size: 23, color: NutreeColors.ink),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: NutreeColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
