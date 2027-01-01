import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/tdee_calculator.dart';
import '../../models/nutrition_models.dart';
import '../../state/app_controller.dart';
import '../theme/nutree_theme.dart';
import 'body_progress_screen.dart';

class FitnessScreen extends StatelessWidget {
  const FitnessScreen({super.key, required this.controller});

  final AppController controller;

  static Future<void> showAddWorkoutDialog(
      BuildContext context, AppController controller) async {
    var selectedType = WorkoutType.running;
    var intensity = 2;
    final titleCtrl = TextEditingController();
    final minCtrl = TextEditingController(text: '30');
    final stepsCtrl = TextEditingController(text: '0');
    final hrvCtrl = TextEditingController();
    final rhrCtrl = TextEditingController();

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: NutreeColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final mins = int.tryParse(minCtrl.text) ?? 30;
          final estKcal = TdeeCalculator.calculateWorkoutCalories(
            type: selectedType,
            weightKg: controller.profile.weightKg,
            durationMin: mins,
            intensity: intensity,
          );
          return Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              14,
              18,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ghi buổi tập',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: NutreeColors.forest,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: WorkoutType.values.map((t) {
                      final active = t == selectedType;
                      return ChoiceChip(
                        label: Text(t.label),
                        selected: active,
                        selectedColor: NutreeColors.tealSoft,
                        onSelected: (_) => setS(() => selectedType = t),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      labelText: 'Tên buổi tập (mặc định: ${selectedType.label})',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: minCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setS(() {}),
                          decoration:
                              const InputDecoration(labelText: 'Thời lượng (phút)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: stepsCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Số bước (tùy chọn)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text('Cường độ: ',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      ...[
                        (1, 'Nhẹ'),
                        (2, 'Vừa'),
                        (3, 'Cao'),
                      ].map(
                        (pair) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(pair.$2),
                            selected: intensity == pair.$1,
                            onSelected: (_) =>
                                setS(() => intensity = pair.$1),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: hrvCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'HRV (ms, tùy chọn)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: rhrCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Nhịp tim nghỉ (bpm)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: NutreeColors.tealSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.local_fire_department,
                            color: NutreeColors.protein),
                        const SizedBox(width: 8),
                        Text(
                          'Ước tính đốt: ${estKcal.round()} kcal',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: NutreeColors.forest,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Lưu buổi tập'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (ok == true) {
      final mins = (int.tryParse(minCtrl.text) ?? 30).clamp(5, 600);
      final kcal = TdeeCalculator.calculateWorkoutCalories(
        type: selectedType,
        weightKg: controller.profile.weightKg,
        durationMin: mins,
        intensity: intensity,
      );
      final base = controller.selectedDate;
      final now = DateTime.now();
      await controller.addWorkout(
        WorkoutLog(
          loggedAt: DateTime(base.year, base.month, base.day, now.hour, now.minute),
          type: selectedType,
          title: titleCtrl.text.trim().isEmpty
              ? selectedType.label
              : titleCtrl.text.trim(),
          durationMin: mins,
          intensity: intensity,
          caloriesBurned: kcal,
          steps: int.tryParse(stepsCtrl.text) ?? 0,
          hrvMs: int.tryParse(hrvCtrl.text),
          restingHr: int.tryParse(rhrCtrl.text),
        ),
      );
    }
  }

  static Future<void> showAddSleepDialog(
      BuildContext context, AppController controller) async {
    var hours = 7.5;
    var quality = 4;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: NutreeColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset(
                    'assets/images/sleep/moon-icon.png',
                    height: 30,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.bedtime, color: NutreeColors.forest),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Ghi giấc ngủ',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: NutreeColors.forest,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Thời lượng ngủ: ${hours.toStringAsFixed(1)} giờ',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              Slider(
                value: hours,
                min: 3.0,
                max: 12.0,
                divisions: 18,
                activeColor: NutreeColors.teal,
                onChanged: (v) => setS(() => hours = v),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Text('Chất lượng: ',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  ...List.generate(5, (idx) {
                    final star = idx + 1;
                    return IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        star <= quality ? Icons.star : Icons.star_border,
                        color: NutreeColors.fat,
                      ),
                      onPressed: () => setS(() => quality = star),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Lưu giấc ngủ'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (ok == true) {
      final mins = (hours * 60).round();
      final wake = DateTime(
        controller.selectedDate.year,
        controller.selectedDate.month,
        controller.selectedDate.day,
        7,
        0,
      );
      await controller.addSleep(
        SleepLog(
          loggedAt: wake,
          bedtime: wake.subtract(Duration(minutes: mins)),
          wakeTime: wake,
          durationMinutes: mins,
          quality: quality,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final weekDays = List.generate(7, (i) => monday.add(Duration(days: i)));

    final weekWorkouts = controller.recentWorkouts.where((w) {
      final d = DateTime(w.loggedAt.year, w.loggedAt.month, w.loggedAt.day);
      return !d.isBefore(monday) &&
          d.isBefore(monday.add(const Duration(days: 7)));
    }).toList();

    final hrvList = controller.recentWorkouts
        .where((w) => w.hrvMs != null)
        .map((w) => w.hrvMs!)
        .toList();
    final lastHrv = hrvList.isEmpty ? null : hrvList.first;
    final rhrList = controller.recentWorkouts
        .where((w) => w.restingHr != null)
        .map((w) => w.restingHr!)
        .toList();
    final lastRhr = rhrList.isEmpty ? null : rhrList.first;
    final totalLoad =
        weekWorkouts.fold<int>(0, (s, w) => s + w.trainingLoad);

    final latestSleep = controller.sleeps.isNotEmpty
        ? controller.sleeps.first
        : (controller.recentSleeps.isNotEmpty
            ? controller.recentSleeps.first
            : null);
    final latestScan = controller.bodyMeasurements.isNotEmpty
        ? controller.bodyMeasurements.first
        : null;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Thể chất',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: NutreeColors.forest,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: () => showAddWorkoutDialog(context, controller),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Buổi tập'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Weekly workouts + HRV/RHR card matching training_vitals-vi-light.webp
          Container(
            padding: const EdgeInsets.all(18),
            decoration: nutreeCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${weekWorkouts.length} buổi',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: NutreeColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: weekDays.map((day) {
                    const names = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
                    final dayWorkouts = weekWorkouts.where((w) =>
                        DateUtils.isSameDay(w.loggedAt, day)).toList();
                    final mins = dayWorkouts.fold<int>(
                        0, (s, w) => s + w.durationMin);
                    final hasW = dayWorkouts.isNotEmpty;
                    return Column(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: hasW
                                ? NutreeColors.tealSoft
                                : NutreeColors.surfaceMuted,
                            shape: BoxShape.circle,
                          ),
                          child: hasW
                              ? Icon(
                                  _iconForWorkout(dayWorkouts.first.type),
                                  size: 18,
                                  color: NutreeColors.teal,
                                )
                              : const Center(
                                  child: Icon(Icons.circle,
                                      size: 8, color: NutreeColors.inkMuted),
                                ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          names[day.weekday - 1],
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          hasW ? '$mins ph' : '',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: NutreeColors.inkMuted,
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
                const Divider(height: 22),
                Row(
                  children: [
                    Image.asset(
                      'assets/images/progress/score-protein.png',
                      height: 22,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.egg_outlined, size: 20),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Ngày tập đủ đạm ${controller.summary.proteinG >= controller.profile.targetProteinG * 0.85 ? 1 : 0}/${weekWorkouts.isEmpty ? 3 : weekWorkouts.length}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('HRV',
                              style: TextStyle(
                                  fontSize: 12, color: NutreeColors.inkMuted)),
                          Text(
                            lastHrv != null ? '$lastHrv ms' : '-- ms',
                            style: const TextStyle(
                                fontSize: 19, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Nhịp tim nghỉ',
                              style: TextStyle(
                                  fontSize: 12, color: NutreeColors.inkMuted)),
                          Text(
                            lastRhr != null ? '$lastRhr nhịp/phút' : '-- bpm',
                            style: const TextStyle(
                                fontSize: 19, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Khối lượng tập
          Container(
            padding: const EdgeInsets.all(18),
            decoration: nutreeCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Khối lượng tập tuần',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  totalLoad == 0
                      ? 'Chưa có buổi tập tuần này. Khối lượng tập = số phút × cường độ.'
                      : 'Tổng điểm tải tuần này: $totalLoad điểm (${weekWorkouts.fold<int>(0, (s, w) => s + w.durationMin)} phút, đốt ${weekWorkouts.fold<double>(0, (s, w) => s + w.caloriesBurned).round()} kcal).',
                  style: const TextStyle(
                      fontSize: 13, color: NutreeColors.inkSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Sleep + Body Scan row
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => showAddSleepDialog(context, controller),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: nutreeCardDecoration(radius: 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Image.asset(
                              'assets/images/sleep/moon-icon.png',
                              height: 24,
                              errorBuilder: (_, __, ___) => const Icon(
                                  Icons.bedtime,
                                  color: NutreeColors.forest),
                            ),
                            const Spacer(),
                            const Icon(Icons.add, size: 18),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text('Giấc ngủ',
                            style: TextStyle(
                                fontSize: 13, color: NutreeColors.inkMuted)),
                        Text(
                          latestSleep == null
                              ? 'Chưa ghi'
                              : '${latestSleep.hours.toStringAsFixed(1)} giờ',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => BodyProgressScreen(
                        controller: controller,
                        openScanTab: true,
                      ),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: nutreeCardDecoration(radius: 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.accessibility_new,
                                color: NutreeColors.teal),
                            Spacer(),
                            Icon(Icons.chevron_right, size: 18),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text('Body Scan',
                            style: TextStyle(
                                fontSize: 13, color: NutreeColors.inkMuted)),
                        Text(
                          latestScan == null
                              ? 'Đo ngay'
                              : '${latestScan.estimatedBodyFatPct.toStringAsFixed(1)}% mỡ',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          const Text(
            'Buổi tập gần đây',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: NutreeColors.forest,
            ),
          ),
          const SizedBox(height: 8),
          if (controller.recentWorkouts.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: nutreeCardDecoration(),
              child: const Text(
                'Chưa có buổi tập nào. Nhấn "+ Buổi tập" để ghi chạy bộ, gym, bơi...',
                style: TextStyle(color: NutreeColors.inkMuted),
              ),
            )
          else
            ...controller.recentWorkouts.take(12).map(
                  (w) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: nutreeCardDecoration(radius: 20),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: NutreeColors.tealSoft,
                        child: Icon(_iconForWorkout(w.type),
                            color: NutreeColors.teal),
                      ),
                      title: Text(
                        w.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${DateFormat('dd/MM HH:mm').format(w.loggedAt)} • ${w.durationMin} ph • ~${w.caloriesBurned.round()} kcal',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, size: 19),
                        onPressed: w.id == null
                            ? null
                            : () => controller.deleteWorkout(w.id!),
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  IconData _iconForWorkout(WorkoutType type) {
    return switch (type) {
      WorkoutType.running => Icons.directions_run,
      WorkoutType.gym => Icons.fitness_center,
      WorkoutType.swimming => Icons.pool,
      WorkoutType.cycling => Icons.directions_bike,
      WorkoutType.walking => Icons.directions_walk,
      WorkoutType.yoga => Icons.self_improvement,
      WorkoutType.hiit => Icons.flash_on,
      WorkoutType.other => Icons.timer_outlined,
    };
  }
}
