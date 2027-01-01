import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/tdee_calculator.dart';
import '../models/nutrition_models.dart';
import 'seed_foods.dart';

class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'nutree_local.db');
    _db = await openDatabase(
      fullPath,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE user_profile (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            sex TEXT NOT NULL,
            age INTEGER NOT NULL,
            height_cm REAL NOT NULL,
            weight_kg REAL NOT NULL,
            target_weight_kg REAL NOT NULL,
            activity_level TEXT NOT NULL,
            goal_mode TEXT NOT NULL,
            goal_delta_kcal INTEGER NOT NULL,
            bmr INTEGER NOT NULL,
            tdee INTEGER NOT NULL,
            target_calories INTEGER NOT NULL,
            target_protein_g INTEGER NOT NULL,
            target_carbs_g INTEGER NOT NULL,
            target_fat_g INTEGER NOT NULL,
            target_fiber_g INTEGER NOT NULL,
            target_water_ml INTEGER NOT NULL,
            gemini_api_key TEXT NOT NULL DEFAULT '',
            gemini_model TEXT NOT NULL DEFAULT 'gemini-3.5-flash-lite',
            use_ollama INTEGER NOT NULL DEFAULT 0,
            ollama_url TEXT NOT NULL DEFAULT 'http://192.168.1.100:11434',
            ollama_model TEXT NOT NULL DEFAULT 'qwen2.5vl:7b',
            ai_mode TEXT NOT NULL DEFAULT 'gemini',
            custom_api_url TEXT NOT NULL DEFAULT 'https://api.openai.com/v1',
            custom_api_key TEXT NOT NULL DEFAULT '',
            custom_model TEXT NOT NULL DEFAULT 'gpt-4o-mini',
            allow_online_food_lookup INTEGER NOT NULL DEFAULT 1,
            add_burned_calories INTEGER NOT NULL DEFAULT 1,
            weekly_adaptive_enabled INTEGER NOT NULL DEFAULT 1,
            weekly_balance_enabled INTEGER NOT NULL DEFAULT 0,
            training_level TEXT NOT NULL DEFAULT 'Trung bình',
            vacation_start TEXT,
            vacation_end TEXT,
            reminder_meals INTEGER NOT NULL DEFAULT 1,
            reminder_water INTEGER NOT NULL DEFAULT 1,
            reminder_supplement INTEGER NOT NULL DEFAULT 1,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE meal_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            logged_at TEXT NOT NULL,
            meal_type TEXT NOT NULL,
            name TEXT NOT NULL,
            portion_desc TEXT NOT NULL,
            calories REAL NOT NULL,
            protein_g REAL NOT NULL,
            carbs_g REAL NOT NULL,
            fat_g REAL NOT NULL,
            fiber_g REAL NOT NULL DEFAULT 0,
            source TEXT NOT NULL,
            image_path TEXT,
            items_json TEXT,
            confidence REAL NOT NULL DEFAULT 1.0,
            notes TEXT NOT NULL DEFAULT '',
            is_favorite INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE water_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            logged_at TEXT NOT NULL,
            drink_type TEXT NOT NULL,
            volume_ml INTEGER NOT NULL,
            caffeine_mg INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE weight_logs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            logged_at TEXT NOT NULL,
            weight_kg REAL NOT NULL,
            body_fat_pct REAL,
            note TEXT NOT NULL DEFAULT ''
          )
        ''');

        await db.execute('''
          CREATE TABLE food_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            category TEXT NOT NULL,
            serving_desc TEXT NOT NULL,
            calories REAL NOT NULL,
            protein_g REAL NOT NULL,
            carbs_g REAL NOT NULL,
            fat_g REAL NOT NULL,
            fiber_g REAL NOT NULL DEFAULT 0,
            barcode TEXT,
            source TEXT NOT NULL DEFAULT 'local_seed'
          )
        ''');

        await db.execute('''
          CREATE TABLE coach_messages (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            created_at TEXT NOT NULL,
            role TEXT NOT NULL,
            content TEXT NOT NULL,
            action_json TEXT,
            action_applied INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await _createV2Tables(db);

        await db.execute(
            'CREATE INDEX idx_meals_logged_at ON meal_logs(logged_at)');
        await db.execute(
            'CREATE INDEX idx_water_logged_at ON water_logs(logged_at)');
        await db.execute(
            'CREATE INDEX idx_food_barcode ON food_items(barcode)');

        final targets = TdeeCalculator.calculateTargets(
          sex: Sex.male,
          age: 26,
          heightCm: 172,
          weightKg: 70,
          activityLevel: ActivityLevel.moderate,
          goalMode: GoalMode.lose,
        );
        final defaultProfile = UserProfile(
          name: 'Bạn',
          sex: Sex.male,
          age: 26,
          heightCm: 172,
          weightKg: 70,
          targetWeightKg: 65,
          activityLevel: ActivityLevel.moderate,
          goalMode: GoalMode.lose,
          goalDeltaKcal: GoalMode.lose.defaultDeltaKcal,
          bmr: targets.bmr,
          tdee: targets.tdee,
          targetCalories: targets.targetCalories,
          targetProteinG: targets.proteinG,
          targetCarbsG: targets.carbsG,
          targetFatG: targets.fatG,
          targetFiberG: targets.fiberG,
          targetWaterMl: targets.waterMl,
          geminiApiKey: '',
          geminiModel: 'gemini-3.5-flash-lite',
          updatedAt: DateTime.now(),
        );
        await db.insert('user_profile', defaultProfile.toMap());

        final batch = db.batch();
        for (final item in kSeedFoodItems) {
          batch.insert('food_items', item.toMap());
        }
        await batch.commit(noResult: true);

        await _seedV2Defaults(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          const cols = [
            "ALTER TABLE user_profile ADD COLUMN ai_mode TEXT NOT NULL DEFAULT 'gemini'",
            "ALTER TABLE user_profile ADD COLUMN custom_api_url TEXT NOT NULL DEFAULT 'https://api.openai.com/v1'",
            "ALTER TABLE user_profile ADD COLUMN custom_api_key TEXT NOT NULL DEFAULT ''",
            "ALTER TABLE user_profile ADD COLUMN custom_model TEXT NOT NULL DEFAULT 'gpt-4o-mini'",
            'ALTER TABLE user_profile ADD COLUMN allow_online_food_lookup INTEGER NOT NULL DEFAULT 1',
            'ALTER TABLE user_profile ADD COLUMN add_burned_calories INTEGER NOT NULL DEFAULT 1',
            'ALTER TABLE user_profile ADD COLUMN weekly_adaptive_enabled INTEGER NOT NULL DEFAULT 1',
            'ALTER TABLE user_profile ADD COLUMN weekly_balance_enabled INTEGER NOT NULL DEFAULT 0',
            "ALTER TABLE user_profile ADD COLUMN training_level TEXT NOT NULL DEFAULT 'Trung bình'",
            'ALTER TABLE user_profile ADD COLUMN vacation_start TEXT',
            'ALTER TABLE user_profile ADD COLUMN vacation_end TEXT',
            'ALTER TABLE user_profile ADD COLUMN reminder_meals INTEGER NOT NULL DEFAULT 1',
            'ALTER TABLE user_profile ADD COLUMN reminder_water INTEGER NOT NULL DEFAULT 1',
            'ALTER TABLE user_profile ADD COLUMN reminder_supplement INTEGER NOT NULL DEFAULT 1',
          ];
          for (final sql in cols) {
            try {
              await db.execute(sql);
            } catch (_) {}
          }
          await _createV2Tables(db);
          await _seedV2Defaults(db);
        }
      },
    );
    return _db!;
  }

  Future<void> _createV2Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS workout_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        logged_at TEXT NOT NULL,
        type TEXT NOT NULL,
        title TEXT NOT NULL,
        duration_min INTEGER NOT NULL,
        intensity INTEGER NOT NULL DEFAULT 2,
        calories_burned REAL NOT NULL,
        steps INTEGER NOT NULL DEFAULT 0,
        hrv_ms INTEGER,
        resting_hr INTEGER,
        note TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sleep_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        logged_at TEXT NOT NULL,
        bedtime TEXT NOT NULL,
        wake_time TEXT NOT NULL,
        duration_minutes INTEGER NOT NULL,
        quality INTEGER NOT NULL DEFAULT 4,
        note TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS supplements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        dosage TEXT NOT NULL,
        timing_label TEXT NOT NULL,
        reminder_time TEXT NOT NULL DEFAULT '08:00',
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS supplement_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        supplement_id INTEGER NOT NULL,
        logged_date TEXT NOT NULL,
        logged_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS body_progress_photos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        taken_at TEXT NOT NULL,
        angle TEXT NOT NULL,
        image_path TEXT NOT NULL,
        weight_kg REAL,
        note TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS body_measurements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        measured_at TEXT NOT NULL,
        height_cm REAL NOT NULL,
        weight_kg REAL NOT NULL,
        neck_cm REAL NOT NULL,
        waist_cm REAL NOT NULL,
        hip_cm REAL,
        chest_cm REAL,
        estimated_body_fat_pct REAL NOT NULL,
        front_image_path TEXT,
        side_image_path TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS recipes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        prep_minutes INTEGER NOT NULL,
        servings INTEGER NOT NULL DEFAULT 1,
        calories REAL NOT NULL,
        protein_g REAL NOT NULL,
        carbs_g REAL NOT NULL,
        fat_g REAL NOT NULL,
        fiber_g REAL NOT NULL DEFAULT 0,
        ingredients_json TEXT NOT NULL,
        steps_json TEXT NOT NULL,
        source_url TEXT NOT NULL DEFAULT '',
        is_favorite INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS meal_plan_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        day_of_week INTEGER NOT NULL,
        meal_type TEXT NOT NULL,
        recipe_id INTEGER,
        title TEXT NOT NULL,
        prep_minutes INTEGER NOT NULL DEFAULT 20,
        calories REAL NOT NULL,
        protein_g REAL NOT NULL,
        carbs_g REAL NOT NULL,
        fat_g REAL NOT NULL,
        fiber_g REAL NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS shopping_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        quantity TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL DEFAULT 'Thực phẩm',
        is_checked INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<void> _seedV2Defaults(Database db) async {
    final supCount =
        Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM supplements')) ??
            0;
    if (supCount == 0) {
      final batch = db.batch();
      for (final s in kDefaultSupplements) {
        batch.insert('supplements', s.toMap());
      }
      await batch.commit(noResult: true);
    }

    final recCount =
        Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM recipes')) ?? 0;
    if (recCount == 0) {
      final batch = db.batch();
      for (final r in kSeedRecipes) {
        batch.insert('recipes', r.toMap());
      }
      await batch.commit(noResult: true);
    }

    final planCount = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM meal_plan_entries')) ??
        0;
    if (planCount == 0 && kSeedRecipes.isNotEmpty) {
      final recipesRows = await db.query('recipes', orderBy: 'id ASC');
      final recipes = recipesRows.map(RecipeItem.fromMap).toList();
      if (recipes.isNotEmpty) {
        final batch = db.batch();
        for (var day = 1; day <= 7; day++) {
          final b = recipes[(day) % recipes.length];
          final l = recipes[(day + 1) % recipes.length];
          final d = recipes[(day + 2) % recipes.length];
          for (final entry in [
            MealPlanEntry(
              dayOfWeek: day,
              mealType: MealType.breakfast,
              recipeId: b.id,
              title: b.title,
              prepMinutes: b.prepMinutes,
              calories: b.calories,
              proteinG: b.proteinG,
              carbsG: b.carbsG,
              fatG: b.fatG,
              fiberG: b.fiberG,
            ),
            MealPlanEntry(
              dayOfWeek: day,
              mealType: MealType.lunch,
              recipeId: l.id,
              title: l.title,
              prepMinutes: l.prepMinutes,
              calories: l.calories,
              proteinG: l.proteinG,
              carbsG: l.carbsG,
              fatG: l.fatG,
              fiberG: l.fiberG,
            ),
            MealPlanEntry(
              dayOfWeek: day,
              mealType: MealType.dinner,
              recipeId: d.id,
              title: d.title,
              prepMinutes: d.prepMinutes,
              calories: d.calories,
              proteinG: d.proteinG,
              carbsG: d.carbsG,
              fatG: d.fatG,
              fiberG: d.fiberG,
            ),
          ]) {
            batch.insert('meal_plan_entries', entry.toMap());
          }
        }
        await batch.commit(noResult: true);
      }
    }
  }

  String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<UserProfile> getProfile() async {
    final db = await database;
    final rows = await db.query('user_profile', where: 'id = 1', limit: 1);
    return UserProfile.fromMap(rows.first);
  }

  Future<void> saveProfile(UserProfile profile) async {
    final db = await database;
    await db.update(
      'user_profile',
      profile.copyWith(updatedAt: DateTime.now()).toMap(),
      where: 'id = 1',
    );
  }

  // ---- Meals ----
  Future<int> insertMeal(MealLog meal) async {
    final db = await database;
    return db.insert('meal_logs', meal.toMap());
  }

  Future<void> updateMeal(MealLog meal) async {
    if (meal.id == null) return;
    final db = await database;
    await db.update('meal_logs', meal.toMap(),
        where: 'id = ?', whereArgs: [meal.id]);
  }

  Future<void> deleteMeal(int id) async {
    final db = await database;
    await db.delete('meal_logs', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<MealLog>> getMealsForDate(DateTime date) async {
    final db = await database;
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    final rows = await db.query(
      'meal_logs',
      where: 'logged_at >= ? AND logged_at < ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'logged_at DESC',
    );
    return rows.map(MealLog.fromMap).toList();
  }

  Future<List<MealLog>> getFavoriteMeals() async {
    final db = await database;
    final rows = await db.query(
      'meal_logs',
      where: 'is_favorite = 1',
      orderBy: 'logged_at DESC',
      limit: 30,
    );
    return rows.map(MealLog.fromMap).toList();
  }

  // ---- Water ----
  Future<int> insertWater(WaterLog water) async {
    final db = await database;
    return db.insert('water_logs', water.toMap());
  }

  Future<void> deleteWater(int id) async {
    final db = await database;
    await db.delete('water_logs', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<WaterLog>> getWaterForDate(DateTime date) async {
    final db = await database;
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    final rows = await db.query(
      'water_logs',
      where: 'logged_at >= ? AND logged_at < ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'logged_at DESC',
    );
    return rows.map(WaterLog.fromMap).toList();
  }

  // ---- Workouts ----
  Future<int> insertWorkout(WorkoutLog workout) async {
    final db = await database;
    return db.insert('workout_logs', workout.toMap());
  }

  Future<void> deleteWorkout(int id) async {
    final db = await database;
    await db.delete('workout_logs', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<WorkoutLog>> getWorkoutsForDate(DateTime date) async {
    final db = await database;
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    final rows = await db.query(
      'workout_logs',
      where: 'logged_at >= ? AND logged_at < ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'logged_at DESC',
    );
    return rows.map(WorkoutLog.fromMap).toList();
  }

  Future<List<WorkoutLog>> getWorkoutsBetween(
      DateTime start, DateTime end) async {
    final db = await database;
    final rows = await db.query(
      'workout_logs',
      where: 'logged_at >= ? AND logged_at < ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'logged_at DESC',
    );
    return rows.map(WorkoutLog.fromMap).toList();
  }

  Future<List<WorkoutLog>> getRecentWorkouts({int limit = 40}) async {
    final db = await database;
    final rows = await db.query(
      'workout_logs',
      orderBy: 'logged_at DESC',
      limit: limit,
    );
    return rows.map(WorkoutLog.fromMap).toList();
  }

  // ---- Sleep ----
  Future<int> insertSleep(SleepLog sleep) async {
    final db = await database;
    return db.insert('sleep_logs', sleep.toMap());
  }

  Future<void> deleteSleep(int id) async {
    final db = await database;
    await db.delete('sleep_logs', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<SleepLog>> getSleepForDate(DateTime date) async {
    final db = await database;
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    final rows = await db.query(
      'sleep_logs',
      where: 'logged_at >= ? AND logged_at < ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'logged_at DESC',
    );
    return rows.map(SleepLog.fromMap).toList();
  }

  Future<List<SleepLog>> getRecentSleep({int limit = 30}) async {
    final db = await database;
    final rows = await db.query(
      'sleep_logs',
      orderBy: 'logged_at DESC',
      limit: limit,
    );
    return rows.map(SleepLog.fromMap).toList();
  }

  // ---- Supplements ----
  Future<List<SupplementItem>> getSupplements({bool activeOnly = true}) async {
    final db = await database;
    final rows = await db.query(
      'supplements',
      where: activeOnly ? 'is_active = 1' : null,
      orderBy: 'id ASC',
    );
    return rows.map(SupplementItem.fromMap).toList();
  }

  Future<int> insertSupplement(SupplementItem item) async {
    final db = await database;
    return db.insert('supplements', item.toMap());
  }

  Future<void> deleteSupplement(int id) async {
    final db = await database;
    await db.delete('supplements', where: 'id = ?', whereArgs: [id]);
    await db.delete('supplement_logs',
        where: 'supplement_id = ?', whereArgs: [id]);
  }

  Future<Set<int>> getTakenSupplementIdsForDate(DateTime date) async {
    final db = await database;
    final rows = await db.query(
      'supplement_logs',
      where: 'logged_date = ?',
      whereArgs: [_dayKey(date)],
    );
    return rows.map((r) => r['supplement_id'] as int).toSet();
  }

  Future<void> toggleSupplementForDate(
      int supplementId, DateTime date) async {
    final db = await database;
    final key = _dayKey(date);
    final existing = await db.query(
      'supplement_logs',
      where: 'supplement_id = ? AND logged_date = ?',
      whereArgs: [supplementId, key],
    );
    if (existing.isNotEmpty) {
      await db.delete(
        'supplement_logs',
        where: 'supplement_id = ? AND logged_date = ?',
        whereArgs: [supplementId, key],
      );
    } else {
      await db.insert('supplement_logs', {
        'supplement_id': supplementId,
        'logged_date': key,
        'logged_at': DateTime.now().toIso8601String(),
      });
    }
  }

  // ---- Body Progress & Measurements ----
  Future<int> insertBodyPhoto(BodyProgressPhoto photo) async {
    final db = await database;
    return db.insert('body_progress_photos', photo.toMap());
  }

  Future<void> deleteBodyPhoto(int id) async {
    final db = await database;
    await db.delete('body_progress_photos', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<BodyProgressPhoto>> getBodyPhotos({int limit = 60}) async {
    final db = await database;
    final rows = await db.query(
      'body_progress_photos',
      orderBy: 'taken_at DESC',
      limit: limit,
    );
    return rows.map(BodyProgressPhoto.fromMap).toList();
  }

  Future<int> insertBodyMeasurement(BodyMeasurement m) async {
    final db = await database;
    return db.insert('body_measurements', m.toMap());
  }

  Future<List<BodyMeasurement>> getBodyMeasurements({int limit = 30}) async {
    final db = await database;
    final rows = await db.query(
      'body_measurements',
      orderBy: 'measured_at DESC',
      limit: limit,
    );
    return rows.map(BodyMeasurement.fromMap).toList();
  }

  // ---- Recipes, Meal Plan & Shopping ----
  Future<List<RecipeItem>> getRecipes() async {
    final db = await database;
    final rows = await db.query('recipes', orderBy: 'id DESC');
    return rows.map(RecipeItem.fromMap).toList();
  }

  Future<int> insertRecipe(RecipeItem recipe) async {
    final db = await database;
    return db.insert('recipes', recipe.toMap());
  }

  Future<void> updateRecipe(RecipeItem recipe) async {
    if (recipe.id == null) return;
    final db = await database;
    await db.update('recipes', recipe.toMap(),
        where: 'id = ?', whereArgs: [recipe.id]);
  }

  Future<void> deleteRecipe(int id) async {
    final db = await database;
    await db.delete('recipes', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<MealPlanEntry>> getMealPlanEntries() async {
    final db = await database;
    final rows = await db.query(
      'meal_plan_entries',
      orderBy: 'day_of_week ASC, id ASC',
    );
    return rows.map(MealPlanEntry.fromMap).toList();
  }

  Future<void> replaceMealPlanEntries(List<MealPlanEntry> entries) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('meal_plan_entries');
      for (final e in entries) {
        await txn.insert('meal_plan_entries', e.toMap());
      }
    });
  }

  Future<void> upsertMealPlanSlot(MealPlanEntry entry) async {
    final db = await database;
    await db.delete(
      'meal_plan_entries',
      where: 'day_of_week = ? AND meal_type = ?',
      whereArgs: [entry.dayOfWeek, entry.mealType.name],
    );
    await db.insert('meal_plan_entries', entry.toMap());
  }

  Future<List<ShoppingItem>> getShoppingItems() async {
    final db = await database;
    final rows = await db.query(
      'shopping_items',
      orderBy: 'is_checked ASC, id DESC',
    );
    return rows.map(ShoppingItem.fromMap).toList();
  }

  Future<int> insertShoppingItem(ShoppingItem item) async {
    final db = await database;
    return db.insert('shopping_items', item.toMap());
  }

  Future<void> toggleShoppingItem(ShoppingItem item) async {
    if (item.id == null) return;
    final db = await database;
    await db.update(
      'shopping_items',
      {'is_checked': item.isChecked ? 0 : 1},
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<void> deleteShoppingItem(int id) async {
    final db = await database;
    await db.delete('shopping_items', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearCheckedShoppingItems() async {
    final db = await database;
    await db.delete('shopping_items', where: 'is_checked = 1');
  }

  // ---- Summaries & Streak ----
  Future<DailySummary> getDailySummary(DateTime date) async {
    final meals = await getMealsForDate(date);
    final waters = await getWaterForDate(date);
    final workouts = await getWorkoutsForDate(date);
    final sleeps = await getSleepForDate(date);
    return DailySummary(
      calories: meals.fold(0, (s, e) => s + e.calories),
      proteinG: meals.fold(0, (s, e) => s + e.proteinG),
      carbsG: meals.fold(0, (s, e) => s + e.carbsG),
      fatG: meals.fold(0, (s, e) => s + e.fatG),
      fiberG: meals.fold(0, (s, e) => s + e.fiberG),
      waterMl: waters.fold(0, (s, e) => s + e.volumeMl),
      caffeineMg: waters.fold(0, (s, e) => s + e.caffeineMg),
      mealCount: meals.length,
      caloriesBurned: workouts.fold(0, (s, e) => s + e.caloriesBurned),
      workoutMinutes: workouts.fold(0, (s, e) => s + e.durationMin),
      sleepMinutes: sleeps.fold(0, (s, e) => s + e.durationMinutes),
    );
  }

  Future<Map<DateTime, double>> getWeeklyCalories(DateTime endDate) async {
    final result = <DateTime, double>{};
    final base = DateTime(endDate.year, endDate.month, endDate.day);
    for (var i = 6; i >= 0; i--) {
      final d = base.subtract(Duration(days: i));
      final summary = await getDailySummary(d);
      result[d] = summary.calories;
    }
    return result;
  }

  Future<int> computeStreak(UserProfile profile) async {
    final today = DateTime.now();
    var streak = 0;
    for (var i = 0; i < 365; i++) {
      final day = DateTime(today.year, today.month, today.day)
          .subtract(Duration(days: i));
      final meals = await getMealsForDate(day);
      final onVacation = profile.isOnVacationOn(day);
      if (meals.isNotEmpty || onVacation) {
        streak++;
      } else if (i == 0) {
        // Today hasn't been logged yet; keep checking yesterday.
        continue;
      } else {
        break;
      }
    }
    return streak;
  }

  Future<int> insertWeight(WeightLog entry) async {
    final db = await database;
    final id = await db.insert('weight_logs', entry.toMap());
    final profile = await getProfile();
    await saveProfile(profile.copyWith(weightKg: entry.weightKg));
    return id;
  }

  Future<List<WeightLog>> getWeightLogs({int limit = 60}) async {
    final db = await database;
    final rows = await db.query(
      'weight_logs',
      orderBy: 'logged_at DESC',
      limit: limit,
    );
    return rows.map(WeightLog.fromMap).toList();
  }

  Future<List<FoodItem>> searchFoods(String query) async {
    final db = await database;
    final q = query.trim();
    if (q.isEmpty) {
      final rows = await db.query('food_items', orderBy: 'id ASC', limit: 80);
      return rows.map(FoodItem.fromMap).toList();
    }
    final rows = await db.query(
      'food_items',
      where: 'name LIKE ? OR category LIKE ?',
      whereArgs: ['%$q%', '%$q%'],
      orderBy: 'id DESC',
      limit: 80,
    );
    return rows.map(FoodItem.fromMap).toList();
  }

  Future<FoodItem?> findFoodByBarcode(String barcode) async {
    final db = await database;
    final rows = await db.query(
      'food_items',
      where: 'barcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FoodItem.fromMap(rows.first);
  }

  Future<int> insertFoodItem(FoodItem item) async {
    final db = await database;
    return db.insert('food_items', item.toMap());
  }

  Future<List<CoachMessage>> getCoachMessages({int limit = 40}) async {
    final db = await database;
    final rows = await db.query(
      'coach_messages',
      orderBy: 'id ASC',
      limit: limit,
    );
    return rows.map(CoachMessage.fromMap).toList();
  }

  Future<int> insertCoachMessage(CoachMessage msg) async {
    final db = await database;
    return db.insert('coach_messages', msg.toMap());
  }

  Future<void> markCoachActionApplied(int messageId) async {
    final db = await database;
    await db.update(
      'coach_messages',
      {'action_applied': 1},
      where: 'id = ?',
      whereArgs: [messageId],
    );
  }

  Future<void> clearCoachMessages() async {
    final db = await database;
    await db.delete('coach_messages');
  }

  /// Exports all personal tables (excluding API keys for safety) as JSON string.
  Future<String> exportBackupJson() async {
    final db = await database;
    final profile = (await getProfile()).toMap()
      ..['gemini_api_key'] = ''
      ..['custom_api_key'] = '';
    final meals = await db.query('meal_logs', orderBy: 'logged_at ASC');
    final water = await db.query('water_logs', orderBy: 'logged_at ASC');
    final weights = await db.query('weight_logs', orderBy: 'logged_at ASC');
    final workouts = await db.query('workout_logs', orderBy: 'logged_at ASC');
    final sleeps = await db.query('sleep_logs', orderBy: 'logged_at ASC');
    final supplements = await db.query('supplements', orderBy: 'id ASC');
    final recipes = await db.query('recipes', orderBy: 'id ASC');
    final mealPlans =
        await db.query('meal_plan_entries', orderBy: 'day_of_week ASC');
    final shopping = await db.query('shopping_items', orderBy: 'id ASC');
    final measurements =
        await db.query('body_measurements', orderBy: 'measured_at ASC');
    final foods = await db.query(
      'food_items',
      where: "source != 'local_seed'",
    );
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'nutries_local',
      'exported_at': DateTime.now().toIso8601String(),
      'profile': profile,
      'meal_logs': meals,
      'water_logs': water,
      'weight_logs': weights,
      'workout_logs': workouts,
      'sleep_logs': sleeps,
      'supplements': supplements,
      'recipes': recipes,
      'meal_plan_entries': mealPlans,
      'shopping_items': shopping,
      'body_measurements': measurements,
      'custom_foods': foods,
    });
  }

  Future<int> importBackupJson(String jsonStr) async {
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    final db = await database;
    var count = 0;

    await db.transaction((txn) async {
      Future<void> importList(String key, String table) async {
        final list = (decoded[key] as List?) ?? const [];
        for (final item in list.whereType<Map>()) {
          final copy = Map<String, dynamic>.from(item)..remove('id');
          await txn.insert(table, copy);
          count++;
        }
      }

      await importList('meal_logs', 'meal_logs');
      await importList('water_logs', 'water_logs');
      await importList('weight_logs', 'weight_logs');
      await importList('workout_logs', 'workout_logs');
      await importList('sleep_logs', 'sleep_logs');
      await importList('recipes', 'recipes');
      await importList('shopping_items', 'shopping_items');
      await importList('body_measurements', 'body_measurements');
      await importList('custom_foods', 'food_items');
    });
    return count;
  }
}
