import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/nutrition_models.dart';
import '../theme/nutree_theme.dart';

Future<MealLog?> showMealReviewSheet(
  BuildContext context, {
  required AiMealAnalysis analysis,
  required String source,
  required DateTime targetDate,
  MealType? initialMealType,
  String? imagePath,
}) {
  return showModalBottomSheet<MealLog>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: NutreeColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _MealReviewSheet(
      analysis: analysis,
      source: source,
      targetDate: targetDate,
      initialMealType: initialMealType,
      imagePath: imagePath,
    ),
  );
}

class _MealReviewSheet extends StatefulWidget {
  const _MealReviewSheet({
    required this.analysis,
    required this.source,
    required this.targetDate,
    this.initialMealType,
    this.imagePath,
  });

  final AiMealAnalysis analysis;
  final String source;
  final DateTime targetDate;
  final MealType? initialMealType;
  final String? imagePath;

  @override
  State<_MealReviewSheet> createState() => _MealReviewSheetState();
}

class _MealReviewSheetState extends State<_MealReviewSheet> {
  double _multiplier = 1.0;
  late MealType _mealType;
  late TextEditingController _nameCtrl;
  late TextEditingController _portionCtrl;
  late TextEditingController _calCtrl;
  late TextEditingController _pCtrl;
  late TextEditingController _cCtrl;
  late TextEditingController _fCtrl;
  late TextEditingController _fibCtrl;

  @override
  void initState() {
    super.initState();
    _mealType =
        widget.initialMealType ?? MealType.inferFromTime(DateTime.now());
    _nameCtrl = TextEditingController(text: widget.analysis.dishName);
    _portionCtrl = TextEditingController(text: widget.analysis.portionDesc);
    _calCtrl = TextEditingController();
    _pCtrl = TextEditingController();
    _cCtrl = TextEditingController();
    _fCtrl = TextEditingController();
    _fibCtrl = TextEditingController();
    _applyMultiplier(1.0);
  }

  void _applyMultiplier(double m) {
    _multiplier = m;
    final scaled = widget.analysis.scaled(m);
    _portionCtrl.text = scaled.portionDesc;
    _calCtrl.text = scaled.calories.round().toString();
    _pCtrl.text = scaled.proteinG.toStringAsFixed(1);
    _cCtrl.text = scaled.carbsG.toStringAsFixed(1);
    _fCtrl.text = scaled.fatG.toStringAsFixed(1);
    _fibCtrl.text = scaled.fiberG.toStringAsFixed(1);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _portionCtrl.dispose();
    _calCtrl.dispose();
    _pCtrl.dispose();
    _cCtrl.dispose();
    _fCtrl.dispose();
    _fibCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scaledItems =
        widget.analysis.items.map((e) => e.scaled(_multiplier)).toList();

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: NutreeColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: nutreeCardDecoration(radius: 22),
              child: Row(
                children: [
                  if (widget.imagePath != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(
                        File(widget.imagePath!),
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Xác nhận món ăn',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: NutreeColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Độ tin cậy ${(widget.analysis.confidence * 100).round()}% • ${widget.source}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: NutreeColors.teal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (widget.analysis.notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: NutreeColors.tealSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  widget.analysis.notes,
                  style: const TextStyle(fontSize: 12, color: NutreeColors.forestDark),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên món ăn',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _portionCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Khẩu phần',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: NutreeColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: NutreeColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<MealType>(
                      value: _mealType,
                      onChanged: (v) {
                        if (v != null) setState(() => _mealType = v);
                      },
                      items: MealType.values
                          .map((m) => DropdownMenuItem(
                                value: m,
                                child: Text(m.label),
                              ))
                          .toList(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [0.5, 0.75, 1.0, 1.5, 2.0].map((m) {
                final selected = (_multiplier - m).abs() < 0.01;
                return ChoiceChip(
                  label: Text('${m}x'),
                  selected: selected,
                  selectedColor: NutreeColors.forest,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : NutreeColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _applyMultiplier(m)),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _numField(_calCtrl, 'Calories')),
                const SizedBox(width: 8),
                Expanded(child: _numField(_pCtrl, 'Đạm (g)')),
                const SizedBox(width: 8),
                Expanded(child: _numField(_cCtrl, 'Carb (g)')),
                const SizedBox(width: 8),
                Expanded(child: _numField(_fCtrl, 'Béo (g)')),
              ],
            ),
            if (scaledItems.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Chi tiết thành phần',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              ...scaledItems.map(
                (item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '• ${item.name} (${item.portion})',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Text(
                        '${item.calories.round()} kcal',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.check),
                label: const Text('Ghi bữa'),
                onPressed: () {
                  final now = DateTime.now();
                  final loggedAt = DateTime(
                    widget.targetDate.year,
                    widget.targetDate.month,
                    widget.targetDate.day,
                    now.hour,
                    now.minute,
                  );
                  final meal = MealLog(
                    loggedAt: loggedAt,
                    mealType: _mealType,
                    name: _nameCtrl.text.trim().isEmpty
                        ? 'Món ăn'
                        : _nameCtrl.text.trim(),
                    portionDesc: _portionCtrl.text.trim().isEmpty
                        ? '1 phần'
                        : _portionCtrl.text.trim(),
                    calories: double.tryParse(_calCtrl.text) ?? 0,
                    proteinG: double.tryParse(_pCtrl.text) ?? 0,
                    carbsG: double.tryParse(_cCtrl.text) ?? 0,
                    fatG: double.tryParse(_fCtrl.text) ?? 0,
                    fiberG: double.tryParse(_fibCtrl.text) ?? 0,
                    source: widget.source,
                    imagePath: widget.imagePath,
                    items: scaledItems,
                    confidence: widget.analysis.confidence,
                    notes: widget.analysis.notes,
                  );
                  Navigator.of(context).pop(meal);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _numField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
      ),
    );
  }
}
