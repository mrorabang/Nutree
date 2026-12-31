import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/tdee_calculator.dart';
import '../../models/nutrition_models.dart';
import '../../state/app_controller.dart';
import '../theme/nutree_theme.dart';
import '../widgets/calorie_arc_gauge.dart';
import '../widgets/hydration_sheet.dart';
import 'meal_planner_screen.dart';
import 'weekly_recap_screen.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.controller,
    required this.onQuickPhotoScan,
    required this.onOpenScanTab,
    required this.onOpenSettingsTab,
    required this.onAddForMealType,
    required this.onOpenWorkoutDialog,
  });

  final AppController controller;
  final VoidCallback onQuickPhotoScan;
  final VoidCallback onOpenScanTab;
  final VoidCallback onOpenSettingsTab;
  final void Function(MealType mealType) onAddForMealType;
  final VoidCallback onOpenWorkoutDialog;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  bool _showMicros = false;
  bool _supplementsExpanded = true;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final profile = controller.profile;
    final summary = controller.summary;
    final budget = controller.effectiveCalorieBudget;
    final onVacation = profile.isOnVacationOn(controller.selectedDate);
    final nextPlan = controller.nextSuggestedPlanEntry();
    final dayScore = controller.dayScore;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: controller.reloadAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 155),
          children: [
            // Header with Nutries brand logo + streak flame pill
            Row(
              children: [
                Image.asset(
                  'assets/images/common/home-header-logo.png',
                  height: 30,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.eco,
                    color: NutreeColors.forest,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Nutries',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: NutreeColors.forest,
                    letterSpacing: -0.5,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => WeeklyRecapScreen(controller: controller),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: NutreeColors.card,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: NutreeColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/images/progress/streak-flame-orange.png',
                          height: 18,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.local_fire_department,
                            size: 18,
                            color: NutreeColors.protein,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${controller.streak}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: NutreeColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Week strip T2..CN with vacation umbrella badge
            _WeekStrip(
              selectedDate: controller.selectedDate,
              weeklyCalories: controller.weeklyCalories,
              isVacationDay: profile.isOnVacationOn,
              onSelect: controller.selectDate,
            ),
            const SizedBox(height: 12),

            // Vacation mode card (matches vacation-vi-light.webp)
            if (onVacation) ...[
              _buildVacationCard(context, controller),
              const SizedBox(height: 12),
            ],

            // API setup banner if not offline & not configured
            if (!profile.isOfflineMode && !profile.hasAiConfigured) ...[
              GestureDetector(
                onTap: widget.onOpenSettingsTab,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: nutreeCardDecoration(
                    color: const Color(0xFFFEF3C7),
                    radius: 20,
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.key, color: NutreeColors.over),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Chưa cấu hình API AI — Chạm vào để nhập Gemini/API riêng hoặc bật Offline.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: NutreeColors.ink,
                          ),
                        ),
                      ),
                      Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Smart reminder nudge (non-intrusive)
            _buildReminderNudge(context, controller),

            // Weight Progress Card (matches vacation-vi-light.webp)
            _buildProgressMilestoneCard(context, controller),
            const SizedBox(height: 12),

            // Hero Macro / Calorie Arc Card with swipe dots (Macros vs Fiber/Burned)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
              decoration: nutreeCardDecoration(),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Dinh dưỡng đa lượng',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: NutreeColors.ink,
                        ),
                      ),
                      if (summary.caloriesBurned > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: NutreeColors.tealSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '+${summary.caloriesBurned.round()} kcal tập',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: NutreeColors.teal,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  CalorieArcGauge(
                    consumed: summary.calories.round(),
                    target: budget,
                    size: 205,
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onHorizontalDragEnd: (_) =>
                        setState(() => _showMicros = !_showMicros),
                    onTap: () => setState(() => _showMicros = !_showMicros),
                    child: _showMicros
                        ? Row(
                            children: [
                              Expanded(
                                child: _MacroColumn(
                                  label: 'Chất xơ',
                                  value: summary.fiberG,
                                  target: profile.targetFiberG,
                                  color: NutreeColors.teal,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _MacroColumn(
                                  label: 'Đốt tập (kcal)',
                                  value: summary.caloriesBurned,
                                  target: 400,
                                  color: NutreeColors.protein,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _MacroColumn(
                                  label: 'Nước (L)',
                                  value: summary.waterMl / 1000.0,
                                  target: (profile.targetWaterMl / 1000.0)
                                      .ceil(),
                                  color: NutreeColors.water,
                                  unit: 'L',
                                ),
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: _MacroColumn(
                                  label: 'Chất đạm',
                                  value: summary.proteinG,
                                  target: profile.targetProteinG,
                                  color: NutreeColors.protein,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _MacroColumn(
                                  label: 'Tinh bột',
                                  value: summary.carbsG,
                                  target: profile.targetCarbsG,
                                  color: NutreeColors.carbs,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _MacroColumn(
                                  label: 'Chất béo',
                                  value: summary.fatG,
                                  target: profile.targetFatG,
                                  color: NutreeColors.fat,
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _dot(!_showMicros),
                      const SizedBox(width: 6),
                      _dot(_showMicros),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: widget.onQuickPhotoScan,
                          icon:
                              const Icon(Icons.photo_camera_outlined, size: 18),
                          label: const Text('Chụp món AI'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            backgroundColor: NutreeColors.surfaceMuted,
                            foregroundColor: NutreeColors.ink,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          onPressed: widget.onOpenScanTab,
                          icon: const Icon(Icons.qr_code_scanner, size: 18),
                          label: const Text('Quét / Kho'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Hydration Card (matches plan_card_by_time-vi-light.webp)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: nutreeCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => showHydrationModal(context, controller),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Nước uống',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: NutreeColors.water,
                          ),
                        ),
                        Row(
                          children: [
                            if (summary.caffeineMg > 0)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Text(
                                  '${summary.caffeineMg}mg caff',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: NutreeColors.inkMuted,
                                  ),
                                ),
                              ),
                            const Icon(
                              Icons.chevron_right,
                              size: 20,
                              color: NutreeColors.inkMuted,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(fontFamily: 'BeVietnamPro'),
                      children: [
                        TextSpan(
                          text: '${summary.waterMl}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: NutreeColors.water,
                          ),
                        ),
                        TextSpan(
                          text: ' / ${_fmt(profile.targetWaterMl)} ml',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: NutreeColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  WaterGlassGrid(
                    waterMl: summary.waterMl,
                    targetMl: profile.targetWaterMl,
                    onTapAddCup: () => controller.addWater(
                      drinkType: 'Nước lọc',
                      volumeMl: 250,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Weekly Recap Ready Banner (matches plan_card_by_time-vi-light.webp)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: nutreeCardDecoration(),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tuần của bạn đã sẵn sàng',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: NutreeColors.forest,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Tổng kết 7 ngày & huy hiệu thành tích',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: NutreeColors.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  WeeklyRecapScreen(controller: controller),
                            ),
                          ),
                          icon: const Icon(Icons.arrow_forward, size: 17),
                          label: const Text('Xem ngay'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 66,
                    height: 66,
                    decoration: BoxDecoration(
                      color: NutreeColors.tealSoft,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.bar_chart_rounded,
                      size: 40,
                      color: NutreeColors.teal,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Meal Plan Card by Time (matches plan_card_by_time-vi-light.webp)
            if (nextPlan != null) ...[
              _buildMealPlanSlotCard(context, controller, nextPlan),
              const SizedBox(height: 12),
            ],

            // Supplements Card (matches day_score-vi-light.webp)
            if (controller.supplements.isNotEmpty) ...[
              _buildSupplementsCard(context, controller),
              const SizedBox(height: 12),
            ],

            // Nutrition Score Card
            _DayScoreCard(dayScore: dayScore),
            const SizedBox(height: 18),

            // "Hoạt động hôm nay" section
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Hoạt động hôm nay',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: NutreeColors.ink,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: widget.onOpenWorkoutDialog,
                  icon: const Icon(Icons.fitness_center, size: 16),
                  label: const Text('+ Tập'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ..._buildMealSections(context),
            if (controller.workouts.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Vận động hôm nay',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: NutreeColors.inkSecondary,
                ),
              ),
              const SizedBox(height: 6),
              ...controller.workouts.map(
                (w) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: nutreeCardDecoration(radius: 20),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: NutreeColors.tealSoft,
                      child: Icon(Icons.directions_run,
                          color: NutreeColors.teal),
                    ),
                    title: Text(w.title,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                        '${w.durationMin} phút • Đốt ~${w.caloriesBurned.round()} kcal'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline,
                          color: NutreeColors.inkMuted),
                      onPressed: w.id == null
                          ? null
                          : () => controller.deleteWorkout(w.id!),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dot(bool active) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: active ? 18 : 6,
      height: 6,
      decoration: BoxDecoration(
        color: active ? NutreeColors.forest : NutreeColors.border,
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }

  Widget _buildReminderNudge(BuildContext context, AppController controller) {
    final p = controller.profile;
    String? msg;
    if (p.reminderMealsEnabled && controller.meals.isEmpty) {
      msg = 'Nhắc nhỏ: Bạn chưa ghi bữa ăn nào cho ngày này.';
    } else if (p.reminderWaterEnabled &&
        controller.summary.waterMl < p.targetWaterMl * 0.4) {
      msg = 'Nhắc uống nước: Hãy bổ sung thêm 1 ly 250 ml nước nhé.';
    } else if (p.reminderSupplementEnabled &&
        controller.supplements.isNotEmpty &&
        controller.takenSupplementIds.isEmpty) {
      msg = 'Nhắc thực phẩm bổ sung: Hôm nay bạn chưa tick viên nào.';
    }
    if (msg == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: nutreeCardDecoration(
          color: NutreeColors.tealSoft, radius: 18),
      child: Row(
        children: [
          const Icon(Icons.notifications_active_outlined,
              size: 18, color: NutreeColors.teal),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              msg,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: NutreeColors.forestDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVacationCard(BuildContext context, AppController controller) {
    final daysLeft =
        controller.profile.vacationDaysRemaining(controller.selectedDate);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: nutreeCardDecoration(),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Đang nghỉ',
                  style: TextStyle(fontSize: 13, color: NutreeColors.inkMuted),
                ),
                Text(
                  'Còn $daysLeft ngày',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: NutreeColors.forest,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Chuỗi ${controller.streak} ngày đang được giữ',
                  style: const TextStyle(
                    fontSize: 13,
                    color: NutreeColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: widget.onOpenSettingsTab,
                  child: const Text('Sửa ngày'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Image.asset(
            'assets/images/vacation/vacation-umbrella.png',
            height: 82,
            errorBuilder: (_, _, _) => const Icon(
              Icons.beach_access,
              size: 54,
              color: NutreeColors.teal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressMilestoneCard(
      BuildContext context, AppController controller) {
    final profile = controller.profile;
    final diff = (profile.weightKg - profile.targetWeightKg).abs();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: nutreeCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Theo dõi tiến độ',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: NutreeColors.inkSecondary,
                  ),
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: NutreeColors.forest,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  minimumSize: Size.zero,
                ),
                onPressed: () => _quickLogWeight(context, controller),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Cân', style: TextStyle(fontSize: 12.5)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            diff < 0.2
                ? 'Đã chạm mục tiêu!'
                : 'Còn ${diff.toStringAsFixed(1)} kg',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: NutreeColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Hiện tại ${profile.weightKg.toStringAsFixed(1)} kg • Mục tiêu: ${profile.targetWeightKg.toStringAsFixed(1)} kg',
            style: const TextStyle(
              fontSize: 12.5,
              color: NutreeColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _quickLogWeight(
      BuildContext context, AppController controller) async {
    final ctrl = TextEditingController(
      text: controller.profile.weightKg.toStringAsFixed(1),
    );
    final w = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cập nhật cân nặng'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Cân nặng (kg)'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          FilledButton(
            onPressed: () {
              final val = double.tryParse(ctrl.text.replaceAll(',', '.'));
              if (val != null && val > 25 && val < 300) Navigator.pop(ctx, val);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (w != null) await controller.addWeight(w);
  }

  Widget _buildMealPlanSlotCard(
      BuildContext context, AppController controller, MealPlanEntry plan) {
    final slotTitle = switch (plan.mealType) {
      MealType.breakfast => 'Sáng nay',
      MealType.lunch => 'Trưa nay',
      MealType.dinner => 'Tối nay',
      MealType.snack => 'Bữa phụ',
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: nutreeCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.wb_sunny_outlined,
                  size: 16, color: NutreeColors.teal),
              const SizedBox(width: 6),
              Text(
                slotTitle,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: NutreeColors.teal,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MealPlannerScreen(controller: controller),
                  ),
                ),
                child: const Row(
                  children: [
                    Text(
                      'Thực đơn',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: NutreeColors.inkSecondary,
                      ),
                    ),
                    Icon(Icons.chevron_right,
                        size: 18, color: NutreeColors.inkMuted),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            plan.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: NutreeColors.forest,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${plan.prepMinutes} phút, ${plan.calories.round()} kcal',
            style: const TextStyle(
              fontSize: 13,
              color: NutreeColors.inkSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF6B8A7A),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                onPressed: () async {
                  await controller.addMeal(
                    MealLog(
                      loggedAt: DateTime.now(),
                      mealType: plan.mealType,
                      name: plan.title,
                      portionDesc: '1 phần (Thực đơn)',
                      calories: plan.calories,
                      proteinG: plan.proteinG,
                      carbsG: plan.carbsG,
                      fatG: plan.fatG,
                      fiberG: plan.fiberG,
                      source: 'meal_plan',
                    ),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Đã ghi "${plan.title}"')),
                    );
                  }
                },
                icon: const Icon(Icons.add, size: 17),
                label: const Text('Ghi bữa'),
              ),
              const SizedBox(width: 10),
              TextButton(
                onPressed: () => controller.swapMealPlanSlot(plan),
                child: const Text('Đổi món'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSupplementsCard(
      BuildContext context, AppController controller) {
    final items = controller.supplements;
    final taken = controller.takenSupplementIds;
    final takenCount =
        items.where((s) => s.id != null && taken.contains(s.id)).length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: nutreeCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () =>
                setState(() => _supplementsExpanded = !_supplementsExpanded),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Thực phẩm bổ sung',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: NutreeColors.ink,
                    ),
                  ),
                ),
                Text(
                  '$takenCount/${items.length} đã uống',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: NutreeColors.inkSecondary,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  _supplementsExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: NutreeColors.inkMuted,
                ),
              ],
            ),
          ),
          if (_supplementsExpanded) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (_, idx) {
                  final s = items[idx];
                  final isTaken = s.id != null && taken.contains(s.id);
                  return GestureDetector(
                    onTap: s.id == null
                        ? null
                        : () => controller.toggleSupplementToday(s.id!),
                    child: SizedBox(
                      width: 72,
                      child: Column(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: isTaken
                                      ? NutreeColors.tealSoft
                                      : NutreeColors.surfaceSoft,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isTaken
                                        ? NutreeColors.teal
                                        : NutreeColors.border,
                                    width: isTaken ? 1.8 : 1,
                                  ),
                                ),
                                child: Image.asset(
                                  'assets/images/supplements/illo_supplement.png',
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.medication_outlined,
                                    color: NutreeColors.forest,
                                  ),
                                ),
                              ),
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: isTaken
                                        ? NutreeColors.teal
                                        : Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: NutreeColors.border),
                                  ),
                                  child: Icon(
                                    isTaken ? Icons.check : Icons.add,
                                    size: 13,
                                    color: isTaken
                                        ? Colors.white
                                        : NutreeColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildMealSections(BuildContext context) {
    final controller = widget.controller;
    final slotOrder = [
      MealType.breakfast,
      MealType.lunch,
      MealType.dinner,
      MealType.snack,
    ];
    final slotNames = {
      MealType.breakfast: 'Bữa sáng',
      MealType.lunch: 'Bữa trưa',
      MealType.dinner: 'Bữa tối',
      MealType.snack: 'Ăn vặt',
    };

    if (controller.meals.isEmpty) {
      return [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: nutreeCardDecoration(radius: 22),
          child: const Column(
            children: [
              Icon(Icons.restaurant_outlined,
                  size: 34, color: NutreeColors.inkMuted),
              SizedBox(height: 8),
              Text(
                'Chưa có bữa ăn nào hôm nay',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 4),
              Text(
                'Chạm nút + xanh ở góc phải hoặc "Chụp món AI" để bắt đầu ghi.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: NutreeColors.inkMuted),
              ),
            ],
          ),
        ),
      ];
    }

    final widgets = <Widget>[];
    for (final slot in slotOrder) {
      final slotMeals =
          controller.meals.where((m) => m.mealType == slot).toList();
      if (slotMeals.isEmpty) continue;
      final slotKcal =
          slotMeals.fold<double>(0, (s, e) => s + e.calories).round();

      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      slotNames[slot]!,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: NutreeColors.inkSecondary,
                      ),
                    ),
                  ),
                  Text(
                    '$slotKcal kcal',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: NutreeColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.add, size: 20),
                    onPressed: () => widget.onAddForMealType(slot),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ...slotMeals.map(
                (m) => _NutreeMealCard(
                  meal: m,
                  onToggleFav: () => controller.toggleMealFavorite(m),
                  onDelete: () {
                    if (m.id != null) controller.deleteMeal(m.id!);
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }
    return widgets;
  }

  String _fmt(int n) {
    final s = n.toString();
    if (s.length <= 3) return s;
    return '${s.substring(0, s.length - 3)}.${s.substring(s.length - 3)}';
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.selectedDate,
    required this.weeklyCalories,
    required this.isVacationDay,
    required this.onSelect,
  });

  final DateTime selectedDate;
  final Map<DateTime, double> weeklyCalories;
  final bool Function(DateTime) isVacationDay;
  final void Function(DateTime) onSelect;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = List.generate(7, (i) => today.subtract(Duration(days: 6 - i)));
    const weekdayNames = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: nutreeCardDecoration(radius: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: days.map((d) {
          final selected = DateUtils.isSameDay(d, selectedDate);
          final hasLog = (weeklyCalories[d] ?? 0) > 0;
          final onVac = isVacationDay(d);
          final label = weekdayNames[d.weekday - 1];

          return GestureDetector(
            onTap: () => onSelect(d),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 40,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: selected ? NutreeColors.forest : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color:
                              selected ? Colors.white70 : NutreeColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${d.day}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : NutreeColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: hasLog
                              ? (selected ? Colors.white : NutreeColors.teal)
                              : Colors.transparent,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onVac)
                  const Positioned(
                    right: -2,
                    top: -2,
                    child: Icon(
                      Icons.beach_access,
                      size: 13,
                      color: NutreeColors.teal,
                    ),
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _MacroColumn extends StatelessWidget {
  const _MacroColumn({
    required this.label,
    required this.value,
    required this.target,
    required this.color,
    this.unit = 'g',
  });

  final String label;
  final double value;
  final int target;
  final Color color;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final ratio = target <= 0 ? 0.0 : (value / target).clamp(0.0, 1.0);
    final valueText =
        unit == 'L' ? value.toStringAsFixed(1) : '${value.round()}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: NutreeColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            color: color,
            backgroundColor: const Color(0xFFECEAE4),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$valueText / $target$unit',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: NutreeColors.ink,
          ),
        ),
      ],
    );
  }
}

class _DayScoreCard extends StatelessWidget {
  const _DayScoreCard({required this.dayScore});

  final DayScoreResult dayScore;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: nutreeCardDecoration(radius: 22),
      child: Row(
        children: [
          MiniScoreRing(score: dayScore.score),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dayScore.score == 0
                      ? 'Chưa ghi bữa hôm nay'
                      : 'Điểm dinh dưỡng, ${dayScore.verdict}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: NutreeColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  children: dayScore.highlights.map((h) {
                    final good = h.contains('Đủ') || h.contains('đạt');
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          good ? Icons.check_circle : Icons.error_outline,
                          size: 15,
                          color: good ? NutreeColors.teal : NutreeColors.over,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          h,
                          style: const TextStyle(
                            fontSize: 12,
                            color: NutreeColors.inkSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NutreeMealCard extends StatelessWidget {
  const _NutreeMealCard({
    required this.meal,
    required this.onToggleFav,
    required this.onDelete,
  });

  final MealLog meal;
  final VoidCallback onToggleFav;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final timeStr = DateFormat('H:mm').format(meal.loggedAt);
    final hasImage =
        meal.imagePath != null && File(meal.imagePath!).existsSync();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: nutreeCardDecoration(radius: 20),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          leading: hasImage
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.file(
                    File(meal.imagePath!),
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                  ),
                )
              : Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: NutreeColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.rice_bowl_outlined,
                      color: NutreeColors.forest),
                ),
          title: Text(
            meal.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: NutreeColors.ink,
            ),
          ),
          subtitle: Text(
            '${meal.calories.round()} kcal • P ${meal.proteinG.round()}g • C ${meal.carbsG.round()}g • F ${meal.fatG.round()}g',
            style: const TextStyle(
              fontSize: 12,
              color: NutreeColors.inkMuted,
            ),
          ),
          trailing: Text(
            timeStr,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: NutreeColors.inkMuted,
            ),
          ),
          children: [
            if (meal.items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: meal.items
                      .map(
                        (i) => Text(
                          '• ${i.name} (${i.portion}): ${i.calories.round()} kcal',
                          style: const TextStyle(
                              fontSize: 12, color: NutreeColors.inkSecondary),
                        ),
                      )
                      .toList(),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 8, bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    icon: Icon(
                      meal.isFavorite ? Icons.star : Icons.star_border,
                      color: meal.isFavorite
                          ? Colors.amber
                          : NutreeColors.inkMuted,
                    ),
                    onPressed: onToggleFav,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: NutreeColors.inkMuted),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
