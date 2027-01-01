import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../state/app_controller.dart';
import '../theme/nutree_theme.dart';

class WeeklyRecapScreen extends StatelessWidget {
  const WeeklyRecapScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final now = controller.selectedDate;
    final start = now.subtract(const Duration(days: 6));
    final rangeStr =
        '${DateFormat('dd/MM').format(start)} – ${DateFormat('dd/MM').format(now)}';

    final cals = controller.weeklyCalories.values.where((v) => v > 0).toList();
    final avgCal = cals.isEmpty
        ? 0
        : (cals.reduce((a, b) => a + b) / cals.length).round();

    final weekWorkouts = controller.recentWorkouts.where((w) {
      final d = DateTime(w.loggedAt.year, w.loggedAt.month, w.loggedAt.day);
      return !d.isBefore(DateTime(start.year, start.month, start.day)) &&
          !d.isAfter(DateTime(now.year, now.month, now.day));
    }).toList();
    final workoutMin =
        weekWorkouts.fold<int>(0, (s, w) => s + w.durationMin);
    final burned =
        weekWorkouts.fold<double>(0, (s, w) => s + w.caloriesBurned).round();

    final sleepHours = controller.recentSleeps.isEmpty
        ? 0.0
        : controller.recentSleeps
                .take(7)
                .fold<double>(0, (s, e) => s + e.hours) /
            controller.recentSleeps.take(7).length;

    final badges = controller.computeBadges();

    return Scaffold(
      backgroundColor: NutreeColors.background,
      appBar: AppBar(
        title: const Text(
          'Tổng kết tuần & Huy hiệu',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [NutreeColors.forest, NutreeColors.teal],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tổng kết tuần $rangeStr',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Chuỗi ${controller.streak} ngày kiên trì',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _statTile('Calo TB/ngày', '$avgCal kcal'),
                    const SizedBox(width: 10),
                    _statTile('Số ngày ghi', '${cals.length}/7 ngày'),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _statTile('Tập luyện', '${weekWorkouts.length} buổi ($workoutMin ph)'),
                    const SizedBox(width: 10),
                    _statTile('Tiêu hao & Ngủ', '$burned kcal • ${sleepHours.toStringAsFixed(1)}h'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Huy hiệu thành tích',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: NutreeColors.forest,
            ),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: badges.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.92,
            ),
            itemBuilder: (_, idx) {
              final b = badges[idx];
              return Opacity(
                opacity: b.unlocked ? 1.0 : 0.55,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: nutreeCardDecoration(radius: 22),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        b.assetPath,
                        height: 68,
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.emoji_events,
                            size: 48,
                            color: NutreeColors.fat),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        b.title,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        b.progressText,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: b.unlocked
                              ? NutreeColors.teal
                              : NutreeColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _statTile(String label, String val) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
            const SizedBox(height: 3),
            Text(
              val,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
