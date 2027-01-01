import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutree_local/core/label_ocr_parser.dart';
import 'package:nutree_local/core/tdee_calculator.dart';
import 'package:nutree_local/models/nutrition_models.dart';
import 'package:nutree_local/services/ai_nutrition_service.dart';

void main() {
  group('TdeeCalculator', () {
    test('calculates Mifflin-St Jeor BMR, TDEE and fat-loss macros', () {
      final res = TdeeCalculator.calculateTargets(
        sex: Sex.male,
        age: 26,
        heightCm: 172,
        weightKg: 70,
        activityLevel: ActivityLevel.moderate,
        goalMode: GoalMode.lose,
      );

      // BMR = 10*70 + 6.25*172 - 5*26 + 5 = 700 + 1075 - 130 + 5 = 1650
      expect(res.bmr, 1650);
      expect(res.tdee, (1650 * 1.55).round());
      expect(res.targetCalories, res.tdee - 400);
      expect(res.proteinG, 140);
      expect(res.waterMl, 2450);
    });

    test('computes adaptive kcal reduction when fat loss stalls', () {
      final now = DateTime(2026, 12, 31);
      final logs = [
        WeightLog(loggedAt: now.subtract(const Duration(days: 7)), weightKg: 70.0),
        WeightLog(loggedAt: now.subtract(const Duration(days: 5)), weightKg: 70.1),
        WeightLog(loggedAt: now.subtract(const Duration(days: 2)), weightKg: 69.9),
        WeightLog(loggedAt: now, weightKg: 70.0),
      ];
      final rec = TdeeCalculator.computeAdaptiveAdjustment(
        logs: logs,
        goalMode: GoalMode.lose,
        currentTargetCalories: 2100,
      );
      expect(rec, isNotNull);
      expect(rec!.suggestedDeltaKcal, -150);
    });
  });

  group('LabelOcrParser', () {
    test('parses English Nutrition Facts label', () {
      const sample = '''
Nutrition Facts
Serving Size: 1 scoop (30g)
Calories 120
Total Fat 1.5g
Total Carbohydrate 3g
Dietary Fiber 1g
Protein 24g
''';
      final parsed = LabelOcrParser.parse(sample);
      expect(parsed.servingDesc, '1 scoop (30g)');
      expect(parsed.calories, 120);
      expect(parsed.fatG, 1.5);
      expect(parsed.carbsG, 3);
      expect(parsed.fiberG, 1);
      expect(parsed.proteinG, 24);
    });

    test('parses Vietnamese nutrition label with kJ fallback', () {
      const sample = '''
Thành phần dinh dưỡng trên 100ml
Năng lượng: 418 kJ
Chất đạm: 3,2 g
Chất béo: 3,5 g
Tinh bột: 4,8 g
''';
      final parsed = LabelOcrParser.parse(sample);
      expect(parsed.servingDesc, 'Per 100ml');
      expect(parsed.calories, 100);
      expect(parsed.proteinG, 3.2);
      expect(parsed.fatG, 3.5);
      expect(parsed.carbsG, 4.8);
    });
  });

  group('AiMealAnalysis & MealLog', () {
    test('scales analysis and round-trips MealLog map', () {
      final analysis = AiMealAnalysis.fromJson({
        'dish_name': 'Phở bò',
        'portion_desc': '1 tô',
        'total_calories': 480,
        'protein_g': 28,
        'carbs_g': 58,
        'fat_g': 14,
        'fiber_g': 2,
        'confidence': 0.9,
        'items': [
          {
            'name': 'Bánh phở',
            'portion': '200g',
            'calories': 240,
            'protein_g': 4,
            'carbs_g': 52,
            'fat_g': 1,
          }
        ],
      });

      final doubled = analysis.scaled(1.5);
      expect(doubled.calories, 720);
      expect(doubled.items.first.calories, 360);

      final log = MealLog(
        id: 1,
        loggedAt: DateTime(2026, 12, 31, 12, 0),
        mealType: MealType.lunch,
        name: doubled.dishName,
        portionDesc: doubled.portionDesc,
        calories: doubled.calories,
        proteinG: doubled.proteinG,
        carbsG: doubled.carbsG,
        fatG: doubled.fatG,
        fiberG: doubled.fiberG,
        source: 'gemini_photo',
        items: doubled.items,
      );
      final roundTrip = MealLog.fromMap(log.toMap());
      expect(roundTrip.name, 'Phở bò');
      expect(roundTrip.calories, 720);
      expect(roundTrip.items.length, 1);
    });
  });

  group('AiNutritionService', () {
    test('sends Gemini photo payload and parses fenced JSON response', () async {
      late Uri capturedUri;
      late Map<String, dynamic> capturedBody;

      final mockClient = MockClient((req) async {
        capturedUri = req.url;
        capturedBody = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response.bytes(
          utf8.encode(jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text': '''```json
{
  "dish_name": "Cơm tấm sườn",
  "portion_desc": "1 đĩa",
  "total_calories": 650,
  "protein_g": 32,
  "carbs_g": 75,
  "fat_g": 24,
  "fiber_g": 2,
  "confidence": 0.91,
  "notes": "Thêm dưa leo và rau.",
  "items": []
}
```'''
                    }
                  ]
                }
              }
            ]
          })),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = AiNutritionService(client: mockClient);
      final profile = UserProfile(
        name: 'Operator',
        sex: Sex.male,
        age: 26,
        heightCm: 172,
        weightKg: 70,
        targetWeightKg: 65,
        activityLevel: ActivityLevel.moderate,
        goalMode: GoalMode.lose,
        goalDeltaKcal: -400,
        bmr: 1650,
        tdee: 2558,
        targetCalories: 2158,
        targetProteinG: 140,
        targetCarbsG: 230,
        targetFatG: 65,
        targetFiberG: 30,
        targetWaterMl: 2450,
        geminiApiKey: 'AIzaTestKey123',
        geminiModel: 'gemini-2.5-flash',
        updatedAt: DateTime.now(),
      );

      final result = await service.analyzeMealPhoto(
        profile: profile,
        rawImageBytes: Uint8List.fromList([1, 2, 3, 4]),
      );

      expect(capturedUri.toString(),
          contains('models/gemini-2.5-flash:generateContent?key=AIzaTestKey123'));
      expect(
        ((capturedBody['contents'] as List).first as Map)['parts'],
        hasLength(2),
      );
      expect(result.dishName, 'Cơm tấm sườn');
      expect(result.calories, 650);
    });

    test('supports custom OpenAI-compatible API and blocks network in offline mode', () async {
      late Uri capturedUri;
      late Map<String, String> capturedHeaders;

      final mockClient = MockClient((req) async {
        capturedUri = req.url;
        capturedHeaders = req.headers;
        return http.Response.bytes(
          utf8.encode(jsonEncode({
            'choices': [
              {
                'message': {
                  'content': jsonEncode({
                    'dishes': [
                      {
                        'name': 'Bò xào hành cần',
                        'description': 'Thịt bò và cần tây',
                        'calories': 310,
                        'protein_g': 28,
                        'carbs_g': 10,
                        'fat_g': 18,
                      }
                    ]
                  })
                }
              }
            ]
          })),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = AiNutritionService(client: mockClient);
      final baseProfile = UserProfile(
        name: 'Tester',
        sex: Sex.male,
        age: 26,
        heightCm: 172,
        weightKg: 70,
        targetWeightKg: 65,
        activityLevel: ActivityLevel.moderate,
        goalMode: GoalMode.lose,
        goalDeltaKcal: -400,
        bmr: 1650,
        tdee: 2558,
        targetCalories: 2158,
        targetProteinG: 140,
        targetCarbsG: 230,
        targetFatG: 65,
        targetFiberG: 30,
        targetWaterMl: 2450,
        aiMode: AiProviderMode.custom,
        customApiUrl: 'https://my-gateway.example.com/v1',
        customApiKey: 'sk-test-local',
        customModel: 'gpt-4o-mini',
        updatedAt: DateTime.now(),
      );

      final dishes = await service.scanMenuPhoto(
        profile: baseProfile,
        rawImageBytes: Uint8List.fromList([1, 2, 3]),
      );
      expect(
        capturedUri.toString(),
        'https://my-gateway.example.com/v1/chat/completions',
      );
      expect(capturedHeaders['Authorization'], 'Bearer sk-test-local');
      expect(dishes.length, 1);
      expect(dishes.first.name, 'Bò xào hành cần');

      final offlineProfile =
          baseProfile.copyWith(aiMode: AiProviderMode.offline);
      expect(
        () => service.parseMealText(
            profile: offlineProfile, description: 'Phở bò'),
        throwsA(isA<AiServiceException>()),
      );
    });
  });

  group('Nutries v2 Calculators & Models', () {
    test('estimates U.S. Navy body fat, workout calories, day score, and vacation', () {
      final bf = TdeeCalculator.estimateBodyFatNavy(
        sex: Sex.male,
        heightCm: 175,
        neckCm: 38,
        waistCm: 82,
      );
      expect(bf, greaterThan(8));
      expect(bf, lessThan(25));

      final burned = TdeeCalculator.calculateWorkoutCalories(
        type: WorkoutType.running,
        weightKg: 70,
        durationMin: 30,
      );
      expect(burned, 315);

      final start = DateTime(2027, 1, 1);
      final end = DateTime(2027, 1, 5);
      final profile = UserProfile(
        name: 'Tester',
        sex: Sex.male,
        age: 26,
        heightCm: 175,
        weightKg: 70,
        targetWeightKg: 66,
        activityLevel: ActivityLevel.moderate,
        goalMode: GoalMode.lose,
        goalDeltaKcal: -400,
        bmr: 1669,
        tdee: 2587,
        targetCalories: 2187,
        targetProteinG: 140,
        targetCarbsG: 240,
        targetFatG: 65,
        targetFiberG: 30,
        targetWaterMl: 2450,
        vacationStart: start,
        vacationEnd: end,
        updatedAt: start,
      );
      expect(profile.isOnVacationOn(DateTime(2027, 1, 3)), isTrue);
      expect(profile.vacationDaysRemaining(DateTime(2027, 1, 3)), 3);

      final score = TdeeCalculator.calculateDayScore(
        profile: profile,
        summary: const DailySummary(
          calories: 2100,
          proteinG: 135,
          carbsG: 220,
          fatG: 60,
          fiberG: 28,
          waterMl: 2400,
          caffeineMg: 0,
          mealCount: 3,
        ),
      );
      expect(score.score, greaterThanOrEqualTo(85));
    });
  });
}
