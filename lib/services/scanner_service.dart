import 'dart:convert';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:http/http.dart' as http;

import '../core/label_ocr_parser.dart';
import '../data/local_db.dart';
import '../models/nutrition_models.dart';

class LabelScanResult {
  const LabelScanResult({required this.rawText, required this.parsed});
  final String rawText;
  final ParsedNutritionLabel parsed;
}

class ScannerService {
  ScannerService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Checks local SQLite barcode cache first; optionally falls back to OpenFoodFacts.
  Future<FoodItem?> lookupBarcode(
    String barcode, {
    bool allowOnline = true,
  }) async {
    final code = barcode.trim();
    if (code.isEmpty) return null;

    final cached = await LocalDb.instance.findFoodByBarcode(code);
    if (cached != null) return cached;
    if (!allowOnline) return null;

    final uri = Uri.parse(
      'https://world.openfoodfacts.org/api/v2/product/$code.json?fields=product_name,product_name_vi,brands,serving_size,nutriments',
    );
    final res = await _client
        .get(uri, headers: {'User-Agent': 'Nutries/1.0 (personal-app)'})
        .timeout(const Duration(seconds: 12));

    if (res.statusCode != 200) return null;
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if ((data['status'] as num?)?.toInt() != 1) return null;

    final product = (data['product'] as Map?) ?? {};
    final nutriments = (product['nutriments'] as Map?) ?? {};

    final name = (product['product_name_vi'] ??
            product['product_name'] ??
            'Sản phẩm $code')
        .toString()
        .trim();
    final brand = (product['brands'] ?? '').toString().trim();
    final fullName = brand.isEmpty ? name : '$name ($brand)';
    final serving = (product['serving_size'] ?? '100g').toString();

    final hasServing = nutriments['energy-kcal_serving'] != null;
    final suffix = hasServing ? '_serving' : '_100g';

    double readNum(String baseKey) {
      final v = nutriments['$baseKey$suffix'] ?? nutriments['${baseKey}_100g'];
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0;
      return 0;
    }

    final item = FoodItem(
      name: fullName,
      category: 'Barcode',
      servingDesc: hasServing ? serving : '100g',
      calories: readNum('energy-kcal'),
      proteinG: readNum('proteins'),
      carbsG: readNum('carbohydrates'),
      fatG: readNum('fat'),
      fiberG: readNum('fiber'),
      barcode: code,
      source: 'openfoodfacts',
    );
    final insertedId = await LocalDb.instance.insertFoodItem(item);
    return FoodItem(
      id: insertedId,
      name: item.name,
      category: item.category,
      servingDesc: item.servingDesc,
      calories: item.calories,
      proteinG: item.proteinG,
      carbsG: item.carbsG,
      fatG: item.fatG,
      fiberG: item.fiberG,
      barcode: item.barcode,
      source: item.source,
    );
  }

  Future<LabelScanResult> scanNutritionLabel(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(inputImage);
      final parsed = LabelOcrParser.parse(recognized.text);
      return LabelScanResult(rawText: recognized.text, parsed: parsed);
    } finally {
      await recognizer.close();
    }
  }
}
