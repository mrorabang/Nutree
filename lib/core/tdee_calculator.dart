import 'dart:math' as math;

import '../models/nutrition_models.dart';

class TargetBreakdown {
  const TargetBreakdown({
    required this.bmr,
    required this.tdee,
    required this.targetCalories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.fiberG,
    required this.waterMl,
  });

  final int bmr;
  final int tdee;
  final int targetCalories;
  final int proteinG;
  final int carbsG;
  final int fatG;
  final int fiberG;
  final int waterMl;
}

class AdaptiveRecommendation {
  const AdaptiveRecommendation({
    required this.suggestedDeltaKcal,
    required this.weeklyChangeKg,
    required this.reason,
  });

  final int suggestedDeltaKcal;
  final double weeklyChangeKg;
  final String reason;
}

class DayScoreResult {
  const DayScoreResult({
    required this.score,
    required this.verdict,
    required this.highlights,
  });

  final int score;
  final String verdict;
  final List<String> highlights;
}

/// Offline Mifflin-St Jeor TDEE + macro + adaptive trend + U.S. Navy body fat calculator.
class TdeeCalculator {
  static TargetBreakdown calculateTargets({
    required Sex sex,
    required int age,
    required double heightCm,
    required double weightKg,
    required ActivityLevel activityLevel,
    required GoalMode goalMode,
    int? customDeltaKcal,
  }) {
    final sexOffset = sex == Sex.male ? 5.0 : -161.0;
    final bmrRaw =
        (10.0 * weightKg) + (6.25 * heightCm) - (5.0 * age) + sexOffset;
    final bmr = bmrRaw.round().clamp(900, 4000);
    final tdee = (bmr * activityLevel.factor).round();

    final delta = customDeltaKcal ?? goalMode.defaultDeltaKcal;
    final minFloor = sex == Sex.male ? 1400 : 1200;
    final targetCalories = math.max(minFloor, tdee + delta);

    final proteinFactor = switch (goalMode) {
      GoalMode.lose => 2.0,
      GoalMode.maintain => 1.7,
      GoalMode.gain => 1.9,
    };
    final proteinG = (weightKg * proteinFactor).round().clamp(60, 260);
    final fatG = ((targetCalories * 0.27) / 9.0).round().clamp(35, 140);
    final remainingKcal =
        math.max(200, targetCalories - (proteinG * 4) - (fatG * 9));
    final carbsG = (remainingKcal / 4.0).round();
    final fiberG = ((targetCalories / 1000.0) * 14.0).round().clamp(20, 50);
    final waterMl = (weightKg * 35.0).round().clamp(1800, 4500);

    return TargetBreakdown(
      bmr: bmr,
      tdee: tdee,
      targetCalories: targetCalories,
      proteinG: proteinG,
      carbsG: carbsG,
      fatG: fatG,
      fiberG: fiberG,
      waterMl: waterMl,
    );
  }

  /// U.S. Navy body-fat estimation in percent.
  static double estimateBodyFatNavy({
    required Sex sex,
    required double heightCm,
    required double neckCm,
    required double waistCm,
    double? hipCm,
  }) {
    final log10 = (double x) => math.log(math.max(x, 1.0)) / math.ln10;
    if (sex == Sex.male) {
      final diff = math.max(waistCm - neckCm, 5.0);
      final denom =
          1.0324 - 0.19077 * log10(diff) + 0.15456 * log10(heightCm);
      final pct = (495.0 / math.max(denom, 0.5)) - 450.0;
      return pct.clamp(4.0, 55.0);
    } else {
      final hip = hipCm ?? (waistCm + 16.0);
      final sum = math.max(waistCm + hip - neckCm, 10.0);
      final denom =
          1.29579 - 0.35004 * log10(sum) + 0.22100 * log10(heightCm);
      final pct = (495.0 / math.max(denom, 0.5)) - 450.0;
      return pct.clamp(8.0, 60.0);
    }
  }

  static double calculateWorkoutCalories({
    required WorkoutType type,
    required double weightKg,
    required int durationMin,
    int intensity = 2,
  }) {
    final mult = switch (intensity) {
      1 => 0.82,
      3 => 1.22,
      _ => 1.0,
    };
    return (type.met * mult * weightKg * (durationMin / 60.0)).roundToDouble();
  }

  static DayScoreResult calculateDayScore({
    required UserProfile profile,
    required DailySummary summary,
  }) {
    if (summary.mealCount == 0 && summary.waterMl == 0) {
      return const DayScoreResult(
        score: 0,
        verdict: 'Chưa có dữ liệu',
        highlights: ['Ghi bữa đầu tiên để chấm điểm dinh dưỡng hôm nay'],
      );
    }

    final budget = profile.targetCalories +
        (profile.addBurnedCaloriesToBudget
            ? summary.caloriesBurned.round()
            : 0);
    final calRatio = budget > 0 ? summary.calories / budget : 0.0;
    final calDiff = (1.0 - calRatio).abs();
    final calScore = (40.0 * (1.0 - (calDiff / 0.45).clamp(0.0, 1.0))).round();

    final protRatio = profile.targetProteinG > 0
        ? (summary.proteinG / profile.targetProteinG).clamp(0.0, 1.15)
        : 0.0;
    final protScore = (25.0 * (protRatio / 1.0).clamp(0.0, 1.0)).round();

    final fibRatio = profile.targetFiberG > 0
        ? (summary.fiberG / profile.targetFiberG).clamp(0.0, 1.0)
        : 0.0;
    final fibScore = (15.0 * fibRatio).round();

    final waterRatio = profile.targetWaterMl > 0
        ? (summary.waterMl / profile.targetWaterMl).clamp(0.0, 1.0)
        : 0.0;
    final waterScore = (20.0 * waterRatio).round();

    final total = (calScore + protScore + fibScore + waterScore).clamp(0, 100);
    final verdict = total >= 80
        ? 'Xuất sắc'
        : total >= 65
            ? 'Tốt'
            : total >= 45
                ? 'Khá ổn'
                : 'Cần cải thiện';

    final highlights = <String>[];
    if (summary.fiberG < profile.targetFiberG * 0.7) {
      highlights.add('Chất xơ còn thấp');
    } else {
      highlights.add('Chất xơ đạt chuẩn');
    }
    if (summary.proteinG >= profile.targetProteinG * 0.85) {
      highlights.add('Đủ đạm');
    } else {
      highlights.add('Cần thêm đạm');
    }

    return DayScoreResult(score: total, verdict: verdict, highlights: highlights);
  }

  /// Compares recent 7-day weight trend against expected weekly weight delta.
  static AdaptiveRecommendation? computeAdaptiveAdjustment({
    required List<WeightLog> logs,
    required GoalMode goalMode,
    required int currentTargetCalories,
  }) {
    if (logs.length < 4) return null;
    final sorted = [...logs]..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
    final spanDays =
        sorted.last.loggedAt.difference(sorted.first.loggedAt).inHours / 24.0;
    if (spanDays < 5.0) return null;

    final mid = sorted.length ~/ 2;
    final earlyAvg =
        sorted.take(mid).fold<double>(0, (s, e) => s + e.weightKg) / mid;
    final lateAvg =
        sorted.skip(mid).fold<double>(0, (s, e) => s + e.weightKg) /
            (sorted.length - mid);

    final weeklyChangeKg = ((lateAvg - earlyAvg) / spanDays) * 7.0;

    if (goalMode == GoalMode.lose && weeklyChangeKg > -0.15) {
      return AdaptiveRecommendation(
        suggestedDeltaKcal: -150,
        weeklyChangeKg: weeklyChangeKg,
        reason:
            'Cân nặng giảm chậm (${weeklyChangeKg.toStringAsFixed(2)} kg/tuần). Đề xuất giảm 150 kcal/ngày.',
      );
    }
    if (goalMode == GoalMode.lose && weeklyChangeKg < -0.9) {
      return AdaptiveRecommendation(
        suggestedDeltaKcal: 150,
        weeklyChangeKg: weeklyChangeKg,
        reason:
            'Giảm hơi nhanh (${weeklyChangeKg.toStringAsFixed(2)} kg/tuần). Đề xuất tăng nhẹ 150 kcal/ngày để giữ cơ.',
      );
    }
    if (goalMode == GoalMode.gain && weeklyChangeKg < 0.1) {
      return AdaptiveRecommendation(
        suggestedDeltaKcal: 150,
        weeklyChangeKg: weeklyChangeKg,
        reason:
            'Chưa tăng cân rõ (${weeklyChangeKg.toStringAsFixed(2)} kg/tuần). Đề xuất cộng 150 kcal/ngày.',
      );
    }
    if (goalMode == GoalMode.maintain && weeklyChangeKg.abs() > 0.35) {
      final adj = weeklyChangeKg > 0 ? -120 : 120;
      return AdaptiveRecommendation(
        suggestedDeltaKcal: adj,
        weeklyChangeKg: weeklyChangeKg,
        reason:
            'Cân nặng dao động ${weeklyChangeKg.toStringAsFixed(2)} kg/tuần. Đề xuất chỉnh ${adj > 0 ? '+' : ''}$adj kcal/ngày.',
      );
    }

    return AdaptiveRecommendation(
      suggestedDeltaKcal: 0,
      weeklyChangeKg: weeklyChangeKg,
      reason:
          'Tiến độ đang chuẩn (${weeklyChangeKg.toStringAsFixed(2)} kg/tuần) ở mức $currentTargetCalories kcal/ngày.',
    );
  }
}
