import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../models/nutrition_models.dart';
import '../../services/scanner_service.dart';
import '../../state/app_controller.dart';
import '../theme/nutree_theme.dart';
import '../widgets/meal_review_sheet.dart';
import 'menu_scan_sheet.dart';

class ScanHubScreen extends StatefulWidget {
  const ScanHubScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ScanHubScreen> createState() => ScanHubScreenState();
}

class ScanHubScreenState extends State<ScanHubScreen> {
  final _picker = ImagePicker();
  final _scanner = ScannerService();
  final _textCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();

  bool _busy = false;
  String _busyText = '';

  @override
  void dispose() {
    _textCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> triggerPhotoCapture(
    ImageSource source, {
    MealType? initialMealType,
  }) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 88,
      );
      if (picked == null) return;

      setState(() {
        _busy = true;
        _busyText = 'Nutries AI đang phân tích món ăn...';
      });

      final bytes = await picked.readAsBytes();
      final savedPath = await _persistMealImage(picked.path);
      final analysis = await widget.controller.ai.analyzeMealPhoto(
        profile: widget.controller.profile,
        rawImageBytes: bytes,
      );

      if (!mounted) return;
      setState(() => _busy = false);

      final meal = await showMealReviewSheet(
        context,
        analysis: analysis,
        source: '${widget.controller.profile.aiMode.name}_photo',
        targetDate: widget.controller.selectedDate,
        initialMealType: initialMealType,
        imagePath: savedPath,
      );
      if (meal != null) {
        await widget.controller.addMeal(meal);
        if (mounted) {
          _showSnack('Đã ghi "${meal.name}" (${meal.calories.round()} kcal)');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _showError('Lỗi chụp AI: $e');
      }
    }
  }

  Future<String> _persistMealImage(String tempPath) async {
    final dir = await getApplicationDocumentsDirectory();
    final mealsDir = Directory(p.join(dir.path, 'meal_images'));
    if (!await mealsDir.exists()) {
      await mealsDir.create(recursive: true);
    }
    final dest = p.join(
      mealsDir.path,
      'meal_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await File(tempPath).copy(dest);
    return dest;
  }

  Future<void> analyzeTextMeal(String txt, {MealType? initialMealType}) async {
    final trimmed = txt.trim();
    if (trimmed.isEmpty) return;

    setState(() {
      _busy = true;
      _busyText = 'Nutries AI đang tính calo & macros...';
    });

    try {
      final analysis = await widget.controller.ai.parseMealText(
        profile: widget.controller.profile,
        description: trimmed,
      );
      if (!mounted) return;
      setState(() => _busy = false);

      final meal = await showMealReviewSheet(
        context,
        analysis: analysis,
        source: '${widget.controller.profile.aiMode.name}_text',
        targetDate: widget.controller.selectedDate,
        initialMealType: initialMealType,
      );
      if (meal != null) {
        await widget.controller.addMeal(meal);
        _textCtrl.clear();
        if (mounted) {
          _showSnack('Đã ghi "${meal.name}"');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _showError('Lỗi phân tích: $e');
      }
    }
  }

  Future<void> triggerBarcodeScan({MealType? initialMealType}) async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const _BarcodeScannerPage()),
    );
    if (code == null || code.trim().isEmpty) return;

    setState(() {
      _busy = true;
      _busyText = 'Đang tra mã vạch $code...';
    });
    try {
      final allowOnline = widget.controller.profile.allowOnlineFoodLookup &&
          !widget.controller.profile.isOfflineMode;
      final item = await _scanner.lookupBarcode(
        code,
        allowOnline: allowOnline,
      );
      if (!mounted) return;
      setState(() => _busy = false);

      if (item == null) {
        _showError('Không thấy mã $code trên OpenFoodFacts. Thử chụp nhãn OCR nhé.');
        return;
      }

      final analysis = AiMealAnalysis(
        dishName: item.name,
        portionDesc: item.servingDesc,
        calories: item.calories,
        proteinG: item.proteinG,
        carbsG: item.carbsG,
        fatG: item.fatG,
        fiberG: item.fiberG,
        items: const [],
        confidence: 1.0,
        notes: 'Barcode: ${item.barcode}',
      );
      final meal = await showMealReviewSheet(
        context,
        analysis: analysis,
        source: 'barcode',
        targetDate: widget.controller.selectedDate,
        initialMealType: initialMealType,
      );
      if (meal != null) {
        await widget.controller.addMeal(meal);
        if (mounted) _showSnack('Đã ghi "${meal.name}"');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _showError('Lỗi tra barcode: $e');
      }
    }
  }

  Future<void> triggerLabelOcr(
    ImageSource source, {
    MealType? initialMealType,
  }) async {
    try {
      final picked = await _picker.pickImage(source: source, maxWidth: 1600);
      if (picked == null) return;

      setState(() {
        _busy = true;
        _busyText = 'MLKit OCR đang đọc nhãn dinh dưỡng...';
      });
      final res = await _scanner.scanNutritionLabel(picked.path);
      if (!mounted) return;
      setState(() => _busy = false);

      final parsed = res.parsed;
      final analysis = AiMealAnalysis(
        dishName: 'Thực phẩm đóng gói',
        portionDesc: parsed.servingDesc,
        calories: parsed.calories ?? 0,
        proteinG: parsed.proteinG ?? 0,
        carbsG: parsed.carbsG ?? 0,
        fatG: parsed.fatG ?? 0,
        fiberG: parsed.fiberG ?? 0,
        items: const [],
        confidence: parsed.hasAnyMacro ? 0.85 : 0.3,
        notes: parsed.hasAnyMacro
            ? 'Đọc tự động bằng MLKit OCR trên máy.'
            : 'OCR đọc chưa đủ số, bạn điền tay lại bên dưới nhé.',
      );
      final meal = await showMealReviewSheet(
        context,
        analysis: analysis,
        source: 'ocr_label',
        targetDate: widget.controller.selectedDate,
        initialMealType: initialMealType,
      );
      if (meal != null) {
        await widget.controller.addMeal(meal);
        if (mounted) _showSnack('Đã ghi "${meal.name}"');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _showError('Lỗi OCR nhãn: $e');
      }
    }
  }

  Future<void> _logFoodItem(FoodItem item) async {
    final analysis = AiMealAnalysis(
      dishName: item.name,
      portionDesc: item.servingDesc,
      calories: item.calories,
      proteinG: item.proteinG,
      carbsG: item.carbsG,
      fatG: item.fatG,
      fiberG: item.fiberG,
      items: const [],
      confidence: 1.0,
      notes: 'Từ kho thực phẩm offline (${item.category})',
    );
    final meal = await showMealReviewSheet(
      context,
      analysis: analysis,
      source: 'food_db',
      targetDate: widget.controller.selectedDate,
    );
    if (meal != null) {
      await widget.controller.addMeal(meal);
      if (mounted) _showSnack('Đã ghi "${meal.name}"');
    }
  }

  Future<void> _openCreateFoodDialog() async {
    final nameCtrl = TextEditingController();
    final portionCtrl = TextEditingController(text: '1 phần');
    final calCtrl = TextEditingController();
    final pCtrl = TextEditingController(text: '0');
    final cCtrl = TextEditingController(text: '0');
    final fCtrl = TextEditingController(text: '0');

    final created = await showDialog<FoodItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thêm món vào kho local'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Tên món'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: portionCtrl,
                decoration: const InputDecoration(labelText: 'Khẩu phần'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: calCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Calories (kcal)'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: pCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Đạm'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: cCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Carb'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: fCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Béo'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              Navigator.pop(
                ctx,
                FoodItem(
                  name: nameCtrl.text.trim(),
                  category: 'Tự tạo',
                  servingDesc: portionCtrl.text.trim(),
                  calories: double.tryParse(calCtrl.text) ?? 0,
                  proteinG: double.tryParse(pCtrl.text) ?? 0,
                  carbsG: double.tryParse(cCtrl.text) ?? 0,
                  fatG: double.tryParse(fCtrl.text) ?? 0,
                  source: 'user_custom',
                ),
              );
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );

    if (created != null) {
      await widget.controller.addCustomFood(created);
      if (mounted) _showSnack('Đã thêm "${created.name}" vào kho offline');
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: NutreeColors.danger),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 145),
            children: [
              const Text(
                'Quét & Kho món',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: NutreeColors.forest,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: nutreeCardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Quét thông minh (0đ)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () =>
                                triggerPhotoCapture(ImageSource.camera),
                            icon: const Icon(Icons.photo_camera_outlined, size: 18),
                            label: const Text('Chụp AI'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              backgroundColor: NutreeColors.surfaceMuted,
                              foregroundColor: NutreeColors.ink,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                            ),
                            onPressed: () =>
                                triggerPhotoCapture(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined, size: 18),
                            label: const Text('Chọn ảnh'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => triggerBarcodeScan(),
                            icon: const Icon(Icons.qr_code_scanner, size: 18),
                            label: const Text('Mã vạch'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => triggerLabelOcr(ImageSource.camera),
                            icon: const Icon(Icons.document_scanner_outlined, size: 18),
                            label: const Text('OCR Nhãn'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            showMenuScanModal(context, widget.controller),
                        icon: const Icon(Icons.restaurant_menu, size: 18),
                        label: const Text('Quét thực đơn quán ăn'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _textCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Gõ món: 1 tô phở bò tái + cà phê sữa...',
                              isDense: true,
                            ),
                            onSubmitted: (v) => analyzeTextMeal(v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: NutreeColors.forest,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.auto_awesome, size: 18),
                          onPressed: () => analyzeTextMeal(_textCtrl.text),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (widget.controller.favoriteMeals.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Món yêu thích',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: widget.controller.favoriteMeals.take(8).map((m) {
                    return ActionChip(
                      backgroundColor: NutreeColors.card,
                      side: const BorderSide(color: NutreeColors.border),
                      shape: const StadiumBorder(),
                      avatar: const Icon(Icons.star, size: 16, color: Colors.amber),
                      label: Text('${m.name} (${m.calories.round()} kcal)'),
                      onPressed: () => widget.controller.addMeal(
                        m.copyWith(
                          id: null,
                          loggedAt: DateTime.now(),
                          source: 'favorite',
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Kho thực phẩm Offline',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  TextButton.icon(
                    onPressed: _openCreateFoodDialog,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Tạo món'),
                  ),
                ],
              ),
              TextField(
                controller: _searchCtrl,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Tìm phở, cơm tấm, ức gà, trứng...',
                  isDense: true,
                ),
                onChanged: widget.controller.searchFoods,
              ),
              const SizedBox(height: 10),
              ...widget.controller.foods.map(
                (f) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: nutreeCardDecoration(radius: 18),
                  child: ListTile(
                    title: Text(
                      f.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: Text(
                      '${f.servingDesc} • P ${f.proteinG.round()}g • C ${f.carbsG.round()}g • F ${f.fatG.round()}g',
                      style: const TextStyle(
                          fontSize: 12, color: NutreeColors.inkMuted),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: NutreeColors.tealSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${f.calories.round()} kcal',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: NutreeColors.teal,
                        ),
                      ),
                    ),
                    onTap: () => _logFoodItem(f),
                  ),
                ),
              ),
            ],
          ),
          if (_busy)
            Container(
              color: const Color(0x66000000),
              child: Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 32),
                  padding: const EdgeInsets.all(24),
                  decoration: nutreeCardDecoration(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: NutreeColors.teal),
                      const SizedBox(height: 14),
                      Text(
                        _busyText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BarcodeScannerPage extends StatefulWidget {
  const _BarcodeScannerPage();

  @override
  State<_BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<_BarcodeScannerPage> {
  bool _popped = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quét mã vạch sản phẩm')),
      body: MobileScanner(
        onDetect: (capture) {
          if (_popped) return;
          for (final barcode in capture.barcodes) {
            final raw = barcode.rawValue;
            if (raw != null && raw.isNotEmpty) {
              _popped = true;
              Navigator.of(context).pop(raw);
              break;
            }
          }
        },
      ),
    );
  }
}
