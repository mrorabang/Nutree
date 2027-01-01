import 'package:flutter/foundation.dart';

import '../core/tdee_calculator.dart';
import '../data/local_db.dart';
import '../models/nutrition_models.dart';
import '../services/ai_nutrition_service.dart';

class AppController extends ChangeNotifier {
  AppController({LocalDb? db, AiNutritionService? ai})
      : _db = db ?? LocalDb.instance,
        _ai = ai ?? AiNutritionService();

  final LocalDb _db;
  final AiNutritionService _ai;

  DateTime selectedDate = DateTime.now();
  bool isLoading = true;
  bool isCoachTyping = false;

  late UserProfile profile;
  DailySummary summary = DailySummary.empty;
  List<MealLog> meals = const [];
  List<MealLog> favoriteMeals = const [];
  List<WaterLog> waters = const [];
  List<WeightLog> weights = const [];
  List<FoodItem> foods = const [];
  List<CoachMessage> coachMessages = const [];
  Map<DateTime, double> weeklyCalories = const {};

  // v2 state
  List<WorkoutLog> workouts = const [];
  List<WorkoutLog> recentWorkouts = const [];
  List<SleepLog> sleeps = const [];
  List<SleepLog> recentSleeps = const [];
  List<SupplementItem> supplements = const [];
  Set<int> takenSupplementIds = const {};
  List<BodyProgressPhoto> bodyPhotos = const [];
  List<BodyMeasurement> bodyMeasurements = const [];
  List<RecipeItem> recipes = const [];
  List<MealPlanEntry> mealPlans = const [];
  List<ShoppingItem> shoppingItems = const [];
  int streak = 0;

  AiNutritionService get ai => _ai;

  int get effectiveCalorieBudget =>
      profile.targetCalories +
      (profile.addBurnedCaloriesToBudget
          ? summary.caloriesBurned.round()
          : 0);

  DayScoreResult get dayScore =>
      TdeeCalculator.calculateDayScore(profile: profile, summary: summary);

  List<MealPlanEntry> mealPlansForSelectedDay() {
    final dow = selectedDate.weekday; // 1=Mon .. 7=Sun
    return mealPlans.where((e) => e.dayOfWeek == dow).toList();
  }

  MealPlanEntry? nextSuggestedPlanEntry() {
    final dayPlans = mealPlansForSelectedDay();
    if (dayPlans.isEmpty) return null;
    final slot = MealType.inferFromTime(DateTime.now());
    for (final p in dayPlans) {
      if (p.mealType == slot) return p;
    }
    return dayPlans.first;
  }

  List<BadgeStatus> computeBadges() {
    final hasAnyMeal =
        weeklyCalories.values.any((c) => c > 0) || meals.isNotEmpty;
    final hasProteinDay = summary.proteinG >= profile.targetProteinG * 0.9;
    final hasWaterStreak =
        summary.waterMl >= (profile.targetWaterMl * 0.9).round();
    final hasWorkout = recentWorkouts.isNotEmpty;
    final onBudgetDays = weeklyCalories.values
        .where((c) =>
            c > 0 && (c - profile.targetCalories).abs() <= profile.targetCalories * 0.15)
        .length;
    final weightLost = weights.length >= 2
        ? (weights.last.weightKg - weights.first.weightKg)
        : 0.0;

    return [
      BadgeStatus(
        id: 'first_day',
        title: 'Khởi đầu chuẩn',
        description: 'Ghi bữa ăn đầu tiên trên Nutries',
        assetPath: 'assets/images/badges/nutree-badge-first-logged-day.webp',
        unlocked: hasAnyMeal,
        progressText: hasAnyMeal ? 'Đã mở khóa' : '0/1 bữa',
      ),
      BadgeStatus(
        id: 'streak_3',
        title: 'Chuỗi 3 ngày',
        description: 'Duy trì ghi chép 3 ngày liên tiếp',
        assetPath: 'assets/images/badges/nutree-badge-streak-3.webp',
        unlocked: streak >= 3,
        progressText: '$streak/3 ngày',
      ),
      BadgeStatus(
        id: 'streak_10',
        title: 'Chuỗi 10 ngày',
        description: 'Kỷ luật ghi chép 10 ngày liên tiếp',
        assetPath: 'assets/images/badges/nutree-badge-streak-10.webp',
        unlocked: streak >= 10,
        progressText: '$streak/10 ngày',
      ),
      BadgeStatus(
        id: 'protein_day',
        title: 'Đủ đạm trong ngày',
        description: 'Đạt từ 90% mục tiêu Protein trở lên',
        assetPath: 'assets/images/badges/nutree-badge-protein-day.webp',
        unlocked: hasProteinDay,
        progressText:
            '${summary.proteinG.round()}/${profile.targetProteinG}g',
      ),
      BadgeStatus(
        id: 'water_3',
        title: 'Uống đủ nước',
        description: 'Đạt ít nhất 90% mục tiêu nước ngày',
        assetPath: 'assets/images/badges/nutree-badge-water-3.webp',
        unlocked: hasWaterStreak,
        progressText: '${summary.waterMl}/${profile.targetWaterMl}ml',
      ),
      BadgeStatus(
        id: 'workout_first',
        title: 'Buổi tập đầu tiên',
        description: 'Ghi nhận ít nhất 1 buổi vận động',
        assetPath: 'assets/images/badges/nutree-badge-workout-first.webp',
        unlocked: hasWorkout,
        progressText: '${recentWorkouts.length} buổi',
      ),
      BadgeStatus(
        id: 'week_budget',
        title: 'Tuần đúng mục tiêu',
        description: '5 ngày trong tuần giữ calo sát mục tiêu',
        assetPath: 'assets/images/badges/nutree-badge-week-on-budget.webp',
        unlocked: onBudgetDays >= 5,
        progressText: '$onBudgetDays/5 ngày',
      ),
      BadgeStatus(
        id: 'lost_1kg',
        title: 'Giảm 1 kg đầu tiên',
        description: 'Tiến gần hơn tới cân nặng mục tiêu',
        assetPath: 'assets/images/badges/nutree-badge-lost-1kg.webp',
        unlocked: weightLost >= 1.0,
        progressText:
            weightLost > 0 ? '-${weightLost.toStringAsFixed(1)} kg' : '0/1 kg',
      ),
    ];
  }

  Future<void> init() async {
    isLoading = true;
    notifyListeners();
    await reloadAll();
    isLoading = false;
    notifyListeners();
  }

  Future<void> reloadAll() async {
    profile = await _db.getProfile();
    summary = await _db.getDailySummary(selectedDate);
    meals = await _db.getMealsForDate(selectedDate);
    favoriteMeals = await _db.getFavoriteMeals();
    waters = await _db.getWaterForDate(selectedDate);
    weights = await _db.getWeightLogs();
    foods = await _db.searchFoods('');
    coachMessages = await _db.getCoachMessages();
    weeklyCalories = await _db.getWeeklyCalories(selectedDate);

    workouts = await _db.getWorkoutsForDate(selectedDate);
    recentWorkouts = await _db.getRecentWorkouts();
    sleeps = await _db.getSleepForDate(selectedDate);
    recentSleeps = await _db.getRecentSleep();
    supplements = await _db.getSupplements();
    takenSupplementIds = await _db.getTakenSupplementIdsForDate(selectedDate);
    bodyPhotos = await _db.getBodyPhotos();
    bodyMeasurements = await _db.getBodyMeasurements();
    recipes = await _db.getRecipes();
    mealPlans = await _db.getMealPlanEntries();
    shoppingItems = await _db.getShoppingItems();
    streak = await _db.computeStreak(profile);
    notifyListeners();
  }

  Future<void> selectDate(DateTime date) async {
    selectedDate = DateTime(date.year, date.month, date.day);
    summary = await _db.getDailySummary(selectedDate);
    meals = await _db.getMealsForDate(selectedDate);
    waters = await _db.getWaterForDate(selectedDate);
    workouts = await _db.getWorkoutsForDate(selectedDate);
    sleeps = await _db.getSleepForDate(selectedDate);
    takenSupplementIds = await _db.getTakenSupplementIdsForDate(selectedDate);
    weeklyCalories = await _db.getWeeklyCalories(selectedDate);
    notifyListeners();
  }

  Future<void> addMeal(MealLog meal) async {
    await _db.insertMeal(meal);
    await _refreshDayAndWeekly();
  }

  Future<void> toggleMealFavorite(MealLog meal) async {
    await _db.updateMeal(meal.copyWith(isFavorite: !meal.isFavorite));
    meals = await _db.getMealsForDate(selectedDate);
    favoriteMeals = await _db.getFavoriteMeals();
    notifyListeners();
  }

  Future<void> deleteMeal(int id) async {
    await _db.deleteMeal(id);
    await _refreshDayAndWeekly();
  }

  Future<void> addWater({
    required String drinkType,
    required int volumeMl,
    int caffeineMg = 0,
  }) async {
    final now = DateTime.now();
    final loggedAt = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      now.hour,
      now.minute,
    );
    await _db.insertWater(
      WaterLog(
        loggedAt: loggedAt,
        drinkType: drinkType,
        volumeMl: volumeMl,
        caffeineMg: caffeineMg,
      ),
    );
    summary = await _db.getDailySummary(selectedDate);
    waters = await _db.getWaterForDate(selectedDate);
    notifyListeners();
  }

  Future<void> deleteWater(int id) async {
    await _db.deleteWater(id);
    summary = await _db.getDailySummary(selectedDate);
    waters = await _db.getWaterForDate(selectedDate);
    notifyListeners();
  }

  Future<void> addWeight(double weightKg,
      {double? bodyFatPct, String note = ''}) async {
    await _db.insertWeight(
      WeightLog(
        loggedAt: DateTime.now(),
        weightKg: weightKg,
        bodyFatPct: bodyFatPct,
        note: note,
      ),
    );
    profile = await _db.getProfile();
    weights = await _db.getWeightLogs();
    notifyListeners();
  }

  // ---- Workouts ----
  Future<void> addWorkout(WorkoutLog workout) async {
    await _db.insertWorkout(workout);
    workouts = await _db.getWorkoutsForDate(selectedDate);
    recentWorkouts = await _db.getRecentWorkouts();
    summary = await _db.getDailySummary(selectedDate);
    notifyListeners();
  }

  Future<void> deleteWorkout(int id) async {
    await _db.deleteWorkout(id);
    workouts = await _db.getWorkoutsForDate(selectedDate);
    recentWorkouts = await _db.getRecentWorkouts();
    summary = await _db.getDailySummary(selectedDate);
    notifyListeners();
  }

  // ---- Sleep ----
  Future<void> addSleep(SleepLog sleep) async {
    await _db.insertSleep(sleep);
    sleeps = await _db.getSleepForDate(selectedDate);
    recentSleeps = await _db.getRecentSleep();
    summary = await _db.getDailySummary(selectedDate);
    notifyListeners();
  }

  Future<void> deleteSleep(int id) async {
    await _db.deleteSleep(id);
    sleeps = await _db.getSleepForDate(selectedDate);
    recentSleeps = await _db.getRecentSleep();
    summary = await _db.getDailySummary(selectedDate);
    notifyListeners();
  }

  // ---- Supplements ----
  Future<void> toggleSupplementToday(int supplementId) async {
    await _db.toggleSupplementForDate(supplementId, selectedDate);
    takenSupplementIds = await _db.getTakenSupplementIdsForDate(selectedDate);
    notifyListeners();
  }

  Future<void> addSupplement(SupplementItem item) async {
    await _db.insertSupplement(item);
    supplements = await _db.getSupplements();
    notifyListeners();
  }

  Future<void> deleteSupplement(int id) async {
    await _db.deleteSupplement(id);
    supplements = await _db.getSupplements();
    takenSupplementIds = await _db.getTakenSupplementIdsForDate(selectedDate);
    notifyListeners();
  }

  // ---- Body Progress & Scan ----
  Future<void> addBodyPhoto(BodyProgressPhoto photo) async {
    await _db.insertBodyPhoto(photo);
    bodyPhotos = await _db.getBodyPhotos();
    notifyListeners();
  }

  Future<void> deleteBodyPhoto(int id) async {
    await _db.deleteBodyPhoto(id);
    bodyPhotos = await _db.getBodyPhotos();
    notifyListeners();
  }

  Future<void> addBodyMeasurement(BodyMeasurement m) async {
    await _db.insertBodyMeasurement(m);
    bodyMeasurements = await _db.getBodyMeasurements();
    await addWeight(
      m.weightKg,
      bodyFatPct: m.estimatedBodyFatPct,
      note: 'Body Scan (Eo ${m.waistCm.toStringAsFixed(0)}cm)',
    );
  }

  // ---- Recipes, Meal Planner, Shopping ----
  Future<void> addRecipe(RecipeItem recipe) async {
    await _db.insertRecipe(recipe);
    recipes = await _db.getRecipes();
    notifyListeners();
  }

  Future<void> toggleRecipeFavorite(RecipeItem recipe) async {
    await _db.updateRecipe(recipe.copyWith(isFavorite: !recipe.isFavorite));
    recipes = await _db.getRecipes();
    notifyListeners();
  }

  Future<void> deleteRecipe(int id) async {
    await _db.deleteRecipe(id);
    recipes = await _db.getRecipes();
    notifyListeners();
  }

  Future<void> swapMealPlanSlot(MealPlanEntry current) async {
    if (recipes.isEmpty) return;
    final currentIdx =
        recipes.indexWhere((r) => r.title == current.title || r.id == current.recipeId);
    final nextRecipe = recipes[(currentIdx + 1) % recipes.length];
    await _db.upsertMealPlanSlot(
      MealPlanEntry(
        dayOfWeek: current.dayOfWeek,
        mealType: current.mealType,
        recipeId: nextRecipe.id,
        title: nextRecipe.title,
        prepMinutes: nextRecipe.prepMinutes,
        calories: nextRecipe.calories,
        proteinG: nextRecipe.proteinG,
        carbsG: nextRecipe.carbsG,
        fatG: nextRecipe.fatG,
        fiberG: nextRecipe.fiberG,
      ),
    );
    mealPlans = await _db.getMealPlanEntries();
    notifyListeners();
  }

  Future<void> setMealPlanSlot(
      int dayOfWeek, MealType slot, RecipeItem recipe) async {
    await _db.upsertMealPlanSlot(
      MealPlanEntry(
        dayOfWeek: dayOfWeek,
        mealType: slot,
        recipeId: recipe.id,
        title: recipe.title,
        prepMinutes: recipe.prepMinutes,
        calories: recipe.calories,
        proteinG: recipe.proteinG,
        carbsG: recipe.carbsG,
        fatG: recipe.fatG,
        fiberG: recipe.fiberG,
      ),
    );
    mealPlans = await _db.getMealPlanEntries();
    notifyListeners();
  }

  Future<void> regenerateWeeklyPlanFromRecipes() async {
    if (recipes.isEmpty) return;
    final entries = <MealPlanEntry>[];
    for (var day = 1; day <= 7; day++) {
      final b = recipes[(day * 2) % recipes.length];
      final l = recipes[(day * 2 + 1) % recipes.length];
      final d = recipes[(day * 2 + 2) % recipes.length];
      for (final pair in [
        (MealType.breakfast, b),
        (MealType.lunch, l),
        (MealType.dinner, d),
      ]) {
        final r = pair.$2;
        entries.add(
          MealPlanEntry(
            dayOfWeek: day,
            mealType: pair.$1,
            recipeId: r.id,
            title: r.title,
            prepMinutes: r.prepMinutes,
            calories: r.calories,
            proteinG: r.proteinG,
            carbsG: r.carbsG,
            fatG: r.fatG,
            fiberG: r.fiberG,
          ),
        );
      }
    }
    await _db.replaceMealPlanEntries(entries);
    mealPlans = await _db.getMealPlanEntries();
    notifyListeners();
  }

  Future<void> generateShoppingFromMealPlan() async {
    final recipeById = {for (final r in recipes) if (r.id != null) r.id!: r};
    final recipeByTitle = {for (final r in recipes) r.title: r};
    final seen = <String>{
      for (final s in shoppingItems) s.name.toLowerCase().trim(),
    };
    for (final entry in mealPlans) {
      final recipe = (entry.recipeId != null ? recipeById[entry.recipeId!] : null) ??
          recipeByTitle[entry.title];
      if (recipe == null) continue;
      for (final ing in recipe.ingredients) {
        final key = ing.toLowerCase().trim();
        if (key.isEmpty || seen.contains(key)) continue;
        seen.add(key);
        await _db.insertShoppingItem(
          ShoppingItem(name: ing, category: recipe.category),
        );
      }
    }
    shoppingItems = await _db.getShoppingItems();
    notifyListeners();
  }

  Future<void> addShoppingItem(String name, {String quantity = ''}) async {
    if (name.trim().isEmpty) return;
    await _db.insertShoppingItem(
      ShoppingItem(name: name.trim(), quantity: quantity.trim()),
    );
    shoppingItems = await _db.getShoppingItems();
    notifyListeners();
  }

  Future<void> toggleShoppingItem(ShoppingItem item) async {
    await _db.toggleShoppingItem(item);
    shoppingItems = await _db.getShoppingItems();
    notifyListeners();
  }

  Future<void> deleteShoppingItem(int id) async {
    await _db.deleteShoppingItem(id);
    shoppingItems = await _db.getShoppingItems();
    notifyListeners();
  }

  Future<void> clearCheckedShopping() async {
    await _db.clearCheckedShoppingItems();
    shoppingItems = await _db.getShoppingItems();
    notifyListeners();
  }

  Future<void> searchFoods(String query) async {
    foods = await _db.searchFoods(query);
    notifyListeners();
  }

  Future<void> addCustomFood(FoodItem item) async {
    await _db.insertFoodItem(item);
    foods = await _db.searchFoods('');
    notifyListeners();
  }

  Future<void> saveProfile(UserProfile updated,
      {bool recalculateTargets = true}) async {
    var next = updated;
    if (recalculateTargets) {
      final t = TdeeCalculator.calculateTargets(
        sex: updated.sex,
        age: updated.age,
        heightCm: updated.heightCm,
        weightKg: updated.weightKg,
        activityLevel: updated.activityLevel,
        goalMode: updated.goalMode,
        customDeltaKcal: updated.goalDeltaKcal,
      );
      next = updated.copyWith(
        bmr: t.bmr,
        tdee: t.tdee,
        targetCalories: t.targetCalories,
        targetProteinG: t.proteinG,
        targetCarbsG: t.carbsG,
        targetFatG: t.fatG,
        targetFiberG: t.fiberG,
        targetWaterMl: t.waterMl,
      );
    }
    await _db.saveProfile(next);
    profile = await _db.getProfile();
    streak = await _db.computeStreak(profile);
    notifyListeners();
  }

  Future<void> sendCoachMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || isCoachTyping) return;

    await _db.insertCoachMessage(
      CoachMessage(createdAt: DateTime.now(), role: 'user', content: trimmed),
    );
    coachMessages = await _db.getCoachMessages();
    isCoachTyping = true;
    notifyListeners();

    try {
      final reply = await _ai.chatWithCoach(
        profile: profile,
        summary: summary,
        todayMeals: meals,
        recentWeights: weights,
        history: coachMessages,
        userMessage: trimmed,
      );
      await _db.insertCoachMessage(
        CoachMessage(
          createdAt: DateTime.now(),
          role: 'assistant',
          content: reply.reply,
          action: reply.action,
        ),
      );
    } catch (e) {
      await _db.insertCoachMessage(
        CoachMessage(
          createdAt: DateTime.now(),
          role: 'assistant',
          content: 'Lỗi gọi AI Coach: $e',
        ),
      );
    } finally {
      coachMessages = await _db.getCoachMessages();
      isCoachTyping = false;
      notifyListeners();
    }
  }

  Future<void> applyCoachAction(CoachMessage msg) async {
    final action = msg.action;
    if (action == null || msg.actionApplied) return;

    final p = action.payload;
    if (action.type == 'log_meal') {
      await addMeal(
        MealLog(
          loggedAt: DateTime.now(),
          mealType:
              MealType.fromString((p['meal_type'] ?? 'snack').toString()),
          name: (p['name'] ?? 'Món ăn Coach').toString(),
          portionDesc: (p['portion_desc'] ?? '1 phần').toString(),
          calories: (p['calories'] as num?)?.toDouble() ?? 0,
          proteinG: (p['protein_g'] as num?)?.toDouble() ?? 0,
          carbsG: (p['carbs_g'] as num?)?.toDouble() ?? 0,
          fatG: (p['fat_g'] as num?)?.toDouble() ?? 0,
          fiberG: (p['fiber_g'] as num?)?.toDouble() ?? 0,
          source: 'ai_coach',
        ),
      );
    } else if (action.type == 'log_water') {
      await addWater(
        drinkType: (p['drink_type'] ?? 'Nước lọc').toString(),
        volumeMl: (p['volume_ml'] as num?)?.toInt() ?? 250,
        caffeineMg: (p['caffeine_mg'] as num?)?.toInt() ?? 0,
      );
    } else if (action.type == 'log_weight') {
      final w = (p['weight_kg'] as num?)?.toDouble();
      if (w != null && w > 20 && w < 300) {
        await addWeight(w, note: 'Via AI Coach');
      }
    } else if (action.type == 'log_workout') {
      final type = WorkoutType.fromString((p['type'] ?? 'other').toString());
      final mins = (p['duration_min'] as num?)?.toInt() ?? 30;
      await addWorkout(
        WorkoutLog(
          loggedAt: DateTime.now(),
          type: type,
          title: (p['title'] ?? type.label).toString(),
          durationMin: mins,
          caloriesBurned: TdeeCalculator.calculateWorkoutCalories(
            type: type,
            weightKg: profile.weightKg,
            durationMin: mins,
          ),
        ),
      );
    }

    if (msg.id != null) {
      await _db.markCoachActionApplied(msg.id!);
      coachMessages = await _db.getCoachMessages();
      notifyListeners();
    }
  }

  Future<void> clearCoachChat() async {
    await _db.clearCoachMessages();
    coachMessages = const [];
    notifyListeners();
  }

  Future<void> _refreshDayAndWeekly() async {
    summary = await _db.getDailySummary(selectedDate);
    meals = await _db.getMealsForDate(selectedDate);
    favoriteMeals = await _db.getFavoriteMeals();
    weeklyCalories = await _db.getWeeklyCalories(selectedDate);
    streak = await _db.computeStreak(profile);
    notifyListeners();
  }
}
