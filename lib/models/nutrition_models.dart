import 'dart:convert';

enum Sex { male, female }

enum AiProviderMode {
  gemini('Gemini API'),
  ollama('Ollama (Local/LAN)'),
  custom('API riêng (OpenAI-compatible)'),
  offline('Offline 100%');

  const AiProviderMode(this.label);
  final String label;

  static AiProviderMode fromString(String value) {
    return AiProviderMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AiProviderMode.gemini,
    );
  }
}

enum ActivityLevel {
  sedentary(1.2, 'Ít vận động', 'Văn phòng, ít đi lại'),
  light(1.375, 'Nhẹ nhàng', 'Tập 1–3 buổi/tuần'),
  moderate(1.55, 'Vừa phải', 'Tập 3–5 buổi/tuần'),
  active(1.725, 'Năng động', 'Tập 6–7 buổi/tuần'),
  veryActive(1.9, 'Rất nặng', 'Vận động viên / lao động nặng');

  const ActivityLevel(this.factor, this.label, this.subtitle);
  final double factor;
  final String label;
  final String subtitle;

  static ActivityLevel fromString(String value) {
    return ActivityLevel.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ActivityLevel.moderate,
    );
  }
}

enum GoalMode {
  lose('Giảm mỡ', -400),
  maintain('Giữ cân', 0),
  gain('Tăng cơ', 300);

  const GoalMode(this.label, this.defaultDeltaKcal);
  final String label;
  final int defaultDeltaKcal;

  static GoalMode fromString(String value) {
    return GoalMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => GoalMode.lose,
    );
  }
}

enum MealType {
  breakfast('Sáng'),
  lunch('Trưa'),
  dinner('Tối'),
  snack('Phụ');

  const MealType(this.label);
  final String label;

  static MealType fromString(String value) {
    return MealType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MealType.snack,
    );
  }

  static MealType inferFromTime(DateTime dt) {
    final h = dt.hour;
    if (h >= 5 && h < 10) return MealType.breakfast;
    if (h >= 10 && h < 14) return MealType.lunch;
    if (h >= 17 && h < 22) return MealType.dinner;
    return MealType.snack;
  }
}

enum WorkoutType {
  running('Chạy bộ', 9.0),
  gym('Tập Gym / Tạ', 6.0),
  swimming('Bơi lội', 7.5),
  cycling('Đạp xe', 7.0),
  walking('Đi bộ', 3.8),
  yoga('Yoga / Giãn cơ', 3.0),
  hiit('HIIT / Cardio', 8.5),
  other('Khác', 5.0);

  const WorkoutType(this.label, this.met);
  final String label;
  final double met;

  static WorkoutType fromString(String value) {
    return WorkoutType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => WorkoutType.other,
    );
  }
}

class UserProfile {
  const UserProfile({
    this.id = 1,
    required this.name,
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.targetWeightKg,
    required this.activityLevel,
    required this.goalMode,
    required this.goalDeltaKcal,
    required this.bmr,
    required this.tdee,
    required this.targetCalories,
    required this.targetProteinG,
    required this.targetCarbsG,
    required this.targetFatG,
    required this.targetFiberG,
    required this.targetWaterMl,
    this.geminiApiKey = '',
    this.geminiModel = 'gemini-3.5-flash-lite',
    this.useOllama = false,
    this.ollamaUrl = 'http://192.168.1.100:11434',
    this.ollamaModel = 'qwen2.5vl:7b',
    AiProviderMode? aiMode,
    this.customApiUrl = 'https://api.openai.com/v1',
    this.customApiKey = '',
    this.customModel = 'gpt-4o-mini',
    this.allowOnlineFoodLookup = true,
    this.addBurnedCaloriesToBudget = true,
    this.weeklyAdaptiveEnabled = true,
    this.weeklyBalanceEnabled = false,
    this.trainingLevel = 'Trung bình',
    this.vacationStart,
    this.vacationEnd,
    this.reminderMealsEnabled = true,
    this.reminderWaterEnabled = true,
    this.reminderSupplementEnabled = true,
    required this.updatedAt,
  }) : _aiMode = aiMode;

  final int id;
  final String name;
  final Sex sex;
  final int age;
  final double heightCm;
  final double weightKg;
  final double targetWeightKg;
  final ActivityLevel activityLevel;
  final GoalMode goalMode;
  final int goalDeltaKcal;
  final int bmr;
  final int tdee;
  final int targetCalories;
  final int targetProteinG;
  final int targetCarbsG;
  final int targetFatG;
  final int targetFiberG;
  final int targetWaterMl;
  final String geminiApiKey;
  final String geminiModel;
  final bool useOllama;
  final String ollamaUrl;
  final String ollamaModel;
  final AiProviderMode? _aiMode;
  final String customApiUrl;
  final String customApiKey;
  final String customModel;
  final bool allowOnlineFoodLookup;
  final bool addBurnedCaloriesToBudget;
  final bool weeklyAdaptiveEnabled;
  final bool weeklyBalanceEnabled;
  final String trainingLevel;
  final DateTime? vacationStart;
  final DateTime? vacationEnd;
  final bool reminderMealsEnabled;
  final bool reminderWaterEnabled;
  final bool reminderSupplementEnabled;
  final DateTime updatedAt;

  AiProviderMode get aiMode =>
      _aiMode ?? (useOllama ? AiProviderMode.ollama : AiProviderMode.gemini);

  bool get isOfflineMode => aiMode == AiProviderMode.offline;

  bool get hasAiConfigured {
    switch (aiMode) {
      case AiProviderMode.gemini:
        return geminiApiKey.trim().isNotEmpty;
      case AiProviderMode.ollama:
        return ollamaUrl.trim().isNotEmpty;
      case AiProviderMode.custom:
        return customApiUrl.trim().isNotEmpty;
      case AiProviderMode.offline:
        return false;
    }
  }

  bool isOnVacationOn(DateTime date) {
    if (vacationStart == null || vacationEnd == null) return false;
    final d = DateTime(date.year, date.month, date.day);
    final s = DateTime(
        vacationStart!.year, vacationStart!.month, vacationStart!.day);
    final e =
        DateTime(vacationEnd!.year, vacationEnd!.month, vacationEnd!.day);
    return !d.isBefore(s) && !d.isAfter(e);
  }

  int vacationDaysRemaining(DateTime now) {
    if (!isOnVacationOn(now) || vacationEnd == null) return 0;
    final d = DateTime(now.year, now.month, now.day);
    final e =
        DateTime(vacationEnd!.year, vacationEnd!.month, vacationEnd!.day);
    return e.difference(d).inDays + 1;
  }

  UserProfile copyWith({
    String? name,
    Sex? sex,
    int? age,
    double? heightCm,
    double? weightKg,
    double? targetWeightKg,
    ActivityLevel? activityLevel,
    GoalMode? goalMode,
    int? goalDeltaKcal,
    int? bmr,
    int? tdee,
    int? targetCalories,
    int? targetProteinG,
    int? targetCarbsG,
    int? targetFatG,
    int? targetFiberG,
    int? targetWaterMl,
    String? geminiApiKey,
    String? geminiModel,
    bool? useOllama,
    String? ollamaUrl,
    String? ollamaModel,
    AiProviderMode? aiMode,
    String? customApiUrl,
    String? customApiKey,
    String? customModel,
    bool? allowOnlineFoodLookup,
    bool? addBurnedCaloriesToBudget,
    bool? weeklyAdaptiveEnabled,
    bool? weeklyBalanceEnabled,
    String? trainingLevel,
    DateTime? vacationStart,
    DateTime? vacationEnd,
    bool clearVacation = false,
    bool? reminderMealsEnabled,
    bool? reminderWaterEnabled,
    bool? reminderSupplementEnabled,
    DateTime? updatedAt,
  }) {
    final resolvedMode = aiMode ??
        (useOllama != null
            ? (useOllama ? AiProviderMode.ollama : this.aiMode)
            : this.aiMode);
    return UserProfile(
      id: id,
      name: name ?? this.name,
      sex: sex ?? this.sex,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      activityLevel: activityLevel ?? this.activityLevel,
      goalMode: goalMode ?? this.goalMode,
      goalDeltaKcal: goalDeltaKcal ?? this.goalDeltaKcal,
      bmr: bmr ?? this.bmr,
      tdee: tdee ?? this.tdee,
      targetCalories: targetCalories ?? this.targetCalories,
      targetProteinG: targetProteinG ?? this.targetProteinG,
      targetCarbsG: targetCarbsG ?? this.targetCarbsG,
      targetFatG: targetFatG ?? this.targetFatG,
      targetFiberG: targetFiberG ?? this.targetFiberG,
      targetWaterMl: targetWaterMl ?? this.targetWaterMl,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      geminiModel: geminiModel ?? this.geminiModel,
      useOllama: resolvedMode == AiProviderMode.ollama,
      ollamaUrl: ollamaUrl ?? this.ollamaUrl,
      ollamaModel: ollamaModel ?? this.ollamaModel,
      aiMode: resolvedMode,
      customApiUrl: customApiUrl ?? this.customApiUrl,
      customApiKey: customApiKey ?? this.customApiKey,
      customModel: customModel ?? this.customModel,
      allowOnlineFoodLookup:
          allowOnlineFoodLookup ?? this.allowOnlineFoodLookup,
      addBurnedCaloriesToBudget:
          addBurnedCaloriesToBudget ?? this.addBurnedCaloriesToBudget,
      weeklyAdaptiveEnabled:
          weeklyAdaptiveEnabled ?? this.weeklyAdaptiveEnabled,
      weeklyBalanceEnabled: weeklyBalanceEnabled ?? this.weeklyBalanceEnabled,
      trainingLevel: trainingLevel ?? this.trainingLevel,
      vacationStart: clearVacation ? null : (vacationStart ?? this.vacationStart),
      vacationEnd: clearVacation ? null : (vacationEnd ?? this.vacationEnd),
      reminderMealsEnabled: reminderMealsEnabled ?? this.reminderMealsEnabled,
      reminderWaterEnabled: reminderWaterEnabled ?? this.reminderWaterEnabled,
      reminderSupplementEnabled:
          reminderSupplementEnabled ?? this.reminderSupplementEnabled,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'sex': sex.name,
        'age': age,
        'height_cm': heightCm,
        'weight_kg': weightKg,
        'target_weight_kg': targetWeightKg,
        'activity_level': activityLevel.name,
        'goal_mode': goalMode.name,
        'goal_delta_kcal': goalDeltaKcal,
        'bmr': bmr,
        'tdee': tdee,
        'target_calories': targetCalories,
        'target_protein_g': targetProteinG,
        'target_carbs_g': targetCarbsG,
        'target_fat_g': targetFatG,
        'target_fiber_g': targetFiberG,
        'target_water_ml': targetWaterMl,
        'gemini_api_key': geminiApiKey,
        'gemini_model': geminiModel,
        'use_ollama': aiMode == AiProviderMode.ollama ? 1 : 0,
        'ollama_url': ollamaUrl,
        'ollama_model': ollamaModel,
        'ai_mode': aiMode.name,
        'custom_api_url': customApiUrl,
        'custom_api_key': customApiKey,
        'custom_model': customModel,
        'allow_online_food_lookup': allowOnlineFoodLookup ? 1 : 0,
        'add_burned_calories': addBurnedCaloriesToBudget ? 1 : 0,
        'weekly_adaptive_enabled': weeklyAdaptiveEnabled ? 1 : 0,
        'weekly_balance_enabled': weeklyBalanceEnabled ? 1 : 0,
        'training_level': trainingLevel,
        'vacation_start': vacationStart?.toIso8601String(),
        'vacation_end': vacationEnd?.toIso8601String(),
        'reminder_meals': reminderMealsEnabled ? 1 : 0,
        'reminder_water': reminderWaterEnabled ? 1 : 0,
        'reminder_supplement': reminderSupplementEnabled ? 1 : 0,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    final useOl = ((map['use_ollama'] as int?) ?? 0) == 1;
    final rawMode = map['ai_mode'] as String?;
    final parsedMode = rawMode != null && rawMode.isNotEmpty
        ? AiProviderMode.fromString(rawMode)
        : (useOl ? AiProviderMode.ollama : AiProviderMode.gemini);

    return UserProfile(
      id: (map['id'] as int?) ?? 1,
      name: (map['name'] as String?) ?? 'Bạn',
      sex: (map['sex'] as String?) == 'female' ? Sex.female : Sex.male,
      age: (map['age'] as int?) ?? 26,
      heightCm: (map['height_cm'] as num?)?.toDouble() ?? 172.0,
      weightKg: (map['weight_kg'] as num?)?.toDouble() ?? 70.0,
      targetWeightKg: (map['target_weight_kg'] as num?)?.toDouble() ?? 66.0,
      activityLevel: ActivityLevel.fromString(
          (map['activity_level'] as String?) ?? 'moderate'),
      goalMode: GoalMode.fromString((map['goal_mode'] as String?) ?? 'lose'),
      goalDeltaKcal: (map['goal_delta_kcal'] as int?) ?? -400,
      bmr: (map['bmr'] as int?) ?? 1650,
      tdee: (map['tdee'] as int?) ?? 2400,
      targetCalories: (map['target_calories'] as int?) ?? 2000,
      targetProteinG: (map['target_protein_g'] as int?) ?? 140,
      targetCarbsG: (map['target_carbs_g'] as int?) ?? 210,
      targetFatG: (map['target_fat_g'] as int?) ?? 65,
      targetFiberG: (map['target_fiber_g'] as int?) ?? 28,
      targetWaterMl: (map['target_water_ml'] as int?) ?? 2500,
      geminiApiKey: (map['gemini_api_key'] as String?) ?? '',
      geminiModel: (map['gemini_model'] as String?) ?? 'gemini-3.5-flash-lite',
      useOllama: useOl,
      ollamaUrl:
          (map['ollama_url'] as String?) ?? 'http://192.168.1.100:11434',
      ollamaModel: (map['ollama_model'] as String?) ?? 'qwen2.5vl:7b',
      aiMode: parsedMode,
      customApiUrl:
          (map['custom_api_url'] as String?) ?? 'https://api.openai.com/v1',
      customApiKey: (map['custom_api_key'] as String?) ?? '',
      customModel: (map['custom_model'] as String?) ?? 'gpt-4o-mini',
      allowOnlineFoodLookup:
          ((map['allow_online_food_lookup'] as int?) ?? 1) == 1,
      addBurnedCaloriesToBudget:
          ((map['add_burned_calories'] as int?) ?? 1) == 1,
      weeklyAdaptiveEnabled:
          ((map['weekly_adaptive_enabled'] as int?) ?? 1) == 1,
      weeklyBalanceEnabled:
          ((map['weekly_balance_enabled'] as int?) ?? 0) == 1,
      trainingLevel: (map['training_level'] as String?) ?? 'Trung bình',
      vacationStart: map['vacation_start'] == null
          ? null
          : DateTime.tryParse(map['vacation_start'] as String),
      vacationEnd: map['vacation_end'] == null
          ? null
          : DateTime.tryParse(map['vacation_end'] as String),
      reminderMealsEnabled: ((map['reminder_meals'] as int?) ?? 1) == 1,
      reminderWaterEnabled: ((map['reminder_water'] as int?) ?? 1) == 1,
      reminderSupplementEnabled:
          ((map['reminder_supplement'] as int?) ?? 1) == 1,
      updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

class MealItemBreakdown {
  const MealItemBreakdown({
    required this.name,
    required this.portion,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.fiberG = 0,
  });

  final String name;
  final String portion;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;

  MealItemBreakdown scaled(double factor) => MealItemBreakdown(
        name: name,
        portion: portion,
        calories: calories * factor,
        proteinG: proteinG * factor,
        carbsG: carbsG * factor,
        fatG: fatG * factor,
        fiberG: fiberG * factor,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'portion': portion,
        'calories': calories,
        'protein_g': proteinG,
        'carbs_g': carbsG,
        'fat_g': fatG,
        'fiber_g': fiberG,
      };

  factory MealItemBreakdown.fromJson(Map<String, dynamic> json) {
    return MealItemBreakdown(
      name: (json['name'] ?? 'Món ăn').toString(),
      portion: (json['portion'] ?? '1 phần').toString(),
      calories: (json['calories'] as num?)?.toDouble() ?? 0,
      proteinG: (json['protein_g'] as num?)?.toDouble() ?? 0,
      carbsG: (json['carbs_g'] as num?)?.toDouble() ?? 0,
      fatG: (json['fat_g'] as num?)?.toDouble() ?? 0,
      fiberG: (json['fiber_g'] as num?)?.toDouble() ?? 0,
    );
  }
}

class AiMealAnalysis {
  const AiMealAnalysis({
    required this.dishName,
    required this.portionDesc,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.fiberG,
    required this.items,
    required this.confidence,
    required this.notes,
  });

  final String dishName;
  final String portionDesc;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final List<MealItemBreakdown> items;
  final double confidence;
  final String notes;

  AiMealAnalysis scaled(double factor) => AiMealAnalysis(
        dishName: dishName,
        portionDesc: factor == 1.0 ? portionDesc : '${factor}x ($portionDesc)',
        calories: calories * factor,
        proteinG: proteinG * factor,
        carbsG: carbsG * factor,
        fatG: fatG * factor,
        fiberG: fiberG * factor,
        items: items.map((e) => e.scaled(factor)).toList(),
        confidence: confidence,
        notes: notes,
      );

  factory AiMealAnalysis.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? const [];
    final parsedItems = rawItems
        .whereType<Map>()
        .map((e) => MealItemBreakdown.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final sumCal = parsedItems.fold<double>(0, (s, e) => s + e.calories);
    final sumP = parsedItems.fold<double>(0, (s, e) => s + e.proteinG);
    final sumC = parsedItems.fold<double>(0, (s, e) => s + e.carbsG);
    final sumF = parsedItems.fold<double>(0, (s, e) => s + e.fatG);
    final sumFib = parsedItems.fold<double>(0, (s, e) => s + e.fiberG);

    final totalCal = (json['total_calories'] as num?)?.toDouble() ??
        (json['calories'] as num?)?.toDouble() ??
        sumCal;
    final totalP = (json['protein_g'] as num?)?.toDouble() ?? sumP;
    final totalC = (json['carbs_g'] as num?)?.toDouble() ?? sumC;
    final totalF = (json['fat_g'] as num?)?.toDouble() ?? sumF;
    final totalFib = (json['fiber_g'] as num?)?.toDouble() ?? sumFib;

    return AiMealAnalysis(
      dishName: (json['dish_name'] ?? json['name'] ?? 'Bữa ăn AI').toString(),
      portionDesc: (json['portion_desc'] ?? '1 phần').toString(),
      calories: totalCal,
      proteinG: totalP,
      carbsG: totalC,
      fatG: totalF,
      fiberG: totalFib,
      items: parsedItems,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.85,
      notes: (json['notes'] ?? json['health_tip'] ?? '').toString(),
    );
  }
}

class MealLog {
  const MealLog({
    this.id,
    required this.loggedAt,
    required this.mealType,
    required this.name,
    required this.portionDesc,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.fiberG,
    required this.source,
    this.imagePath,
    this.items = const [],
    this.confidence = 1.0,
    this.notes = '',
    this.isFavorite = false,
  });

  final int? id;
  final DateTime loggedAt;
  final MealType mealType;
  final String name;
  final String portionDesc;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final String source;
  final String? imagePath;
  final List<MealItemBreakdown> items;
  final double confidence;
  final String notes;
  final bool isFavorite;

  MealLog copyWith({
    int? id,
    DateTime? loggedAt,
    MealType? mealType,
    String? name,
    String? portionDesc,
    double? calories,
    double? proteinG,
    double? carbsG,
    double? fatG,
    double? fiberG,
    String? source,
    String? imagePath,
    List<MealItemBreakdown>? items,
    double? confidence,
    String? notes,
    bool? isFavorite,
  }) {
    return MealLog(
      id: id ?? this.id,
      loggedAt: loggedAt ?? this.loggedAt,
      mealType: mealType ?? this.mealType,
      name: name ?? this.name,
      portionDesc: portionDesc ?? this.portionDesc,
      calories: calories ?? this.calories,
      proteinG: proteinG ?? this.proteinG,
      carbsG: carbsG ?? this.carbsG,
      fatG: fatG ?? this.fatG,
      fiberG: fiberG ?? this.fiberG,
      source: source ?? this.source,
      imagePath: imagePath ?? this.imagePath,
      items: items ?? this.items,
      confidence: confidence ?? this.confidence,
      notes: notes ?? this.notes,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'logged_at': loggedAt.toIso8601String(),
        'meal_type': mealType.name,
        'name': name,
        'portion_desc': portionDesc,
        'calories': calories,
        'protein_g': proteinG,
        'carbs_g': carbsG,
        'fat_g': fatG,
        'fiber_g': fiberG,
        'source': source,
        'image_path': imagePath,
        'items_json': jsonEncode(items.map((e) => e.toJson()).toList()),
        'confidence': confidence,
        'notes': notes,
        'is_favorite': isFavorite ? 1 : 0,
      };

  factory MealLog.fromMap(Map<String, dynamic> map) {
    List<MealItemBreakdown> parsedItems = const [];
    final rawJson = map['items_json'] as String?;
    if (rawJson != null && rawJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJson);
        if (decoded is List) {
          parsedItems = decoded
              .whereType<Map>()
              .map((e) =>
                  MealItemBreakdown.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (_) {}
    }

    return MealLog(
      id: map['id'] as int?,
      loggedAt: DateTime.parse(map['logged_at'] as String),
      mealType: MealType.fromString((map['meal_type'] as String?) ?? 'snack'),
      name: map['name'] as String,
      portionDesc: (map['portion_desc'] as String?) ?? '1 phần',
      calories: (map['calories'] as num).toDouble(),
      proteinG: (map['protein_g'] as num).toDouble(),
      carbsG: (map['carbs_g'] as num).toDouble(),
      fatG: (map['fat_g'] as num).toDouble(),
      fiberG: (map['fiber_g'] as num?)?.toDouble() ?? 0,
      source: (map['source'] as String?) ?? 'manual',
      imagePath: map['image_path'] as String?,
      items: parsedItems,
      confidence: (map['confidence'] as num?)?.toDouble() ?? 1.0,
      notes: (map['notes'] as String?) ?? '',
      isFavorite: ((map['is_favorite'] as int?) ?? 0) == 1,
    );
  }
}

class WaterLog {
  const WaterLog({
    this.id,
    required this.loggedAt,
    required this.drinkType,
    required this.volumeMl,
    this.caffeineMg = 0,
  });

  final int? id;
  final DateTime loggedAt;
  final String drinkType;
  final int volumeMl;
  final int caffeineMg;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'logged_at': loggedAt.toIso8601String(),
        'drink_type': drinkType,
        'volume_ml': volumeMl,
        'caffeine_mg': caffeineMg,
      };

  factory WaterLog.fromMap(Map<String, dynamic> map) => WaterLog(
        id: map['id'] as int?,
        loggedAt: DateTime.parse(map['logged_at'] as String),
        drinkType: (map['drink_type'] as String?) ?? 'Nước lọc',
        volumeMl: (map['volume_ml'] as int?) ?? 250,
        caffeineMg: (map['caffeine_mg'] as int?) ?? 0,
      );
}

class WeightLog {
  const WeightLog({
    this.id,
    required this.loggedAt,
    required this.weightKg,
    this.bodyFatPct,
    this.note = '',
  });

  final int? id;
  final DateTime loggedAt;
  final double weightKg;
  final double? bodyFatPct;
  final String note;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'logged_at': loggedAt.toIso8601String(),
        'weight_kg': weightKg,
        'body_fat_pct': bodyFatPct,
        'note': note,
      };

  factory WeightLog.fromMap(Map<String, dynamic> map) => WeightLog(
        id: map['id'] as int?,
        loggedAt: DateTime.parse(map['logged_at'] as String),
        weightKg: (map['weight_kg'] as num).toDouble(),
        bodyFatPct: (map['body_fat_pct'] as num?)?.toDouble(),
        note: (map['note'] as String?) ?? '',
      );
}

class FoodItem {
  const FoodItem({
    this.id,
    required this.name,
    required this.category,
    required this.servingDesc,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.fiberG = 0,
    this.barcode,
    this.source = 'local_seed',
  });

  final int? id;
  final String name;
  final String category;
  final String servingDesc;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final String? barcode;
  final String source;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'category': category,
        'serving_desc': servingDesc,
        'calories': calories,
        'protein_g': proteinG,
        'carbs_g': carbsG,
        'fat_g': fatG,
        'fiber_g': fiberG,
        'barcode': barcode,
        'source': source,
      };

  factory FoodItem.fromMap(Map<String, dynamic> map) => FoodItem(
        id: map['id'] as int?,
        name: map['name'] as String,
        category: (map['category'] as String?) ?? 'Khác',
        servingDesc: (map['serving_desc'] as String?) ?? '1 phần',
        calories: (map['calories'] as num).toDouble(),
        proteinG: (map['protein_g'] as num).toDouble(),
        carbsG: (map['carbs_g'] as num).toDouble(),
        fatG: (map['fat_g'] as num).toDouble(),
        fiberG: (map['fiber_g'] as num?)?.toDouble() ?? 0,
        barcode: map['barcode'] as String?,
        source: (map['source'] as String?) ?? 'local_seed',
      );
}

class CoachAction {
  const CoachAction({
    required this.type,
    required this.title,
    required this.payload,
  });

  /// 'log_meal', 'log_water', 'log_weight', 'log_workout'
  final String type;
  final String title;
  final Map<String, dynamic> payload;

  Map<String, dynamic> toJson() => {
        'type': type,
        'title': title,
        'payload': payload,
      };

  factory CoachAction.fromJson(Map<String, dynamic> json) => CoachAction(
        type: (json['type'] ?? '').toString(),
        title: (json['title'] ?? 'Áp dụng').toString(),
        payload: Map<String, dynamic>.from((json['payload'] as Map?) ?? {}),
      );
}

class CoachMessage {
  const CoachMessage({
    this.id,
    required this.createdAt,
    required this.role,
    required this.content,
    this.action,
    this.actionApplied = false,
  });

  final int? id;
  final DateTime createdAt;
  final String role;
  final String content;
  final CoachAction? action;
  final bool actionApplied;

  CoachMessage copyWith({bool? actionApplied}) => CoachMessage(
        id: id,
        createdAt: createdAt,
        role: role,
        content: content,
        action: action,
        actionApplied: actionApplied ?? this.actionApplied,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'created_at': createdAt.toIso8601String(),
        'role': role,
        'content': content,
        'action_json': action == null ? null : jsonEncode(action!.toJson()),
        'action_applied': actionApplied ? 1 : 0,
      };

  factory CoachMessage.fromMap(Map<String, dynamic> map) {
    CoachAction? parsedAction;
    final rawAction = map['action_json'] as String?;
    if (rawAction != null && rawAction.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawAction);
        if (decoded is Map<String, dynamic>) {
          parsedAction = CoachAction.fromJson(decoded);
        }
      } catch (_) {}
    }
    return CoachMessage(
      id: map['id'] as int?,
      createdAt: DateTime.parse(map['created_at'] as String),
      role: map['role'] as String,
      content: map['content'] as String,
      action: parsedAction,
      actionApplied: ((map['action_applied'] as int?) ?? 0) == 1,
    );
  }
}

class WorkoutLog {
  const WorkoutLog({
    this.id,
    required this.loggedAt,
    required this.type,
    required this.title,
    required this.durationMin,
    this.intensity = 2, // 1=Nhẹ, 2=Vừa, 3=Cao
    required this.caloriesBurned,
    this.steps = 0,
    this.hrvMs,
    this.restingHr,
    this.note = '',
  });

  final int? id;
  final DateTime loggedAt;
  final WorkoutType type;
  final String title;
  final int durationMin;
  final int intensity;
  final double caloriesBurned;
  final int steps;
  final int? hrvMs;
  final int? restingHr;
  final String note;

  int get trainingLoad => durationMin * intensity;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'logged_at': loggedAt.toIso8601String(),
        'type': type.name,
        'title': title,
        'duration_min': durationMin,
        'intensity': intensity,
        'calories_burned': caloriesBurned,
        'steps': steps,
        'hrv_ms': hrvMs,
        'resting_hr': restingHr,
        'note': note,
      };

  factory WorkoutLog.fromMap(Map<String, dynamic> map) => WorkoutLog(
        id: map['id'] as int?,
        loggedAt: DateTime.parse(map['logged_at'] as String),
        type: WorkoutType.fromString((map['type'] as String?) ?? 'other'),
        title: (map['title'] as String?) ?? 'Tập luyện',
        durationMin: (map['duration_min'] as int?) ?? 30,
        intensity: (map['intensity'] as int?) ?? 2,
        caloriesBurned: (map['calories_burned'] as num?)?.toDouble() ?? 150,
        steps: (map['steps'] as int?) ?? 0,
        hrvMs: map['hrv_ms'] as int?,
        restingHr: map['resting_hr'] as int?,
        note: (map['note'] as String?) ?? '',
      );
}

class SleepLog {
  const SleepLog({
    this.id,
    required this.loggedAt,
    required this.bedtime,
    required this.wakeTime,
    required this.durationMinutes,
    this.quality = 4,
    this.note = '',
  });

  final int? id;
  final DateTime loggedAt;
  final DateTime bedtime;
  final DateTime wakeTime;
  final int durationMinutes;
  final int quality;
  final String note;

  double get hours => durationMinutes / 60.0;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'logged_at': loggedAt.toIso8601String(),
        'bedtime': bedtime.toIso8601String(),
        'wake_time': wakeTime.toIso8601String(),
        'duration_minutes': durationMinutes,
        'quality': quality,
        'note': note,
      };

  factory SleepLog.fromMap(Map<String, dynamic> map) => SleepLog(
        id: map['id'] as int?,
        loggedAt: DateTime.parse(map['logged_at'] as String),
        bedtime: DateTime.parse(map['bedtime'] as String),
        wakeTime: DateTime.parse(map['wake_time'] as String),
        durationMinutes: (map['duration_minutes'] as int?) ?? 420,
        quality: (map['quality'] as int?) ?? 4,
        note: (map['note'] as String?) ?? '',
      );
}

class SupplementItem {
  const SupplementItem({
    this.id,
    required this.name,
    required this.dosage,
    required this.timingLabel,
    this.reminderTime = '08:00',
    this.isActive = true,
  });

  final int? id;
  final String name;
  final String dosage;
  final String timingLabel;
  final String reminderTime;
  final bool isActive;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'dosage': dosage,
        'timing_label': timingLabel,
        'reminder_time': reminderTime,
        'is_active': isActive ? 1 : 0,
      };

  factory SupplementItem.fromMap(Map<String, dynamic> map) => SupplementItem(
        id: map['id'] as int?,
        name: (map['name'] as String?) ?? 'Supplement',
        dosage: (map['dosage'] as String?) ?? '1 viên',
        timingLabel: (map['timing_label'] as String?) ?? 'Sau bữa sáng',
        reminderTime: (map['reminder_time'] as String?) ?? '08:00',
        isActive: ((map['is_active'] as int?) ?? 1) == 1,
      );
}

class BodyProgressPhoto {
  const BodyProgressPhoto({
    this.id,
    required this.takenAt,
    required this.angle, // 'front' | 'side' | 'back'
    required this.imagePath,
    this.weightKg,
    this.note = '',
  });

  final int? id;
  final DateTime takenAt;
  final String angle;
  final String imagePath;
  final double? weightKg;
  final String note;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'taken_at': takenAt.toIso8601String(),
        'angle': angle,
        'image_path': imagePath,
        'weight_kg': weightKg,
        'note': note,
      };

  factory BodyProgressPhoto.fromMap(Map<String, dynamic> map) =>
      BodyProgressPhoto(
        id: map['id'] as int?,
        takenAt: DateTime.parse(map['taken_at'] as String),
        angle: (map['angle'] as String?) ?? 'front',
        imagePath: map['image_path'] as String,
        weightKg: (map['weight_kg'] as num?)?.toDouble(),
        note: (map['note'] as String?) ?? '',
      );
}

class BodyMeasurement {
  const BodyMeasurement({
    this.id,
    required this.measuredAt,
    required this.heightCm,
    required this.weightKg,
    required this.neckCm,
    required this.waistCm,
    this.hipCm,
    this.chestCm,
    required this.estimatedBodyFatPct,
    this.frontImagePath,
    this.sideImagePath,
  });

  final int? id;
  final DateTime measuredAt;
  final double heightCm;
  final double weightKg;
  final double neckCm;
  final double waistCm;
  final double? hipCm;
  final double? chestCm;
  final double estimatedBodyFatPct;
  final String? frontImagePath;
  final String? sideImagePath;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'measured_at': measuredAt.toIso8601String(),
        'height_cm': heightCm,
        'weight_kg': weightKg,
        'neck_cm': neckCm,
        'waist_cm': waistCm,
        'hip_cm': hipCm,
        'chest_cm': chestCm,
        'estimated_body_fat_pct': estimatedBodyFatPct,
        'front_image_path': frontImagePath,
        'side_image_path': sideImagePath,
      };

  factory BodyMeasurement.fromMap(Map<String, dynamic> map) => BodyMeasurement(
        id: map['id'] as int?,
        measuredAt: DateTime.parse(map['measured_at'] as String),
        heightCm: (map['height_cm'] as num).toDouble(),
        weightKg: (map['weight_kg'] as num).toDouble(),
        neckCm: (map['neck_cm'] as num).toDouble(),
        waistCm: (map['waist_cm'] as num).toDouble(),
        hipCm: (map['hip_cm'] as num?)?.toDouble(),
        chestCm: (map['chest_cm'] as num?)?.toDouble(),
        estimatedBodyFatPct:
            (map['estimated_body_fat_pct'] as num).toDouble(),
        frontImagePath: map['front_image_path'] as String?,
        sideImagePath: map['side_image_path'] as String?,
      );
}

class RecipeItem {
  const RecipeItem({
    this.id,
    required this.title,
    required this.category,
    required this.prepMinutes,
    this.servings = 1,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.fiberG = 0,
    required this.ingredients,
    required this.steps,
    this.sourceUrl = '',
    this.isFavorite = false,
  });

  final int? id;
  final String title;
  final String category;
  final int prepMinutes;
  final int servings;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final List<String> ingredients;
  final List<String> steps;
  final String sourceUrl;
  final bool isFavorite;

  RecipeItem copyWith({bool? isFavorite}) => RecipeItem(
        id: id,
        title: title,
        category: category,
        prepMinutes: prepMinutes,
        servings: servings,
        calories: calories,
        proteinG: proteinG,
        carbsG: carbsG,
        fatG: fatG,
        fiberG: fiberG,
        ingredients: ingredients,
        steps: steps,
        sourceUrl: sourceUrl,
        isFavorite: isFavorite ?? this.isFavorite,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'category': category,
        'prep_minutes': prepMinutes,
        'servings': servings,
        'calories': calories,
        'protein_g': proteinG,
        'carbs_g': carbsG,
        'fat_g': fatG,
        'fiber_g': fiberG,
        'ingredients_json': jsonEncode(ingredients),
        'steps_json': jsonEncode(steps),
        'source_url': sourceUrl,
        'is_favorite': isFavorite ? 1 : 0,
      };

  factory RecipeItem.fromMap(Map<String, dynamic> map) {
    List<String> decodeStrList(String? raw) {
      if (raw == null || raw.isEmpty) return const [];
      try {
        final d = jsonDecode(raw);
        if (d is List) return d.map((e) => e.toString()).toList();
      } catch (_) {}
      return const [];
    }

    return RecipeItem(
      id: map['id'] as int?,
      title: (map['title'] as String?) ?? 'Công thức',
      category: (map['category'] as String?) ?? 'Món chính',
      prepMinutes: (map['prep_minutes'] as int?) ?? 20,
      servings: (map['servings'] as int?) ?? 1,
      calories: (map['calories'] as num?)?.toDouble() ?? 400,
      proteinG: (map['protein_g'] as num?)?.toDouble() ?? 25,
      carbsG: (map['carbs_g'] as num?)?.toDouble() ?? 45,
      fatG: (map['fat_g'] as num?)?.toDouble() ?? 12,
      fiberG: (map['fiber_g'] as num?)?.toDouble() ?? 3,
      ingredients: decodeStrList(map['ingredients_json'] as String?),
      steps: decodeStrList(map['steps_json'] as String?),
      sourceUrl: (map['source_url'] as String?) ?? '',
      isFavorite: ((map['is_favorite'] as int?) ?? 0) == 1,
    );
  }

  factory RecipeItem.fromAiJson(Map<String, dynamic> json,
      {String sourceUrl = ''}) {
    final ing = ((json['ingredients'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList();
    final stp = ((json['steps'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList();
    return RecipeItem(
      title: (json['title'] ?? json['dish_name'] ?? 'Công thức AI').toString(),
      category: (json['category'] ?? 'AI Import').toString(),
      prepMinutes: (json['prep_minutes'] as num?)?.toInt() ?? 20,
      servings: (json['servings'] as num?)?.toInt() ?? 1,
      calories: (json['calories'] as num?)?.toDouble() ?? 420,
      proteinG: (json['protein_g'] as num?)?.toDouble() ?? 25,
      carbsG: (json['carbs_g'] as num?)?.toDouble() ?? 45,
      fatG: (json['fat_g'] as num?)?.toDouble() ?? 12,
      fiberG: (json['fiber_g'] as num?)?.toDouble() ?? 4,
      ingredients: ing,
      steps: stp,
      sourceUrl: sourceUrl,
    );
  }
}

class MealPlanEntry {
  const MealPlanEntry({
    this.id,
    required this.dayOfWeek, // 1=Mon .. 7=Sun
    required this.mealType,
    this.recipeId,
    required this.title,
    this.prepMinutes = 20,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.fiberG = 0,
  });

  final int? id;
  final int dayOfWeek;
  final MealType mealType;
  final int? recipeId;
  final String title;
  final int prepMinutes;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'day_of_week': dayOfWeek,
        'meal_type': mealType.name,
        'recipe_id': recipeId,
        'title': title,
        'prep_minutes': prepMinutes,
        'calories': calories,
        'protein_g': proteinG,
        'carbs_g': carbsG,
        'fat_g': fatG,
        'fiber_g': fiberG,
      };

  factory MealPlanEntry.fromMap(Map<String, dynamic> map) => MealPlanEntry(
        id: map['id'] as int?,
        dayOfWeek: (map['day_of_week'] as int?) ?? 1,
        mealType: MealType.fromString((map['meal_type'] as String?) ?? 'lunch'),
        recipeId: map['recipe_id'] as int?,
        title: (map['title'] as String?) ?? 'Món ăn',
        prepMinutes: (map['prep_minutes'] as int?) ?? 20,
        calories: (map['calories'] as num?)?.toDouble() ?? 450,
        proteinG: (map['protein_g'] as num?)?.toDouble() ?? 25,
        carbsG: (map['carbs_g'] as num?)?.toDouble() ?? 45,
        fatG: (map['fat_g'] as num?)?.toDouble() ?? 12,
        fiberG: (map['fiber_g'] as num?)?.toDouble() ?? 3,
      );
}

class ShoppingItem {
  const ShoppingItem({
    this.id,
    required this.name,
    this.quantity = '',
    this.category = 'Thực phẩm',
    this.isChecked = false,
  });

  final int? id;
  final String name;
  final String quantity;
  final String category;
  final bool isChecked;

  ShoppingItem copyWith({bool? isChecked}) => ShoppingItem(
        id: id,
        name: name,
        quantity: quantity,
        category: category,
        isChecked: isChecked ?? this.isChecked,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'quantity': quantity,
        'category': category,
        'is_checked': isChecked ? 1 : 0,
      };

  factory ShoppingItem.fromMap(Map<String, dynamic> map) => ShoppingItem(
        id: map['id'] as int?,
        name: (map['name'] as String?) ?? '',
        quantity: (map['quantity'] as String?) ?? '',
        category: (map['category'] as String?) ?? 'Thực phẩm',
        isChecked: ((map['is_checked'] as int?) ?? 0) == 1,
      );
}

class MenuScanDish {
  const MenuScanDish({
    required this.name,
    required this.description,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.fiberG = 2,
  });

  final String name;
  final String description;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;

  factory MenuScanDish.fromJson(Map<String, dynamic> json) => MenuScanDish(
        name: (json['name'] ?? 'Món ăn').toString(),
        description: (json['description'] ?? json['notes'] ?? '').toString(),
        calories: (json['calories'] as num?)?.toDouble() ?? 350,
        proteinG: (json['protein_g'] as num?)?.toDouble() ?? 20,
        carbsG: (json['carbs_g'] as num?)?.toDouble() ?? 35,
        fatG: (json['fat_g'] as num?)?.toDouble() ?? 12,
        fiberG: (json['fiber_g'] as num?)?.toDouble() ?? 2,
      );
}

class BadgeStatus {
  const BadgeStatus({
    required this.id,
    required this.title,
    required this.description,
    required this.assetPath,
    required this.unlocked,
    required this.progressText,
  });

  final String id;
  final String title;
  final String description;
  final String assetPath;
  final bool unlocked;
  final String progressText;
}

class DailySummary {
  const DailySummary({
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.fiberG,
    required this.waterMl,
    required this.caffeineMg,
    required this.mealCount,
    this.caloriesBurned = 0,
    this.workoutMinutes = 0,
    this.sleepMinutes = 0,
  });

  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final int waterMl;
  final int caffeineMg;
  final int mealCount;
  final double caloriesBurned;
  final int workoutMinutes;
  final int sleepMinutes;

  static const empty = DailySummary(
    calories: 0,
    proteinG: 0,
    carbsG: 0,
    fatG: 0,
    fiberG: 0,
    waterMl: 0,
    caffeineMg: 0,
    mealCount: 0,
  );
}
