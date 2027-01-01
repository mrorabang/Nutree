import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/tdee_calculator.dart';
import '../../data/local_db.dart';
import '../../models/nutrition_models.dart';
import '../../state/app_controller.dart';
import '../theme/nutree_theme.dart';
import '../widgets/calorie_arc_gauge.dart';
import 'body_progress_screen.dart';
import 'meal_planner_screen.dart';
import 'menu_scan_sheet.dart';
import 'weekly_recap_screen.dart';

/// "Xu hướng" tab matching Nutries's body_progress-vi-light.webp
class TrendsScreen extends StatelessWidget {
  const TrendsScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final profile = controller.profile;
    final entries = controller.weeklyCalories.entries.toList();
    final sortedWeights = [...controller.weights]
      ..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
    final adaptive = profile.weeklyAdaptiveEnabled
        ? TdeeCalculator.computeAdaptiveAdjustment(
            logs: controller.weights,
            goalMode: profile.goalMode,
            currentTargetCalories: profile.targetCalories,
          )
        : null;
    final heightM = profile.heightCm / 100.0;
    final bmi = heightM <= 0 ? 0.0 : profile.weightKg / (heightM * heightM);

    final photos = controller.bodyPhotos;
    final beforePhoto = photos.isNotEmpty ? photos.last : null;
    final afterPhoto = photos.length >= 2 ? photos.first : null;
    final badges = controller.computeBadges();
    final unlockedCount = badges.where((b) => b.unlocked).length;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 155),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Xu hướng',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: NutreeColors.forest,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => WeeklyRecapScreen(controller: controller),
                  ),
                ),
                icon: const Icon(Icons.emoji_events_outlined, size: 18),
                label: Text('$unlockedCount/${badges.length}'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // "Cơ thể" Before/After Progress Card (matches body_progress-vi-light.webp)
          GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BodyProgressScreen(controller: controller),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: nutreeCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Cơ thể',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: NutreeColors.ink,
                          ),
                        ),
                      ),
                      Icon(Icons.chevron_right, color: NutreeColors.inkMuted),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (beforePhoto == null)
                    Row(
                      children: [
                        Image.asset(
                          'assets/images/body_scan/woman_day_one.webp',
                          height: 68,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.accessibility_new,
                            size: 46,
                            color: NutreeColors.teal,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Text(
                            'Lưu ảnh tiến độ & Body Scan ngay trên máy để so sánh Trước – Sau.',
                            style: TextStyle(
                              fontSize: 13,
                              color: NutreeColors.inkSecondary,
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: _previewTile('Trước', beforePhoto),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _previewTile('Sau', afterPhoto ?? beforePhoto),
                        ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  Text(
                    '${photos.length} ảnh • ${controller.bodyMeasurements.length} lần Body Scan',
                    style: const TextStyle(
                      fontSize: 12,
                      color: NutreeColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Weight card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: nutreeCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Image.asset(
                      'assets/images/trends/tape.png',
                      height: 20,
                      errorBuilder: (_, __, ___) => const Icon(
                          Icons.straighten,
                          size: 20,
                          color: NutreeColors.teal),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Cân nặng',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: NutreeColors.ink,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _logWeightDialog(context),
                      child: const Text(
                        'Cập nhật',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: NutreeColors.teal,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${profile.weightKg.toStringAsFixed(1)} kg',
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: NutreeColors.ink,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Mục tiêu ${profile.targetWeightKg.toStringAsFixed(1)} kg',
                      style: const TextStyle(
                        fontSize: 13,
                        color: NutreeColors.inkMuted,
                      ),
                    ),
                  ],
                ),
                if (sortedWeights.length >= 2) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 130,
                    child: LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: const FlTitlesData(
                          topTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            isCurved: true,
                            color: NutreeColors.teal,
                            barWidth: 3,
                            spots: [
                              for (var i = 0; i < sortedWeights.length; i++)
                                FlSpot(
                                    i.toDouble(), sortedWeights[i].weightKg),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (adaptive != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: NutreeColors.tealSoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            adaptive.reason,
                            style: const TextStyle(
                                fontSize: 12, color: NutreeColors.forestDark),
                          ),
                        ),
                        if (adaptive.suggestedDeltaKcal != 0)
                          TextButton(
                            onPressed: () {
                              final nextDelta = profile.goalDeltaKcal +
                                  adaptive.suggestedDeltaKcal;
                              controller.saveProfile(
                                profile.copyWith(goalDeltaKcal: nextDelta),
                                recalculateTargets: true,
                              );
                            },
                            child: const Text('Áp dụng'),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // BMI Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: nutreeCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'BMI của bạn',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: NutreeColors.ink,
                      ),
                    ),
                    Text(
                      '${bmi.toStringAsFixed(1)} • ${_bmiLabel(bmi)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: NutreeColors.teal,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                BmiRangeBar(bmi: bmi),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Weekly calories card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: nutreeCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Calories 7 ngày qua',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: NutreeColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Mục tiêu hiện tại: ${profile.targetCalories} kcal/ngày',
                  style: const TextStyle(
                    fontSize: 12,
                    color: NutreeColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 155,
                  child: BarChart(
                    BarChartData(
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (val, _) {
                              final idx = val.toInt();
                              if (idx < 0 || idx >= entries.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  DateFormat('dd/MM').format(entries[idx].key),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: NutreeColors.inkMuted,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < entries.length; i++)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: entries[i].value,
                                width: 18,
                                borderRadius: BorderRadius.circular(6),
                                color: entries[i].value > profile.targetCalories
                                    ? NutreeColors.over
                                    : NutreeColors.teal,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _previewTile(String label, BodyProgressPhoto photo) {
    return AspectRatio(
      aspectRatio: 0.86,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.file(
              File(photo.imagePath),
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  Container(color: NutreeColors.surfaceSoft),
            ),
            Positioned(
              left: 8,
              bottom: 8,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$label, ${DateFormat('dd/MM').format(photo.takenAt)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _bmiLabel(double bmi) {
    if (bmi < 18.5) return 'Thiếu cân';
    if (bmi < 25) return 'Bình thường';
    if (bmi < 30) return 'Thừa cân';
    return 'Béo phì';
  }

  Future<void> _logWeightDialog(BuildContext context) async {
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
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              final val = double.tryParse(ctrl.text.replaceAll(',', '.'));
              if (val != null && val > 25 && val < 300) {
                Navigator.pop(ctx, val);
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (w != null) {
      await controller.addWeight(w);
    }
  }
}

/// "Tôi" tab — Kế hoạch của tôi, Cô lập API riêng, Vacation, Supplements, Backup
class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _ageCtrl;
  late TextEditingController _heightCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _targetWeightCtrl;
  late TextEditingController _geminiKeyCtrl;
  late TextEditingController _geminiModelCtrl;
  late TextEditingController _ollamaUrlCtrl;
  late TextEditingController _ollamaModelCtrl;
  late TextEditingController _customUrlCtrl;
  late TextEditingController _customKeyCtrl;
  late TextEditingController _customModelCtrl;

  late Sex _sex;
  late ActivityLevel _activity;
  late GoalMode _goalMode;
  late AiProviderMode _aiMode;
  late bool _allowOnlineLookup;
  late bool _addBurnedToBudget;
  late bool _weeklyAdaptive;
  late bool _weeklyBalance;
  late bool _remMeals;
  late bool _remWater;
  late bool _remSupp;

  bool _obscureKey = true;
  bool _testingAi = false;
  String? _aiTestResult;

  @override
  void initState() {
    super.initState();
    _syncFromProfile(widget.controller.profile);
  }

  void _syncFromProfile(UserProfile p) {
    _nameCtrl = TextEditingController(text: p.name);
    _ageCtrl = TextEditingController(text: p.age.toString());
    _heightCtrl = TextEditingController(text: p.heightCm.toStringAsFixed(0));
    _weightCtrl = TextEditingController(text: p.weightKg.toStringAsFixed(1));
    _targetWeightCtrl =
        TextEditingController(text: p.targetWeightKg.toStringAsFixed(1));
    _geminiKeyCtrl = TextEditingController(text: p.geminiApiKey);
    _geminiModelCtrl = TextEditingController(text: p.geminiModel);
    _ollamaUrlCtrl = TextEditingController(text: p.ollamaUrl);
    _ollamaModelCtrl = TextEditingController(text: p.ollamaModel);
    _customUrlCtrl = TextEditingController(text: p.customApiUrl);
    _customKeyCtrl = TextEditingController(text: p.customApiKey);
    _customModelCtrl = TextEditingController(text: p.customModel);
    _sex = p.sex;
    _activity = p.activityLevel;
    _goalMode = p.goalMode;
    _aiMode = p.aiMode;
    _allowOnlineLookup = p.allowOnlineFoodLookup;
    _addBurnedToBudget = p.addBurnedCaloriesToBudget;
    _weeklyAdaptive = p.weeklyAdaptiveEnabled;
    _weeklyBalance = p.weeklyBalanceEnabled;
    _remMeals = p.reminderMealsEnabled;
    _remWater = p.reminderWaterEnabled;
    _remSupp = p.reminderSupplementEnabled;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _targetWeightCtrl.dispose();
    _geminiKeyCtrl.dispose();
    _geminiModelCtrl.dispose();
    _ollamaUrlCtrl.dispose();
    _ollamaModelCtrl.dispose();
    _customUrlCtrl.dispose();
    _customKeyCtrl.dispose();
    _customModelCtrl.dispose();
    super.dispose();
  }

  UserProfile _buildEditedProfile() {
    final cur = widget.controller.profile;
    return cur.copyWith(
      name: _nameCtrl.text.trim().isEmpty ? 'Bạn' : _nameCtrl.text.trim(),
      sex: _sex,
      age: (int.tryParse(_ageCtrl.text) ?? cur.age).clamp(12, 99),
      heightCm:
          (double.tryParse(_heightCtrl.text) ?? cur.heightCm).clamp(120, 230),
      weightKg:
          (double.tryParse(_weightCtrl.text) ?? cur.weightKg).clamp(30, 250),
      targetWeightKg:
          (double.tryParse(_targetWeightCtrl.text) ?? cur.targetWeightKg)
              .clamp(30, 250),
      activityLevel: _activity,
      goalMode: _goalMode,
      goalDeltaKcal: _goalMode.defaultDeltaKcal,
      aiMode: _aiMode,
      geminiApiKey: _geminiKeyCtrl.text.trim(),
      geminiModel: _geminiModelCtrl.text.trim().isEmpty
          ? 'gemini-3.5-flash-lite'
          : _geminiModelCtrl.text.trim(),
      ollamaUrl: _ollamaUrlCtrl.text.trim(),
      ollamaModel: _ollamaModelCtrl.text.trim(),
      customApiUrl: _customUrlCtrl.text.trim(),
      customApiKey: _customKeyCtrl.text.trim(),
      customModel: _customModelCtrl.text.trim(),
      allowOnlineFoodLookup: _allowOnlineLookup,
      addBurnedCaloriesToBudget: _addBurnedToBudget,
      weeklyAdaptiveEnabled: _weeklyAdaptive,
      weeklyBalanceEnabled: _weeklyBalance,
      reminderMealsEnabled: _remMeals,
      reminderWaterEnabled: _remWater,
      reminderSupplementEnabled: _remSupp,
    );
  }

  Future<void> _saveSettings() async {
    final edited = _buildEditedProfile();
    await widget.controller.saveProfile(edited, recalculateTargets: true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã lưu hồ sơ. Mục tiêu: ${widget.controller.profile.targetCalories} kcal/ngày',
          ),
        ),
      );
    }
  }

  Future<void> _testAiConnection() async {
    setState(() {
      _testingAi = true;
      _aiTestResult = null;
    });
    try {
      final edited = _buildEditedProfile();
      await widget.controller.saveProfile(edited, recalculateTargets: false);
      final msg = await widget.controller.ai.testConnection(edited);
      if (mounted) setState(() => _aiTestResult = '✓ $msg');
    } catch (e) {
      if (mounted) setState(() => _aiTestResult = '✗ $e');
    } finally {
      if (mounted) setState(() => _testingAi = false);
    }
  }

  Future<void> _openVacationSheet() async {
    final p = widget.controller.profile;
    var days = p.isOnVacationOn(DateTime.now())
        ? p.vacationDaysRemaining(DateTime.now())
        : 5;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: NutreeColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset(
                    'assets/images/vacation/vacation-umbrella.png',
                    height: 34,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.beach_access),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Chế độ nghỉ phép (Giữ streak)',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text('Số ngày nghỉ tính từ hôm nay: $days ngày',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Slider(
                value: days.toDouble(),
                min: 1,
                max: 21,
                divisions: 20,
                activeColor: NutreeColors.teal,
                onChanged: (v) => setS(() => days = v.round()),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (p.vacationStart != null)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          await widget.controller.saveProfile(
                            p.copyWith(clearVacation: true),
                            recalculateTargets: false,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: const Text('Tắt nghỉ phép'),
                      ),
                    ),
                  if (p.vacationStart != null) const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        final now = DateTime.now();
                        final start = DateTime(now.year, now.month, now.day);
                        final end = start.add(Duration(days: days - 1));
                        await widget.controller.saveProfile(
                          p.copyWith(vacationStart: start, vacationEnd: end),
                          recalculateTargets: false,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text('Bật nghỉ phép'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openSupplementsManager() async {
    final nameCtrl = TextEditingController();
    final doseCtrl = TextEditingController(text: '1 viên');
    final timingCtrl = TextEditingController(text: 'Sau bữa sáng');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: NutreeColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => ListenableBuilder(
        listenable: widget.controller,
        builder: (ctx, _) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            16,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Quản lý Thực phẩm bổ sung',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                ...widget.controller.supplements.map(
                  (s) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: nutreeCardDecoration(radius: 16),
                    child: ListTile(
                      title: Text(s.name,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${s.dosage} • ${s.timingLabel}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: s.id == null
                            ? null
                            : () => widget.controller.deleteSupplement(s.id!),
                      ),
                    ),
                  ),
                ),
                const Divider(height: 22),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Tên mới (vd: Omega-3, Creatine)'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: doseCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Liều dùng'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: timingCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Thời điểm'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      if (nameCtrl.text.trim().isEmpty) return;
                      await widget.controller.addSupplement(
                        SupplementItem(
                          name: nameCtrl.text.trim(),
                          dosage: doseCtrl.text.trim(),
                          timingLabel: timingCtrl.text.trim(),
                        ),
                      );
                      nameCtrl.clear();
                    },
                    child: const Text('Thêm thực phẩm bổ sung'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _exportBackup() async {
    final jsonStr = await LocalDb.instance.exportBackupJson();
    final dir = await getTemporaryDirectory();
    final file = File(p.join(
      dir.path,
      'nutries_backup_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.json',
    ));
    await file.writeAsString(jsonStr);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], text: 'Nutries JSON Backup'),
    );
  }

  Future<void> _importBackup() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (files.isEmpty || files.first.path == null) return;
    final content = await File(files.first.path!).readAsString();
    final count = await LocalDb.instance.importBackupJson(content);
    await widget.controller.reloadAll();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã import $count bản ghi vào SQLite local.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.controller.profile;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 155),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tôi',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: NutreeColors.forest,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              FilledButton(
                onPressed: _saveSettings,
                child: const Text('Lưu thay đổi'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Quick feature shortcuts matching original Nutries menu
          Container(
            decoration: nutreeCardDecoration(),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.calendar_month_outlined,
                      color: NutreeColors.forest),
                  title: const Text('Thực đơn tuần & Công thức',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${widget.controller.recipes.length} công thức'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          MealPlannerScreen(controller: widget.controller),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.restaurant_menu,
                      color: NutreeColors.teal),
                  title: const Text('Quét thực đơn quán ăn',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showMenuScanModal(context, widget.controller),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.accessibility_new,
                      color: NutreeColors.teal),
                  title: const Text('Cơ thể & Body Scan',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          BodyProgressScreen(controller: widget.controller),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.beach_access_outlined,
                      color: NutreeColors.over),
                  title: const Text('Chế độ nghỉ phép (Vacation)',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    profile.isOnVacationOn(DateTime.now())
                        ? 'Đang bật (còn ${profile.vacationDaysRemaining(DateTime.now())} ngày)'
                        : 'Đang tắt',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _openVacationSheet,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.medication_outlined,
                      color: NutreeColors.forest),
                  title: const Text('Thực phẩm bổ sung',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${widget.controller.supplements.length} loại'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _openSupplementsManager,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.emoji_events_outlined,
                      color: NutreeColors.fat),
                  title: const Text('Tổng kết tuần & Huy hiệu',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          WeeklyRecapScreen(controller: widget.controller),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Isolated Custom API / AI Configuration
          Container(
            padding: const EdgeInsets.all(18),
            decoration: nutreeCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cô lập mạng & Cấu hình API riêng',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'App cá nhân 100% không thanh toán. Chọn nguồn AI của riêng bạn hoặc chạy Offline hoàn toàn.',
                  style: TextStyle(fontSize: 12, color: NutreeColors.inkMuted),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AiProviderMode.values.map((m) {
                    final active = m == _aiMode;
                    return ChoiceChip(
                      label: Text(m.label, style: const TextStyle(fontSize: 12)),
                      selected: active,
                      selectedColor: NutreeColors.tealSoft,
                      onSelected: (_) => setState(() => _aiMode = m),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                if (_aiMode == AiProviderMode.gemini) ...[
                  TextField(
                    controller: _geminiKeyCtrl,
                    obscureText: _obscureKey,
                    decoration: InputDecoration(
                      labelText: 'Gemini API Key',
                      isDense: true,
                      suffixIcon: IconButton(
                        icon: Icon(_obscureKey
                            ? Icons.visibility
                            : Icons.visibility_off),
                        onPressed: () =>
                            setState(() => _obscureKey = !_obscureKey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _geminiModelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Gemini Model',
                      isDense: true,
                    ),
                  ),
                ] else if (_aiMode == AiProviderMode.ollama) ...[
                  TextField(
                    controller: _ollamaUrlCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Ollama URL (LAN/Local)',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _ollamaModelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Ollama Vision Model',
                      isDense: true,
                    ),
                  ),
                ] else if (_aiMode == AiProviderMode.custom) ...[
                  TextField(
                    controller: _customUrlCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Custom Base URL (OpenAI-compatible)',
                      helperText: 'vd: https://api.openai.com/v1 hoặc gateway riêng',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _customKeyCtrl,
                    obscureText: _obscureKey,
                    decoration: InputDecoration(
                      labelText: 'Bearer API Key (để trống nếu không cần)',
                      isDense: true,
                      suffixIcon: IconButton(
                        icon: Icon(_obscureKey
                            ? Icons.visibility
                            : Icons.visibility_off),
                        onPressed: () =>
                            setState(() => _obscureKey = !_obscureKey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _customModelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Model ID',
                      isDense: true,
                    ),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: NutreeColors.surfaceSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'Chế độ Offline 100%: Không gửi ảnh/chat ra ngoài. Vẫn dùng bình thường: log bữa, kho món SQLite, OCR nhãn MLKit, TDEE, nước, tập luyện, thực đơn local.',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Cho phép tra barcode OpenFoodFacts'),
                  subtitle: const Text('Tắt để cô lập mạng hoàn toàn khi quét mã'),
                  value: _aiMode == AiProviderMode.offline
                      ? false
                      : _allowOnlineLookup,
                  onChanged: _aiMode == AiProviderMode.offline
                      ? null
                      : (v) => setState(() => _allowOnlineLookup = v),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: NutreeColors.tealSoft,
                        foregroundColor: NutreeColors.forestDark,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: _testingAi ? null : _testAiConnection,
                      icon: _testingAi
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.bolt, size: 18),
                      label: const Text('Test Kết Nối'),
                    ),
                    const SizedBox(width: 10),
                    if (_aiTestResult != null)
                      Expanded(
                        child: Text(
                          _aiTestResult!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _aiTestResult!.startsWith('✓')
                                ? NutreeColors.teal
                                : NutreeColors.danger,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Kế hoạch của tôi (matching weekly_target-vi-light.webp)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: nutreeCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kế hoạch của tôi & TDEE',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  'BMR ${profile.bmr} • TDEE ${profile.tdee} • Mục tiêu ${profile.targetCalories} kcal',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: NutreeColors.teal,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                            labelText: 'Tên', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    DropdownButton<Sex>(
                      value: _sex,
                      onChanged: (v) {
                        if (v != null) setState(() => _sex = v);
                      },
                      items: const [
                        DropdownMenuItem(value: Sex.male, child: Text('Nam')),
                        DropdownMenuItem(value: Sex.female, child: Text('Nữ')),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Tuổi', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _heightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Cao (cm)', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _weightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Nặng (kg)', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _targetWeightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Target', isDense: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<ActivityLevel>(
                  initialValue: _activity,
                  decoration: const InputDecoration(
                    labelText: 'Mức vận động',
                    isDense: true,
                  ),
                  items: ActivityLevel.values
                      .map((a) => DropdownMenuItem(
                            value: a,
                            child: Text('${a.label} (${a.subtitle})'),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _activity = v);
                  },
                ),
                const SizedBox(height: 10),
                SegmentedButton<GoalMode>(
                  segments: GoalMode.values
                      .map((g) => ButtonSegment(value: g, label: Text(g.label)))
                      .toList(),
                  selected: {_goalMode},
                  onSelectionChanged: (s) =>
                      setState(() => _goalMode = s.first),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Cộng calo tập luyện vào mục tiêu ngày'),
                  value: _addBurnedToBudget,
                  onChanged: (v) => setState(() => _addBurnedToBudget = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Cập nhật mục tiêu mỗi tuần (Adaptive)'),
                  value: _weeklyAdaptive,
                  onChanged: (v) => setState(() => _weeklyAdaptive = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Cân bằng tuần (Weekly Balance)'),
                  value: _weeklyBalance,
                  onChanged: (v) => setState(() => _weeklyBalance = v),
                ),
                const Divider(),
                const Text(
                  'Nhắc nhở thông minh trong app',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Nhắc ghi bữa ăn'),
                  value: _remMeals,
                  onChanged: (v) => setState(() => _remMeals = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Nhắc uống nước'),
                  value: _remWater,
                  onChanged: (v) => setState(() => _remWater = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Nhắc thực phẩm bổ sung'),
                  value: _remSupp,
                  onChanged: (v) => setState(() => _remSupp = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Backup & Restore
          Container(
            padding: const EdgeInsets.all(18),
            decoration: nutreeCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sao lưu & Khôi phục dữ liệu (SQLite)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Xuất toàn bộ nhật ký bữa ăn, nước, tập luyện, giấc ngủ, công thức ra JSON (không kèm API key).',
                  style: TextStyle(fontSize: 12, color: NutreeColors.inkMuted),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _exportBackup,
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Export JSON'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _importBackup,
                        icon: const Icon(Icons.download),
                        label: const Text('Import JSON'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
