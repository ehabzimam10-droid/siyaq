import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/widgets/floating_app_bar.dart';
import '../../../core/widgets/floating_bottom_bar.dart';
import '../../../core/widgets/fluid_background.dart';
import '../../../core/widgets/fluid_theme_transition.dart';
import '../../../core/widgets/liquid_orb_fab.dart';
import '../../../core/services/app_update_service.dart';
import '../../auth/services/cloud_sync_service.dart';
import '../../dashboard/screens/dashboard_screen.dart';
import '../../calendar/screens/calendar_screen.dart';
import '../../assistant/screens/assistant_screen.dart';
import '../../settings/screens/settings_screen.dart';
import '../../settings/providers/settings_provider.dart';
import '../../dashboard/providers/schedule_provider.dart';
import '../../dashboard/widgets/task_addition_sheet.dart';
import '../../tours/tour_controller.dart';
import '../../tours/tour_models.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final int initialIndex;
  const HomeScreen({super.key, this.initialIndex = 0});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late int _currentIndex;
  final ValueNotifier<Offset?> _fabPositionNotifier = ValueNotifier<Offset?>(null);
  final ValueNotifier<bool> _isFabDraggingNotifier = ValueNotifier<bool>(false);
  Offset? _dragStartPointerGlobal;
  Offset? _dragStartFabPos;
  double _fabDragDistance = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _restoreActiveTab();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await AppUpdateService.checkForUpdate(context);
      if (!mounted) return;
      final settings = ref.read(settingsProvider);
      await TourController.checkStartupExperiences(
        context,
        getCurrentTab: () => _currentIndex,
        onSelectTab: _onTabChanged,
        autoShowWhatsNew: settings.autoShowWhatsNew,
        onTourStateChanged: () {
          if (mounted) {
            ref.read(cloudSyncProvider.notifier).pushNow();
          }
        },
      );
    });
  }

  // فتح ورقة إضافة المهمة
  void _openTaskSheet(BuildContext context, DateTime date) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return TaskAdditionSheet(
          initialDate: date,
          allowedTaskType: 'single_date',
        );
      },
    );
  }

  // استعادة التبويب النشط بعد إعادة تحميل أو تحديث الصفحة
  Future<void> _restoreActiveTab() async {
    try {
      final uri = Uri.base;
      if (uri.hasFragment && uri.fragment.isNotEmpty) {
        final fragment = uri.fragment.toLowerCase();
        if (fragment.contains('calendar') || fragment.contains('تقويم')) {
          if (mounted) setState(() => _currentIndex = 1);
          return;
        } else if (fragment.contains('assistant') || fragment.contains('ai') || fragment.contains('مساعد')) {
          if (mounted) setState(() => _currentIndex = 2);
          return;
        } else if (fragment.contains('settings') || fragment.contains('إعدادات')) {
          if (mounted) setState(() => _currentIndex = 3);
          return;
        } else if (fragment.contains('home') || fragment.contains('dashboard') || fragment.contains('رئيسية')) {
          if (mounted) setState(() => _currentIndex = 0);
          return;
        }
      }

      final prefs = await SharedPreferences.getInstance();
      final savedTab = prefs.getInt('meeqaf_active_tab_index');
      if (savedTab != null && savedTab >= 0 && savedTab <= 3 && mounted) {
        setState(() {
          _currentIndex = savedTab;
        });
      }
    } catch (_) {}
  }

  void _onTabChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
    SharedPreferences.getInstance().then((prefs) {
      prefs.setInt('meeqaf_active_tab_index', index);
    });
  }
  
  // وحدات التحكم بالتمرير لكل شاشة لتعديل الشريط العلوي ديناميكياً
  final List<ScrollController> _scrollControllers = [
    ScrollController(), // Dashboard
    ScrollController(), // Calendar
    ScrollController(), // Assistant
    ScrollController(), // Settings
  ];

  @override
  void dispose() {
    _fabPositionNotifier.dispose();
    _isFabDraggingNotifier.dispose();
    for (var controller in _scrollControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _buildActiveScreen({required bool isKeyboardOpen}) {
    switch (_currentIndex) {
      case 0:
        return DashboardScreen(scrollController: _scrollControllers[0]);
      case 1:
        return CalendarScreen(scrollController: _scrollControllers[1]);
      case 2:
        return AssistantScreen(
          scrollController: _scrollControllers[2],
          isKeyboardOpen: isKeyboardOpen,
        );
      case 3:
        return SettingsScreen(
          scrollController: _scrollControllers[3],
          getCurrentTab: () => _currentIndex,
          onSelectTab: _onTabChanged,
        );
      default:
        return DashboardScreen(scrollController: _scrollControllers[0]);
    }
  }

  Widget _buildAppBarTitle(BuildContext context) {
    final l10n = context.l10n;
    switch (_currentIndex) {
      case 0:
        return Text(
          l10n.appBarDaily,
          style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
        );
      case 1:
        return Text(
          l10n.appBarCalendar,
          style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
        );
      case 2:
        return Text(
          l10n.appBarAssistant,
          style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
        );
      case 3:
        return Text(
          l10n.appBarSettings,
          style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
        );
      default:
        return Text(l10n.appBarDefault);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedDate = ref.watch(selectedDateProvider);
    
    final currentThemeMode = switch (settings.themeMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 50;

    return FluidThemeTransition(
      themeMode: currentThemeMode,
      child: FluidBackground(
        isDark: isDark,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: !isKeyboardOpen,
          body: LayoutBuilder(
            builder: (context, constraints) {
              final screenWidth = constraints.maxWidth;
              final screenHeight = constraints.maxHeight;
              const fabSize = 58.0;

              // حدود الأمان: تمنع الخروج عن الشاشة أو الدخول تحت الشريط العلوي أو السفلي
              final minX = 16.0;
              final maxX = math.max(minX, screenWidth - fabSize - 16.0);
              final minY = 80.0; // أسفل الشريط العلوي
              final maxY = math.max(minY, screenHeight - 95.0 - fabSize); // أعلى الشريط السفلي

              // الموضع المبدئي: أسفل يمين الشاشة (فوق الشريط السفلي)
              final defaultPos = Offset(maxX - 8.0, maxY - 8.0);

              return Stack(
                children: [
                  _buildActiveScreen(isKeyboardOpen: isKeyboardOpen),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: FloatingAppBar(
                      title: _buildAppBarTitle(context),
                      scrollController: _scrollControllers[_currentIndex],
                    ),
                  ),
                  // الزر العائم السائل: يظهر فقط في صفحة التقويم مع تتبع فوري 1:1 بدون إعادة بناء الشاشة
                  if (_currentIndex == 1)
                    ValueListenableBuilder<Offset?>(
                      valueListenable: _fabPositionNotifier,
                      builder: (context, rawPos, _) {
                        final curX = (rawPos?.dx ?? defaultPos.dx).clamp(minX, maxX);
                        final curY = (rawPos?.dy ?? defaultPos.dy).clamp(minY, maxY);
                        final currentPos = Offset(curX, curY);

                        return Positioned(
                          left: currentPos.dx,
                          top: currentPos.dy,
                          child: ValueListenableBuilder<bool>(
                            valueListenable: _isFabDraggingNotifier,
                            builder: (context, isDragging, _) {
                              return TourTarget(
                                id: TourTargetId.calendarFab,
                                child: LiquidDraggableFab(
                                key: const PageStorageKey('liquid_fab'),
                                initialDate: selectedDate,
                                fabSize: fabSize,
                                isDragging: isDragging,
                                onPanStart: (details) {
                                  _fabDragDistance = 0;
                                  final raw = _fabPositionNotifier.value ?? defaultPos;
                                  final startPos = Offset(
                                    raw.dx.clamp(minX, maxX),
                                    raw.dy.clamp(minY, maxY),
                                  );
                                  _dragStartPointerGlobal = details.globalPosition;
                                  _dragStartFabPos = startPos;
                                  _fabPositionNotifier.value = startPos;
                                  _isFabDraggingNotifier.value = true;
                                },
                                onPanUpdate: (details) {
                                  _fabDragDistance += details.delta.distance;
                                  final startGlobal = _dragStartPointerGlobal;
                                  final startFab = _dragStartFabPos;
                                  final Offset targetPos;
                                  if (startGlobal != null && startFab != null) {
                                    final totalDelta = details.globalPosition - startGlobal;
                                    targetPos = startFab + totalDelta;
                                  } else {
                                    final livePos = _fabPositionNotifier.value ?? defaultPos;
                                    targetPos = livePos + details.delta;
                                  }
                                  final nextX = targetPos.dx.clamp(minX, maxX);
                                  final nextY = targetPos.dy.clamp(minY, maxY);
                                  _fabPositionNotifier.value = Offset(nextX, nextY);
                                },
                                onPanEnd: (_) {
                                  final wasDragging = _isFabDraggingNotifier.value;
                                  _isFabDraggingNotifier.value = false;
                                  _dragStartPointerGlobal = null;
                                  _dragStartFabPos = null;
                                  if (wasDragging && _fabDragDistance < 8) {
                                    _openTaskSheet(context, selectedDate);
                                  }
                                },
                                onPanCancel: () {
                                  _isFabDraggingNotifier.value = false;
                                  _dragStartPointerGlobal = null;
                                  _dragStartFabPos = null;
                                },
                                onTap: () {
                                  _openTaskSheet(context, selectedDate);
                                },
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                ],
              );
            },
          ),
          bottomNavigationBar: isKeyboardOpen
              ? null
              : FloatingBottomBar(
                  selectedIndex: _currentIndex,
            items: [
              FloatingBottomBarItem(
                icon: Icons.grid_view_rounded,
                label: context.l10n.navDashboard,
                tourTargetId: TourTargetId.bottomNavDashboard,
              ),
              FloatingBottomBarItem(
                icon: Icons.calendar_month_rounded,
                label: context.l10n.navCalendar,
                tourTargetId: TourTargetId.bottomNavCalendar,
              ),
              FloatingBottomBarItem(
                icon: Icons.assistant_rounded,
                label: context.l10n.navAssistant,
                tourTargetId: TourTargetId.bottomNavAssistant,
              ),
              FloatingBottomBarItem(
                icon: Icons.settings_rounded,
                label: context.l10n.navSettings,
                tourTargetId: TourTargetId.bottomNavSettings,
              ),
            ],
            onTap: _onTabChanged,
          ),
        ),
      ),
    );
  }
}
