import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:http/http.dart' as http;

import '../models/nutrition_models.dart';

class AiServiceException implements Exception {
  AiServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}

class CoachReply {
  const CoachReply({required this.reply, this.action});
  final String reply;
  final CoachAction? action;
}

class AiNutritionService {
  AiNutritionService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _mealSystemPrompt = '''
Bạn là chuyên gia dinh dưỡng AI chuyên ẩm thực Việt Nam và quốc tế.
Phân tích món ăn từ ảnh hoặc mô tả văn bản. Ước lượng khẩu phần thực tế (tô/đĩa/chén/gram) và tính dinh dưỡng sát nhất.
Trả về ĐÚNG JSON object theo schema sau, KHÔNG markdown, KHÔNG giải thích ngoài JSON:
{
  "dish_name": "Tên món ăn ngắn gọn bằng tiếng Việt",
  "portion_desc": "Mô tả khẩu phần ước lượng, vd: 1 tô vừa (~500g)",
  "total_calories": 480,
  "protein_g": 28,
  "carbs_g": 56,
  "fat_g": 15,
  "fiber_g": 3,
  "confidence": 0.88,
  "notes": "1 câu nhận xét ngắn về cân bằng dinh dưỡng hoặc cách ăn tối ưu",
  "items": [
    {
      "name": "Thành phần món",
      "portion": "150g",
      "calories": 200,
      "protein_g": 20,
      "carbs_g": 0,
      "fat_g": 12,
      "fiber_g": 0
    }
  ]
}
''';

  Future<String> testConnection(UserProfile profile) async {
    switch (profile.aiMode) {
      case AiProviderMode.offline:
        return 'Đang bật chế độ Offline 100% — Không gửi dữ liệu ra ngoài.';

      case AiProviderMode.ollama:
        final base = _normalizeBaseUrl(profile.ollamaUrl);
        final res = await _client
            .get(Uri.parse('$base/api/tags'))
            .timeout(const Duration(seconds: 8));
        if (res.statusCode != 200) {
          throw AiServiceException(
              'Ollama trả HTTP ${res.statusCode}: ${res.body}');
        }
        return 'Kết nối Ollama OK ($base)';

      case AiProviderMode.custom:
        final base = _normalizeBaseUrl(profile.customApiUrl);
        if (base.isEmpty) {
          throw AiServiceException('Chưa nhập Custom Base URL.');
        }
        final uri = _resolveOpenAiEndpoint(base);
        final model = profile.customModel.trim().isEmpty
            ? 'gpt-4o-mini'
            : profile.customModel.trim();
        final headers = <String, String>{
          'Content-Type': 'application/json',
          if (profile.customApiKey.trim().isNotEmpty)
            'Authorization': 'Bearer ${profile.customApiKey.trim()}',
        };
        final res = await _client
            .post(
              uri,
              headers: headers,
              body: jsonEncode({
                'model': model,
                'messages': [
                  {'role': 'user', 'content': 'Reply with {"status":"OK"}'}
                ],
                'max_tokens': 32,
              }),
            )
            .timeout(const Duration(seconds: 15));
        if (res.statusCode != 200) {
          throw AiServiceException(
              'API riêng trả HTTP ${res.statusCode}: ${res.body}');
        }
        return 'Kết nối API riêng OK ($model)';

      case AiProviderMode.gemini:
        final key = profile.geminiApiKey.trim();
        if (key.isEmpty) {
          throw AiServiceException('Chưa nhập Gemini API key.');
        }
        final model = profile.geminiModel.trim().isEmpty
            ? 'gemini-3.5-flash-lite'
            : profile.geminiModel.trim();
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$key',
        );
        final res = await _client
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'contents': [
                  {
                    'parts': [
                      {'text': 'Reply with OK'}
                    ]
                  }
                ],
                'generationConfig': {'maxOutputTokens': 64}
              }),
            )
            .timeout(const Duration(seconds: 15));
        if (res.statusCode != 200) {
          throw AiServiceException(_extractGeminiError(res.statusCode, res.body));
        }
        return 'Gemini API OK ($model)';
    }
  }

  Future<AiMealAnalysis> analyzeMealPhoto({
    required UserProfile profile,
    required Uint8List rawImageBytes,
    String? userHint,
  }) async {
    final compressed = await _compressForVision(rawImageBytes);
    final b64 = base64Encode(compressed);
    final prompt = [
      _mealSystemPrompt,
      if (userHint != null && userHint.trim().isNotEmpty)
        'Ghi chú thêm của người dùng: ${userHint.trim()}',
      'Hãy phân tích ảnh bữa ăn này và trả JSON.',
    ].join('\n\n');

    final jsonMap = await _callAiJson(
      profile: profile,
      prompt: prompt,
      imageB64: b64,
    );
    return AiMealAnalysis.fromJson(jsonMap);
  }

  Future<AiMealAnalysis> parseMealText({
    required UserProfile profile,
    required String description,
  }) async {
    final prompt = '''
$_mealSystemPrompt

Mô tả bữa ăn của người dùng: "${description.trim()}"
Hãy phân tích và trả JSON.
''';
    final jsonMap = await _callAiJson(profile: profile, prompt: prompt);
    return AiMealAnalysis.fromJson(jsonMap);
  }

  Future<List<MenuScanDish>> scanMenuPhoto({
    required UserProfile profile,
    required Uint8List rawImageBytes,
  }) async {
    final compressed = await _compressForVision(rawImageBytes);
    final b64 = base64Encode(compressed);
    const prompt = '''
Bạn là chuyên gia dinh dưỡng AI. Hãy đọc thực đơn nhà hàng/quán ăn trong ảnh và liệt kê tối đa 8 món nổi bật nhất.
Trả về ĐÚNG JSON object theo schema:
{
  "dishes": [
    {
      "name": "Tên món ăn",
      "description": "Mô tả ngắn thành phần chính",
      "calories": 420,
      "protein_g": 26,
      "carbs_g": 40,
      "fat_g": 15,
      "fiber_g": 3
    }
  ]
}
''';
    final jsonMap = await _callAiJson(
      profile: profile,
      prompt: prompt,
      imageB64: b64,
    );
    final list = (jsonMap['dishes'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => MenuScanDish.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<RecipeItem> parseRecipeFromInput({
    required UserProfile profile,
    required String input,
  }) async {
    final trimmed = input.trim();
    final isUrl =
        trimmed.startsWith('http://') || trimmed.startsWith('https://');
    final prompt = '''
Bạn là đầu bếp & chuyên gia dinh dưỡng AI.
Hãy tạo công thức nấu ăn chi tiết bằng tiếng Việt từ ${isUrl ? 'đường link/chủ đề video' : 'mô tả món ăn'} sau:
"$trimmed"

Trả về ĐÚNG JSON object:
{
  "title": "Tên món ăn",
  "category": "Cơm nhà | Eat Clean | Món Việt | Bữa sáng",
  "prep_minutes": 20,
  "servings": 1,
  "calories": 460,
  "protein_g": 30,
  "carbs_g": 48,
  "fat_g": 14,
  "fiber_g": 4,
  "ingredients": ["150g ...", "100g ..."],
  "steps": ["Bước 1...", "Bước 2..."]
}
''';
    final jsonMap = await _callAiJson(profile: profile, prompt: prompt);
    return RecipeItem.fromAiJson(
      jsonMap,
      sourceUrl: isUrl ? trimmed : '',
    );
  }

  Future<CoachReply> chatWithCoach({
    required UserProfile profile,
    required DailySummary summary,
    required List<MealLog> todayMeals,
    required List<WeightLog> recentWeights,
    required List<CoachMessage> history,
    required String userMessage,
  }) async {
    final remainCal = profile.targetCalories - summary.calories.round();
    final remainP = profile.targetProteinG - summary.proteinG.round();
    final remainC = profile.targetCarbsG - summary.carbsG.round();
    final remainF = profile.targetFatG - summary.fatG.round();

    final mealsText = todayMeals.isEmpty
        ? 'Chưa log món nào hôm nay.'
        : todayMeals
            .map((m) =>
                '- [${m.mealType.label}] ${m.name} (${m.portionDesc}): ${m.calories.round()} kcal, P ${m.proteinG.round()}g, C ${m.carbsG.round()}g, F ${m.fatG.round()}g')
            .join('\n');

    final weightsText = recentWeights.isEmpty
        ? '${profile.weightKg} kg'
        : recentWeights
            .take(5)
            .map((w) =>
                '${w.loggedAt.month}/${w.loggedAt.day}: ${w.weightKg} kg')
            .join(', ');

    final systemContext = '''
Bạn là Nutries Coach — huấn luyện viên dinh dưỡng & thể chất cá nhân thông minh, trả lời ngắn gọn, thực tế, bằng tiếng Việt.
Hồ sơ người dùng (${profile.name}):
- Mục tiêu: ${profile.goalMode.label}, Cân nặng hiện tại ${profile.weightKg} kg -> Mục tiêu ${profile.targetWeightKg} kg
- Target ngày: ${profile.targetCalories} kcal | Protein ${profile.targetProteinG}g | Carbs ${profile.targetCarbsG}g | Fat ${profile.targetFatG}g | Nước ${profile.targetWaterMl} ml
Tình trạng hôm nay:
- Đã nạp: ${summary.calories.round()} kcal (Còn lại: $remainCal kcal) | Đốt tập luyện: ${summary.caloriesBurned.round()} kcal (${summary.workoutMinutes} phút)
- Macros đã nạp: P ${summary.proteinG.round()}g (còn ${remainP}g), C ${summary.carbsG.round()}g (còn ${remainC}g), F ${summary.fatG.round()}g (còn ${remainF}g)
- Nước: ${summary.waterMl} / ${profile.targetWaterMl} ml | Caffeine: ${summary.caffeineMg} mg
- Các bữa hôm nay:
$mealsText
- Cân nặng gần đây: $weightsText

Quy tắc trả lời:
Luôn trả về JSON object hợp lệ với 2 trường:
{
  "reply": "Câu trả lời súc tích, thực tế (tối đa 4-5 câu hoặc bullet ngắn)",
  "action": null HOẶC {
    "type": "log_meal" | "log_water" | "log_weight" | "log_workout",
    "title": "Nhãn nút xác nhận ngắn, vd: Ghi nhận 300ml nước",
    "payload": { ... }
  }
}
Nếu người dùng yêu cầu ghi/log món ăn, nước uống, cân nặng hoặc buổi tập, hãy tạo "action" tương ứng:
- log_meal payload: {"name": "...", "portion_desc": "...", "calories": 350, "protein_g": 25, "carbs_g": 30, "fat_g": 12, "fiber_g": 3, "meal_type": "lunch"}
- log_water payload: {"drink_type": "Nước lọc", "volume_ml": 300, "caffeine_mg": 0}
- log_weight payload: {"weight_kg": 69.5}
- log_workout payload: {"type": "running" | "gym" | "swimming" | "cycling" | "walking" | "yoga" | "hiit" | "other", "title": "Chạy bộ", "duration_min": 30}
Nếu chỉ hỏi tư vấn hoặc gợi ý món ăn thì để "action": null.
''';

    final recentHistory = history
        .skip(history.length > 6 ? history.length - 6 : 0)
        .map((m) => '${m.role == 'user' ? 'User' : 'Coach'}: ${m.content}')
        .join('\n');

    final prompt = '''
$systemContext

Lịch sử gần đây:
$recentHistory

User: $userMessage
Trả về JSON:
''';

    final jsonMap = await _callAiJson(profile: profile, prompt: prompt);

    final replyText = (jsonMap['reply'] ?? 'Đã ghi nhận.').toString();
    final rawAction = jsonMap['action'];
    CoachAction? action;
    if (rawAction is Map) {
      action = CoachAction.fromJson(Map<String, dynamic>.from(rawAction));
      if (action.type.isEmpty) action = null;
    }
    return CoachReply(reply: replyText, action: action);
  }

  Future<Map<String, dynamic>> _callAiJson({
    required UserProfile profile,
    required String prompt,
    String? imageB64,
  }) {
    switch (profile.aiMode) {
      case AiProviderMode.offline:
        throw AiServiceException(
          'Đang bật chế độ Offline 100%. Vào tab Tôi → Cấu hình API riêng để chọn Gemini, Ollama hoặc API riêng.',
        );
      case AiProviderMode.ollama:
        return _callOllamaJson(
            profile: profile, prompt: prompt, imageB64: imageB64);
      case AiProviderMode.custom:
        return _callCustomOpenAiJson(
            profile: profile, prompt: prompt, imageB64: imageB64);
      case AiProviderMode.gemini:
        return _callGeminiJson(
            profile: profile, prompt: prompt, imageB64: imageB64);
    }
  }

  Future<Map<String, dynamic>> _callGeminiJson({
    required UserProfile profile,
    required String prompt,
    String? imageB64,
  }) async {
    final key = profile.geminiApiKey.trim();
    if (key.isEmpty) {
      throw AiServiceException(
          'Chưa cấu hình Gemini API key. Vào tab Tôi để dán key.');
    }
    final model = profile.geminiModel.trim().isEmpty
        ? 'gemini-3.5-flash-lite'
        : profile.geminiModel.trim();

    final parts = <Map<String, dynamic>>[
      {'text': prompt},
      if (imageB64 != null)
        {
          'inlineData': {
            'mimeType': 'image/jpeg',
            'data': imageB64,
          }
        },
    ];

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$key',
    );
    final res = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {'parts': parts}
            ],
            'generationConfig': {
              'temperature': 0.2,
              'responseMimeType': 'application/json',
            },
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (res.statusCode != 200) {
      throw AiServiceException(_extractGeminiError(res.statusCode, res.body));
    }

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final candidates = (decoded['candidates'] as List?) ?? const [];
    if (candidates.isEmpty) {
      throw AiServiceException(
          'Gemini không trả về kết quả (có thể bị chặn safety).');
    }
    final content = (candidates.first as Map)['content'] as Map?;
    final outParts = (content?['parts'] as List?) ?? const [];
    final text = outParts
        .whereType<Map>()
        .map((p) => (p['text'] ?? '').toString())
        .join('\n')
        .trim();

    return _decodeJsonObject(text);
  }

  Future<Map<String, dynamic>> _callCustomOpenAiJson({
    required UserProfile profile,
    required String prompt,
    String? imageB64,
  }) async {
    final base = _normalizeBaseUrl(profile.customApiUrl);
    if (base.isEmpty) {
      throw AiServiceException('Chưa cấu hình URL API riêng.');
    }
    final uri = _resolveOpenAiEndpoint(base);
    final model = profile.customModel.trim().isEmpty
        ? 'gpt-4o-mini'
        : profile.customModel.trim();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (profile.customApiKey.trim().isNotEmpty)
        'Authorization': 'Bearer ${profile.customApiKey.trim()}',
    };

    final dynamic userContent = imageB64 == null
        ? prompt
        : [
            {'type': 'text', 'text': prompt},
            {
              'type': 'image_url',
              'image_url': {'url': 'data:image/jpeg;base64,$imageB64'},
            },
          ];

    final res = await _client
        .post(
          uri,
          headers: headers,
          body: jsonEncode({
            'model': model,
            'temperature': 0.2,
            'messages': [
              {'role': 'user', 'content': userContent},
            ],
          }),
        )
        .timeout(const Duration(seconds: 50));

    if (res.statusCode != 200) {
      throw AiServiceException('API riêng HTTP ${res.statusCode}: ${res.body}');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final choices = (decoded['choices'] as List?) ?? const [];
    if (choices.isEmpty) {
      throw AiServiceException('API riêng không trả về choices.');
    }
    final msg = (choices.first as Map)['message'] as Map?;
    final text = (msg?['content'] ?? '').toString();
    return _decodeJsonObject(text);
  }

  Future<Map<String, dynamic>> _callOllamaJson({
    required UserProfile profile,
    required String prompt,
    String? imageB64,
  }) async {
    final base = _normalizeBaseUrl(profile.ollamaUrl);
    final model = profile.ollamaModel.trim().isEmpty
        ? 'qwen2.5vl:7b'
        : profile.ollamaModel.trim();

    final message = <String, dynamic>{
      'role': 'user',
      'content': prompt,
      if (imageB64 != null) 'images': [imageB64],
    };

    final res = await _client
        .post(
          Uri.parse('$base/api/chat'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'model': model,
            'messages': [message],
            'stream': false,
            'format': 'json',
          }),
        )
        .timeout(const Duration(seconds: 60));

    if (res.statusCode != 200) {
      throw AiServiceException('Ollama HTTP ${res.statusCode}: ${res.body}');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final text = ((decoded['message'] as Map?)?['content'] ?? '').toString();
    return _decodeJsonObject(text);
  }

  Uri _resolveOpenAiEndpoint(String base) {
    if (base.endsWith('/chat/completions')) {
      return Uri.parse(base);
    }
    if (base.endsWith('/v1')) {
      return Uri.parse('$base/chat/completions');
    }
    return Uri.parse('$base/v1/chat/completions');
  }

  Future<Uint8List> _compressForVision(Uint8List rawBytes) async {
    if (rawBytes.lengthInBytes < 350 * 1024) return rawBytes;
    try {
      final result = await FlutterImageCompress.compressWithList(
        rawBytes,
        minWidth: 1024,
        minHeight: 1024,
        quality: 82,
        format: CompressFormat.jpeg,
      );
      return result.isNotEmpty ? result : rawBytes;
    } catch (_) {
      return rawBytes;
    }
  }

  Map<String, dynamic> _decodeJsonObject(String raw) {
    var cleaned = raw.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }
    final start = cleaned.indexOf('{');
    final end = cleaned.lastIndexOf('}');
    if (start >= 0 && end > start) {
      cleaned = cleaned.substring(start, end + 1);
    }
    final parsed = jsonDecode(cleaned);
    if (parsed is Map<String, dynamic>) return parsed;
    throw AiServiceException('AI trả JSON không đúng định dạng object.');
  }

  String _extractGeminiError(int status, String body) {
    try {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final msg = (decoded['error'] as Map?)?['message']?.toString();
      if (msg != null && msg.isNotEmpty) {
        return 'Gemini ($status): $msg';
      }
    } catch (_) {}
    return 'Gemini HTTP $status';
  }

  String _normalizeBaseUrl(String url) {
    final trimmed = url.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }
}
