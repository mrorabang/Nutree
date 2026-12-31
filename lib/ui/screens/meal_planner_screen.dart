import 'package:flutter/material.dart';

import '../../models/nutrition_models.dart';
import '../../state/app_controller.dart';
import '../theme/nutree_theme.dart';

class MealPlannerScreen extends StatefulWidget {
  const MealPlannerScreen({
    super.key,
    required this.controller,
    this.initialSubTab = 1,
  });

  final AppController controller;
  final int initialSubTab; // 0=Công thức, 1=Thực đơn, 2=Đi chợ, 3=Khám phá

  @override
  State<MealPlannerScreen> createState() => _MealPlannerScreenState();
}

class _MealPlannerScreenState extends State<MealPlannerScreen> {
  late int _subTab;
  late int _selectedDayOfWeek;
  bool _busy = false;
  final _shoppingCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _subTab = widget.initialSubTab;
    _selectedDayOfWeek = widget.controller.selectedDate.weekday;
  }

  @override
  void dispose() {
    _shoppingCtrl.dispose();
    super.dispose();
  }

  Future<void> _openImportRecipeSheet() async {
    final inputCtrl = TextEditingController();
    final ok = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: NutreeColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 22,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: NutreeColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Thêm món từ link hoặc mô tả',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: NutreeColors.forest,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'TikTok, YouTube Shorts, Instagram Reels, trang web hoặc tên món muốn làm',
              style: TextStyle(fontSize: 13, color: NutreeColors.inkMuted),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: inputCtrl,
                    decoration: const InputDecoration(
                      hintText: 'vd: https://tiktok.com/... hoặc Gà nướng mật ong',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: NutreeColors.forest,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(14),
                  ),
                  icon: const Icon(Icons.arrow_upward),
                  onPressed: () =>
                      Navigator.pop(ctx, inputCtrl.text.trim()),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Nutries đọc nguyên liệu và cách làm, tự tính calo & macros rồi lưu vào Công thức của tôi.',
              style: TextStyle(fontSize: 12, color: NutreeColors.inkMuted),
            ),
          ],
        ),
      ),
    );

    if (ok == null || ok.isEmpty) return;
    setState(() => _busy = true);
    try {
      final recipe = await widget.controller.ai.parseRecipeFromInput(
        profile: widget.controller.profile,
        input: ok,
      );
      await widget.controller.addRecipe(recipe);
      if (mounted) {
        setState(() {
          _busy = false;
          _subTab = 0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã thêm công thức "${recipe.title}"')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi nhập công thức: $e')),
        );
      }
    }
  }

  void _showRecipeDetail(RecipeItem r) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: NutreeColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      r.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: NutreeColors.forest,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              Text(
                '${r.prepMinutes} phút • ${r.calories.round()} kcal • P ${r.proteinG.round()}g • C ${r.carbsG.round()}g • F ${r.fatG.round()}g',
                style: const TextStyle(
                  fontSize: 13,
                  color: NutreeColors.inkSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Nguyên liệu',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ...r.ingredients.map(
                (i) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• ',
                          style: TextStyle(
                              color: NutreeColors.teal,
                              fontWeight: FontWeight.w700)),
                      Expanded(child: Text(i)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Cách làm',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ...List.generate(
                r.steps.length,
                (i) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('${i + 1}. ${r.steps[i]}'),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        for (final ing in r.ingredients) {
                          await widget.controller.addShoppingItem(ing);
                        }
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content:
                                    Text('Đã thêm nguyên liệu vào Đi chợ')),
                          );
                        }
                      },
                      icon: const Icon(Icons.shopping_cart_outlined),
                      label: const Text('Thêm đi chợ'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        await widget.controller.addMeal(
                          MealLog(
                            loggedAt: DateTime.now(),
                            mealType: MealType.inferFromTime(DateTime.now()),
                            name: r.title,
                            portionDesc: '1 phần (${r.prepMinutes} phút)',
                            calories: r.calories,
                            proteinG: r.proteinG,
                            carbsG: r.carbsG,
                            fatG: r.fatG,
                            fiberG: r.fiberG,
                            source: 'recipe',
                          ),
                        );
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Đã ghi "${r.title}"')),
                          );
                        }
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Ghi bữa'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const tabs = ['Công thức', 'Thực đơn', 'Đi chợ', 'Khám phá'];

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: NutreeColors.background,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Row(
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                        ),
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.chevron_left, size: 18),
                        label: const Text('Tổng quan'),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Thêm món từ link/AI',
                        icon: const Icon(Icons.add, size: 26),
                        onPressed: _openImportRecipeSheet,
                      ),
                    ],
                  ),
                ),

                // 4-tab pill matching recipe_import-vi-light.webp
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7E3DA),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: List.generate(tabs.length, (idx) {
                        final active = _subTab == idx;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _subTab = idx),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: active
                                    ? NutreeColors.forest
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                tabs[idx],
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      active ? Colors.white : NutreeColors.ink,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
                if (_busy)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: LinearProgressIndicator(color: NutreeColors.teal),
                  ),
                const SizedBox(height: 10),
                Expanded(
                  child: switch (_subTab) {
                    0 => _buildRecipesTab(),
                    1 => _buildWeeklyPlanTab(),
                    2 => _buildShoppingTab(),
                    _ => _buildExploreTab(),
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRecipesTab() {
    final list = widget.controller.recipes;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Công thức của tôi',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: NutreeColors.forest,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _openImportRecipeSheet,
              icon: const Icon(Icons.link, size: 18),
              label: const Text('Thêm từ link'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (list.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: nutreeCardDecoration(),
            child: const Column(
              children: [
                Icon(Icons.menu_book_outlined,
                    size: 40, color: NutreeColors.forest),
                SizedBox(height: 8),
                Text('Chưa có công thức nào'),
              ],
            ),
          )
        else
          ...list.map(
            (r) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: nutreeCardDecoration(radius: 22),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                onTap: () => _showRecipeDetail(r),
                title: Text(
                  r.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                subtitle: Text(
                  '${r.category} • ${r.prepMinutes} phút • ${r.calories.round()} kcal • P ${r.proteinG.round()}g',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: NutreeColors.inkMuted,
                  ),
                ),
                trailing: IconButton(
                  icon: Icon(
                    r.isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: r.isFavorite
                        ? NutreeColors.danger
                        : NutreeColors.inkMuted,
                  ),
                  onPressed: () =>
                      widget.controller.toggleRecipeFavorite(r),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildWeeklyPlanTab() {
    const dayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    final entries = widget.controller.mealPlans
        .where((e) => e.dayOfWeek == _selectedDayOfWeek)
        .toList();
    final dayKcal = entries.fold<double>(0, (s, e) => s + e.calories).round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Thực đơn tuần',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: NutreeColors.forest,
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                await widget.controller.regenerateWeeklyPlanFromRecipes();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Đã làm mới thực đơn tuần từ kho công thức')),
                  );
                }
              },
              icon: const Icon(Icons.refresh, size: 17),
              label: const Text('Tạo mới'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: List.generate(7, (idx) {
            final dow = idx + 1;
            final active = _selectedDayOfWeek == dow;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedDayOfWeek = dow),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: active ? NutreeColors.forest : NutreeColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: active ? NutreeColors.forest : NutreeColors.border,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    dayLabels[idx],
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : NutreeColors.ink,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 10),
        Text(
          'Tổng dự kiến ${dayLabels[_selectedDayOfWeek - 1]}: $dayKcal kcal (Mục tiêu ${widget.controller.profile.targetCalories} kcal)',
          style: const TextStyle(
            fontSize: 12.5,
            color: NutreeColors.inkSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        ...entries.map(
          (entry) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: nutreeCardDecoration(radius: 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bữa ${entry.mealType.label.toLowerCase()}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: NutreeColors.teal,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  entry.title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: NutreeColors.forest,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${entry.prepMinutes} phút, ${entry.calories.round()} kcal • P ${entry.proteinG.round()}g C ${entry.carbsG.round()}g F ${entry.fatG.round()}g',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: NutreeColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF6B8A7A),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                      ),
                      onPressed: () async {
                        await widget.controller.addMeal(
                          MealLog(
                            loggedAt: DateTime.now(),
                            mealType: entry.mealType,
                            name: entry.title,
                            portionDesc: '1 phần (Thực đơn)',
                            calories: entry.calories,
                            proteinG: entry.proteinG,
                            carbsG: entry.carbsG,
                            fatG: entry.fatG,
                            fiberG: entry.fiberG,
                            source: 'meal_plan',
                          ),
                        );
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text('Đã ghi "${entry.title}"')),
                          );
                        }
                      },
                      icon: const Icon(Icons.add, size: 17),
                      label: const Text('Ghi bữa'),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () =>
                          widget.controller.swapMealPlanSlot(entry),
                      child: const Text('Đổi món'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () async {
              await widget.controller.generateShoppingFromMealPlan();
              if (mounted) {
                setState(() => _subTab = 2);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Đã tổng hợp danh sách đi chợ từ thực đơn')),
                );
              }
            },
            icon: const Icon(Icons.shopping_bag_outlined),
            label: const Text('Tạo danh sách đi chợ cho cả tuần'),
          ),
        ),
      ],
    );
  }

  Widget _buildShoppingTab() {
    final items = widget.controller.shoppingItems;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Danh sách đi chợ',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: NutreeColors.forest,
                ),
              ),
            ),
            TextButton(
              onPressed: widget.controller.clearCheckedShopping,
              child: const Text('Xóa đã mua'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _shoppingCtrl,
                decoration: const InputDecoration(
                  hintText: 'Thêm nguyên liệu cần mua...',
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () {
                final v = _shoppingCtrl.text.trim();
                if (v.isEmpty) return;
                widget.controller.addShoppingItem(v);
                _shoppingCtrl.clear();
              },
              child: const Text('Thêm'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: nutreeCardDecoration(),
            child: Column(
              children: [
                const Text('Chưa có món cần mua.'),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: widget.controller.generateShoppingFromMealPlan,
                  child: const Text('Lấy nguyên liệu từ Thực đơn tuần'),
                ),
              ],
            ),
          )
        else
          ...items.map(
            (s) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: nutreeCardDecoration(radius: 18),
              child: CheckboxListTile(
                value: s.isChecked,
                activeColor: NutreeColors.teal,
                onChanged: (_) => widget.controller.toggleShoppingItem(s),
                title: Text(
                  s.name,
                  style: TextStyle(
                    fontSize: 14,
                    decoration:
                        s.isChecked ? TextDecoration.lineThrough : null,
                    color: s.isChecked
                        ? NutreeColors.inkMuted
                        : NutreeColors.ink,
                  ),
                ),
                subtitle: Text(
                  s.category,
                  style: const TextStyle(fontSize: 11.5),
                ),
                secondary: IconButton(
                  icon: const Icon(Icons.delete_outline, size: 19),
                  onPressed: s.id == null
                      ? null
                      : () => widget.controller.deleteShoppingItem(s.id!),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildExploreTab() {
    final recipes = widget.controller.recipes;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        const Text(
          'Khám phá món cân đối',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: NutreeColors.forest,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Chạm vào món để xem công thức hoặc đặt vào Thực đơn tuần',
          style: TextStyle(fontSize: 12.5, color: NutreeColors.inkMuted),
        ),
        const SizedBox(height: 12),
        ...recipes.map(
          (r) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: nutreeCardDecoration(radius: 20),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: NutreeColors.tealSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.restaurant, color: NutreeColors.teal),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _showRecipeDetail(r),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${r.calories.round()} kcal • P ${r.proteinG.round()}g • ${r.prepMinutes} phút',
                          style: const TextStyle(
                            fontSize: 12,
                            color: NutreeColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Đưa vào bữa trưa hôm nay',
                  icon: const Icon(Icons.calendar_today_outlined,
                      color: NutreeColors.forest),
                  onPressed: () async {
                    await widget.controller.setMealPlanSlot(
                      _selectedDayOfWeek,
                      MealType.inferFromTime(DateTime.now()),
                      r,
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content:
                                Text('Đã xếp "${r.title}" vào thực đơn')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
