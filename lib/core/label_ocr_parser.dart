class ParsedNutritionLabel {
  const ParsedNutritionLabel({
    this.servingDesc = '1 khẩu phần (theo nhãn)',
    this.calories,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.fiberG,
  });

  final String servingDesc;
  final double? calories;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;
  final double? fiberG;

  bool get hasAnyMacro =>
      calories != null ||
      proteinG != null ||
      carbsG != null ||
      fatG != null;
}

/// Parses English & Vietnamese nutrition facts text extracted via on-device MLKit OCR.
class LabelOcrParser {
  static ParsedNutritionLabel parse(String rawText) {
    final normalized = rawText
        .replaceAll(',', '.')
        .replaceAll('\r', '\n');

    final serving = _extractServing(normalized);
    final calories = _extractCalories(normalized);
    final protein = _extractMacro(
      normalized,
      r'(?:protein|chất\s*đạm|đạm)\s*[:\-]?\s*(\d+(?:\.\d+)?)\s*g',
    );
    final carbs = _extractMacro(
      normalized,
      r'(?:total\s*carb(?:ohydrate)?s?|carb(?:ohydrate)?s?|tinh\s*bột|glucid|đường\s*bột)\s*[:\-]?\s*(\d+(?:\.\d+)?)\s*g',
    );
    final fat = _extractMacro(
      normalized,
      r'(?:total\s*fat|chất\s*béo|lipid|fat)\s*[:\-]?\s*(\d+(?:\.\d+)?)\s*g',
    );
    final fiber = _extractMacro(
      normalized,
      r'(?:dietary\s*fiber|fiber|chất\s*xơ|xơ)\s*[:\-]?\s*(\d+(?:\.\d+)?)\s*g',
    );

    return ParsedNutritionLabel(
      servingDesc: serving ?? '1 khẩu phần (theo nhãn)',
      calories: calories,
      proteinG: protein,
      carbsG: carbs,
      fatG: fat,
      fiberG: fiber,
    );
  }

  static String? _extractServing(String text) {
    final m = RegExp(
      r'(?:serving\s*size|khẩu\s*phần|per\s*serving|mỗi\s*khẩu\s*phần)\s*[:\-]?\s*([^\n]{2,40})',
      caseSensitive: false,
    ).firstMatch(text);
    if (m != null) {
      return m.group(1)?.trim();
    }
    final per100 = RegExp(
      r'(?:per|trên|trong)\s*(100\s*(?:g|ml))',
      caseSensitive: false,
    ).firstMatch(text);
    if (per100 != null) {
      return 'Per ${per100.group(1)}';
    }
    return null;
  }

  static double? _extractCalories(String text) {
    final inlineKcal = RegExp(
      r'(\d{1,4}(?:\.\d+)?)\s*kcal',
      caseSensitive: false,
    ).firstMatch(text);
    if (inlineKcal != null) {
      return double.tryParse(inlineKcal.group(1)!);
    }

    final labeled = RegExp(
      r'(?:calories|energy|năng\s*lượng)\s*[:\-]?\s*(\d{1,5}(?:\.\d+)?)\s*(kcal|kj)?',
      caseSensitive: false,
    ).firstMatch(text);
    if (labeled != null) {
      final val = double.tryParse(labeled.group(1)!);
      if (val != null) {
        final unit = (labeled.group(2) ?? '').toLowerCase();
        if (unit == 'kj') {
          return double.parse((val / 4.184).toStringAsFixed(0));
        }
        return val;
      }
    }

    // Fallback: standalone kJ value -> kcal (1 kcal = 4.184 kJ).
    final kjMatch = RegExp(
      r'(\d{2,5}(?:\.\d+)?)\s*kj',
      caseSensitive: false,
    ).firstMatch(text);
    if (kjMatch != null) {
      final kj = double.tryParse(kjMatch.group(1)!);
      if (kj != null) return double.parse((kj / 4.184).toStringAsFixed(0));
    }
    return null;
  }

  static double? _extractMacro(String text, String pattern) {
    final m = RegExp(pattern, caseSensitive: false).firstMatch(text);
    if (m == null) return null;
    return double.tryParse(m.group(1)!);
  }
}
