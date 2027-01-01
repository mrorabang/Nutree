import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'models/nutrition_models.dart';
import 'state/app_controller.dart';
import 'ui/screens/coach_screen.dart';
import 'ui/screens/fitness_screen.dart';
import 'ui/screens/menu_scan_sheet.dart';
import 'ui/screens/progress_settings_screen.dart';
import 'ui/screens/scan_hub_screen.dart';
import 'ui/screens/today_screen.dart';
import 'ui/theme/nutree_theme.dart';
import 'ui/widgets/hydration_sheet.dart';
import 'ui/widgets/quick_log_sheet.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NutriesApp());
}

class NutriesApp extends StatefulWidget {
  const NutriesApp({super.key});

  @override
  State<NutriesApp> createState() => _NutriesAppState();
}

class _NutriesAppState extends State<NutriesApp> {
  final AppController _controller = AppController();

  @override
  void initState() {
    super.initState();
    _controller.init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nutries',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      theme: NutreeTheme.build(),
      home: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (_controller.isLoading) {
            return const Scaffold(
              backgroundColor: NutreeColors.background,
              body: Center(
                child: CircularProgressIndicator(color: NutreeColors.teal),
              ),
            );
          }
          return _HomeShell(controller: _controller);
        },
      ),
    );
  }
}

class _HomeShell extends StatefulWidget {
  const _HomeShell({required this.controller});
  final AppController controller;

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _tabIndex = 0;
  final _scanKey = GlobalKey<ScanHubScreenState>();

  Future<void> _openScanHub([VoidCallback? afterOpen]) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _ScanHubRoute(
          scanKey: _scanKey,
          controller: widget.controller,
          afterOpen: afterOpen,
        ),
      ),
    );
  }

  void _openQuickLog([MealType? slot]) {
    showQuickLogOverlay(
      context,
      initialMealType: slot ?? MealType.inferFromTime(DateTime.now()),
      recentMeals: widget.controller.meals,
      onSubmitText: (txt, mealType) async {
        await _openScanHub(() {
          _scanKey.currentState
              ?.analyzeTextMeal(txt, initialMealType: mealType);
        });
      },
      onRelogMeal: (meal, mealType) async {
        await widget.controller.addMeal(
          meal.copyWith(
            id: null,
            loggedAt: DateTime.now(),
            mealType: mealType,
            source: 'quick_relog',
          ),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Đã ghi lại "${meal.name}"')),
          );
        }
      },
      onSelectAction: (action, mealType) async {
        switch (action) {
          case QuickLogAction.aiPhotoCamera:
            await _openScanHub(() {
              _scanKey.currentState?.triggerPhotoCapture(
                ImageSource.camera,
                initialMealType: mealType,
              );
            });
          case QuickLogAction.aiPhotoGallery:
            await _openScanHub(() {
              _scanKey.currentState?.triggerPhotoCapture(
                ImageSource.gallery,
                initialMealType: mealType,
              );
            });
          case QuickLogAction.menuPhoto:
            await showMenuScanModal(
              context,
              widget.controller,
              initialMealType: mealType,
            );
          case QuickLogAction.barcode:
            await _openScanHub(() {
              _scanKey.currentState
                  ?.triggerBarcodeScan(initialMealType: mealType);
            });
          case QuickLogAction.ocrLabel:
            await _openScanHub(() {
              _scanKey.currentState?.triggerLabelOcr(
                ImageSource.camera,
                initialMealType: mealType,
              );
            });
          case QuickLogAction.searchDb:
            await _openScanHub();
          case QuickLogAction.water:
            await showHydrationModal(context, widget.controller);
          case QuickLogAction.workout:
            await FitnessScreen.showAddWorkoutDialog(
                context, widget.controller);
          case QuickLogAction.sleep:
            await FitnessScreen.showAddSleepDialog(
                context, widget.controller);
          case QuickLogAction.askCoach:
            await showCoachModal(context, widget.controller);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      TodayScreen(
        controller: widget.controller,
        onQuickPhotoScan: () => _openScanHub(() {
          _scanKey.currentState?.triggerPhotoCapture(ImageSource.camera);
        }),
        onOpenScanTab: () => _openScanHub(),
        onOpenSettingsTab: () => setState(() => _tabIndex = 3),
        onAddForMealType: (slot) => _openQuickLog(slot),
        onOpenWorkoutDialog: () =>
            FitnessScreen.showAddWorkoutDialog(context, widget.controller),
      ),
      FitnessScreen(controller: widget.controller),
      TrendsScreen(controller: widget.controller),
      ProfileSettingsScreen(controller: widget.controller),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _tabIndex, children: pages),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Floating "Hỏi Nutries" pill matching Nutree's floating Coach pill
              GestureDetector(
                onTap: () => showCoachModal(context, widget.controller),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 9),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.90),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                            color: NutreeColors.border, width: 0.9),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x182D2926),
                            blurRadius: 14,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/images/common/notification-avatar.png',
                            height: 18,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.eco,
                              size: 18,
                              color: NutreeColors.teal,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Hỏi Nutries',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: NutreeColors.ink,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Icon(Icons.mic_none,
                              size: 18, color: NutreeColors.inkMuted),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Floating Pill Tab Bar (4 tabs matching original app) + '+' FAB
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                        child: Container(
                          height: 62,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.93),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                                color: NutreeColors.border, width: 0.9),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x1A2D2926),
                                blurRadius: 16,
                                offset: Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              _navItem(0, Icons.apple, 'Tổng quan'),
                              _navItem(1, Icons.fitness_center, 'Thể chất'),
                              _navItem(2, Icons.bar_chart_rounded, 'Xu hướng'),
                              _navItem(3, Icons.person, 'Tôi'),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => _openQuickLog(),
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: const BoxDecoration(
                        color: NutreeColors.forestDark,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x28173D2F),
                            blurRadius: 14,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child:
                          const Icon(Icons.add, color: Colors.white, size: 28),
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

  Widget _navItem(int index, IconData icon, String label) {
    final active = _tabIndex == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _tabIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFEBE8E0) : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 21,
                color: active ? NutreeColors.teal : NutreeColors.ink,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? NutreeColors.teal : NutreeColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanHubRoute extends StatefulWidget {
  const _ScanHubRoute({
    required this.scanKey,
    required this.controller,
    this.afterOpen,
  });

  final GlobalKey<ScanHubScreenState> scanKey;
  final AppController controller;
  final VoidCallback? afterOpen;

  @override
  State<_ScanHubRoute> createState() => _ScanHubRouteState();
}

class _ScanHubRouteState extends State<_ScanHubRoute> {
  @override
  void initState() {
    super.initState();
    final cb = widget.afterOpen;
    if (cb != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) cb();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NutreeColors.background,
      appBar: AppBar(title: const Text('Quét & Kho món')),
      body: ScanHubScreen(key: widget.scanKey, controller: widget.controller),
    );
  }
}
