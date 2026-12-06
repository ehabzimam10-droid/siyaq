import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/localization/l10n_ext.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/solarium_glass_container.dart';
import '../dashboard/widgets/task_addition_sheet.dart';
import 'app_release_registry.dart';
import 'tour_models.dart';

class TourController {
  static const String onboardingSeenKey = 'tour_onboarding_seen';
  static const String lastSeenVersionKey = 'last_seen_app_version';
  static const String completedToursKey = 'tour_completed_versions';

  static OverlayEntry? _activeOverlay;
  static bool _isRunning = false;
  static final List<Timer> _settleTimers = <Timer>[];

  static bool get isRunning => _isRunning;

  /// Storage keys written only by user actions in pre-tour builds (<= 1.0.2).
  /// Their presence means the app was upgraded, not freshly installed.
  static const List<String> legacyInstallKeys = [
    'siyaq_tasks_v2',
    'siyaq_templates_v2',
    'meeqaf_active_tab_index',
    'selected_user_avatar_idx',
    'setting_gemini_key',
    'setting_openai_key',
    'setting_api_keys_map',
    'setting_active_ai_provider',
    'setting_provider_models',
    'setting_custom_endpoints',
    'setting_prayer_configs',
    'setting_ramadan_mode',
    'setting_theme_mode',
    'setting_calc_method',
    'setting_confirm_delete_tasks',
  ];

  /// Last release shipped before the tour system existed.
  static const String legacyBaselineVersion = '1.0.2';

  /// Returns true when prefs show an upgrade from a pre-tour build.
  static bool isLegacyUpgrade(SharedPreferences prefs) {
    if (prefs.getBool(onboardingSeenKey) != null) return false;
    if (prefs.getString(lastSeenVersionKey) != null) return false;
    return legacyInstallKeys.any(prefs.containsKey);
  }

  static void _cancelSettleTimers() {
    for (final timer in _settleTimers) {
      timer.cancel();
    }
    _settleTimers.clear();
  }

  static void cancelActiveTour() {
    _cancelSettleTimers();
    try {
      _activeOverlay?.remove();
    } catch (_) {}
    _activeOverlay = null;
    _isRunning = false;
  }

  /// Coordinates first-run Welcome Tour or post-update What's New dialog cleanly
  /// at app launch without overlapping OTA dialogs.
  static Future<void> checkStartupExperiences(
    BuildContext context, {
    required int Function() getCurrentTab,
    required void Function(int tabIndex) onSelectTab,
    required bool autoShowWhatsNew,
    VoidCallback? onTourStateChanged,
  }) async {
    if (!context.mounted || _isRunning) return;

    final prefs = await SharedPreferences.getInstance();

    // Upgrade from a pre-tour build: skip the welcome tour and show What's New.
    if (isLegacyUpgrade(prefs)) {
      await prefs.setBool(onboardingSeenKey, true);
      await prefs.setString(lastSeenVersionKey, legacyBaselineVersion);
    }

    final onboardingSeen = prefs.getBool(onboardingSeenKey) ?? false;
    final lastSeenVersion = prefs.getString(lastSeenVersionKey);

    if (!onboardingSeen) {
      await prefs.setString(lastSeenVersionKey, AppReleaseRegistry.currentVersion);
      if (!context.mounted) return;
      final start = await _showWelcomeModal(context);
      await prefs.setBool(onboardingSeenKey, true);
      onTourStateChanged?.call();
      if (start == true && context.mounted) {
        await startOnboardingTour(
          context,
          getCurrentTab: getCurrentTab,
          onSelectTab: onSelectTab,
          onComplete: onTourStateChanged,
        );
      }
      return;
    }

    final shouldShowWhatsNew = lastSeenVersion == null ||
        lastSeenVersion.trim().isEmpty ||
        AppReleaseRegistry.compareSemVer(
              AppReleaseRegistry.currentVersion,
              lastSeenVersion,
            ) >
            0;

    if (shouldShowWhatsNew) {
      final missed = AppReleaseRegistry.missedReleasesChronological(lastSeenVersion);
      await prefs.setString(lastSeenVersionKey, AppReleaseRegistry.currentVersion);
      onTourStateChanged?.call();

      final releasesToShow = missed.isNotEmpty
          ? missed
          : [AppReleaseRegistry.releasesChronological.last];

      if (autoShowWhatsNew && context.mounted) {
        final takeTour = await _showWhatsNewModal(context, releasesToShow);
        if (takeTour == true && context.mounted) {
          final stitched = [
            for (final r in releasesToShow) ...r.tourSteps,
          ];
          if (stitched.isNotEmpty) {
            await startStepsTour(
              context,
              steps: stitched,
              fallbackLabelAr: 'تحديث v${AppReleaseRegistry.currentVersion}',
              fallbackLabelEn: 'Update v${AppReleaseRegistry.currentVersion}',
              getCurrentTab: getCurrentTab,
              onSelectTab: onSelectTab,
              onComplete: onTourStateChanged,
            );
          }
        }
      }
    }
  }

  static Future<bool?> _showWelcomeModal(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final l10n = ctx.l10n;
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: SolariumGlassContainer(
            borderRadius: 28,
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (isDark
                              ? SiyaqColors.accentGold
                              : const Color(0xFFD97706))
                          .withOpacity(0.18),
                      border: Border.all(
                        color: SiyaqColors.accentGold.withOpacity(0.55),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      Icons.explore_rounded,
                      color: isDark
                          ? SiyaqColors.accentGold
                          : const Color(0xFFB45309),
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.welcomeModalTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.welcomeModalBody,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.55,
                      color: isDark ? Colors.white70 : const Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: Text(
                            l10n.welcomeSkipBtn,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDark
                                ? SiyaqColors.accentGold
                                : const Color(0xFFD97706),
                            foregroundColor: isDark
                                ? const Color(0xFF0F172A)
                                : Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            l10n.welcomeStartTourBtn,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static Future<bool?> _showWhatsNewModal(
    BuildContext context,
    List<AppReleaseEntry> chronologicalReleases,
  ) {
    final hasAnyTour = chronologicalReleases.any((r) => r.hasTour);
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final l10n = ctx.l10n;
        final isAr = ctx.isArabic;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: SolariumGlassContainer(
            borderRadius: 28,
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (isDark
                              ? SiyaqColors.accentGold
                              : const Color(0xFFD97706))
                          .withOpacity(0.18),
                      border: Border.all(
                        color: SiyaqColors.accentGold.withOpacity(0.55),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: isDark
                          ? SiyaqColors.accentGold
                          : const Color(0xFFB45309),
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.whatsNewTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18.5,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.whatsNewVersionRange(AppReleaseRegistry.currentVersion),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (int i = 0; i < chronologicalReleases.length; i++) ...[
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white.withOpacity(0.05)
                                    : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isDark
                                      ? Colors.white12
                                      : const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: (isDark
                                                  ? SiyaqColors.accentGold
                                                  : const Color(0xFFB45309))
                                              .withOpacity(0.16),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          'v${chronologicalReleases[i].version}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: isDark
                                                ? SiyaqColors.accentGold
                                                : const Color(0xFFB45309),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          chronologicalReleases[i]
                                              .title(isArabic: isAr),
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: isDark
                                                ? Colors.white
                                                : const Color(0xFF0F172A),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  for (final b in chronologicalReleases[i]
                                      .bullets(isArabic: isAr))
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '• ',
                                            style: TextStyle(
                                              color: isDark
                                                  ? SiyaqColors.accentGold
                                                  : const Color(0xFFD97706),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              b,
                                              style: TextStyle(
                                                fontSize: 12.2,
                                                height: 1.4,
                                                color: isDark
                                                    ? Colors.white70
                                                    : const Color(0xFF334155),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (i < chronologicalReleases.length - 1)
                              const SizedBox(height: 10),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      if (hasAnyTour) ...[
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: Text(
                              l10n.welcomeSkipBtn,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.white60
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isDark
                                  ? SiyaqColors.accentGold
                                  : const Color(0xFFD97706),
                              foregroundColor: isDark
                                  ? const Color(0xFF0F172A)
                                  : Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              l10n.whatsNewTakeTourBtn,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ] else
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isDark
                                  ? SiyaqColors.accentGold
                                  : const Color(0xFFD97706),
                              foregroundColor: isDark
                                  ? const Color(0xFF0F172A)
                                  : Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              l10n.whatsNewGotItBtn,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static Future<void> startOnboardingTour(
    BuildContext context, {
    required int Function() getCurrentTab,
    required void Function(int tabIndex) onSelectTab,
    VoidCallback? onComplete,
  }) async {
    await startStepsTour(
      context,
      steps: AppReleaseRegistry.onboardingSteps,
      fallbackLabelAr: 'الجولة الأساسية',
      fallbackLabelEn: 'Welcome Tour',
      getCurrentTab: getCurrentTab,
      onSelectTab: onSelectTab,
      onComplete: onComplete,
    );
  }

  static Future<void> startReleaseTour(
    BuildContext context, {
    required AppReleaseEntry release,
    required int Function() getCurrentTab,
    required void Function(int tabIndex) onSelectTab,
    VoidCallback? onComplete,
  }) async {
    if (!release.hasTour) return;
    await startStepsTour(
      context,
      steps: release.tourSteps,
      fallbackLabelAr: 'v${release.version}',
      fallbackLabelEn: 'v${release.version}',
      getCurrentTab: getCurrentTab,
      onSelectTab: onSelectTab,
      onComplete: onComplete,
      completedVersionId: release.version,
    );
  }

  static Future<void> startStepsTour(
    BuildContext context, {
    required List<TourStep> steps,
    required String fallbackLabelAr,
    required String fallbackLabelEn,
    required int Function() getCurrentTab,
    required void Function(int tabIndex) onSelectTab,
    VoidCallback? onComplete,
    String? completedVersionId,
  }) async {
    if (!context.mounted || steps.isEmpty || _isRunning) return;

    final navigator = Navigator.maybeOf(context, rootNavigator: true);
    final overlay =
        navigator?.overlay ?? Overlay.maybeOf(context, rootOverlay: true);
    if (navigator == null || overlay == null || !overlay.mounted) return;
    final rootContext = overlay.context;

    _isRunning = true;
    final int originTab = getCurrentTab();

    int currentIndex = 0;
    Rect? targetRect;
    bool showTaskSheetPreview = false;
    bool isTransitioning = false;
    final Completer<void> completer = Completer<void>();

    void rebuildOverlay() {
      if (_activeOverlay != null && overlay.mounted) {
        _activeOverlay!.markNeedsBuild();
      }
    }

    Future<void> waitNextFrame() async {
      final binding = WidgetsBinding.instance;
      binding.scheduleFrame();
      await Future.any<void>([
        binding.endOfFrame,
        Future<void>.delayed(const Duration(milliseconds: 50)),
      ]);
    }

    Rect? measureTarget(TourTargetId id) {
      final ctx = TourTargetRegistry.keyFor(id).currentContext;
      final renderObj = ctx?.findRenderObject();
      if (renderObj is! RenderBox || !renderObj.hasSize || !renderObj.attached) {
        return null;
      }
      final overlayObj = overlay.context.findRenderObject();
      final overlayBox = overlayObj is RenderBox && overlayObj.attached ? overlayObj : null;
      final offset = renderObj.localToGlobal(Offset.zero, ancestor: overlayBox);
      final screen = MediaQuery.of(rootContext).size;
      final raw = (offset & renderObj.size).inflate(4.0);
      final double left = raw.left.clamp(4.0, math.max(4.0, screen.width - 4.0)).toDouble();
      final double top = raw.top.clamp(4.0, math.max(4.0, screen.height - 4.0)).toDouble();
      final double right = raw.right.clamp(left + 1.0, math.max(left + 1.0, screen.width - 4.0)).toDouble();
      final double bottom = raw.bottom.clamp(top + 1.0, math.max(top + 1.0, screen.height - 4.0)).toDouble();
      return Rect.fromLTRB(left, top, right, bottom);
    }

    Future<void> prepareStep(int idx) async {
      isTransitioning = true;
      _cancelSettleTimers();
      try {
        final step = steps[idx];
        // Clear any prior step's cutout immediately so it never flashes on the next step.
        targetRect = null;
        showTaskSheetPreview = step.previewKind == TourPreviewKind.taskAdditionSheet;
        rebuildOverlay();

        if (getCurrentTab() != step.tabIndex) {
          onSelectTab(step.tabIndex);
          await Future<void>.delayed(const Duration(milliseconds: 280));
        }

        // Rebuild overlay immediately so TaskAdditionSheet (if preview) mounts in place.
        rebuildOverlay();
        await waitNextFrame();
        if (showTaskSheetPreview) {
          // Let TaskAdditionSheet run its post-frame scroll jump to the prayer section.
          await Future<void>.delayed(const Duration(milliseconds: 120));
          await waitNextFrame();
        }

        BuildContext? targetCtx;
        for (int attempt = 0; attempt < 25; attempt++) {
          targetCtx = TourTargetRegistry.keyFor(step.targetId).currentContext;
          final ro = targetCtx?.findRenderObject();
          if (targetCtx != null &&
              targetCtx.mounted &&
              ro is RenderBox &&
              ro.hasSize &&
              ro.attached &&
              ro.size.width > 0 &&
              ro.size.height > 0) {
            break;
          }
          await Future<void>.delayed(const Duration(milliseconds: 80));
          await waitNextFrame();
        }

        if (showTaskSheetPreview) {
          if (targetCtx != null && targetCtx.mounted) {
            try {
              await Scrollable.ensureVisible(
                targetCtx,
                duration: Duration.zero,
                alignment: 0.12,
              );
              await Future<void>.delayed(const Duration(milliseconds: 80));
              await waitNextFrame();
            } catch (_) {}
          }
          targetRect = measureTarget(TourTargetId.taskSheetPrayerReaction);
          rebuildOverlay();
        } else {
          if (targetCtx != null && targetCtx.mounted) {
            try {
              await Scrollable.ensureVisible(
                targetCtx,
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                alignment: 0.45,
              );
              await Future<void>.delayed(const Duration(milliseconds: 80));
              await waitNextFrame();
            } catch (_) {}
          }

          var measured = measureTarget(step.targetId);
          if (measured != null &&
              targetCtx != null &&
              targetCtx.mounted &&
              rootContext.mounted) {
            final scrollableState = Scrollable.maybeOf(targetCtx);
            final isBottomNav = step.targetId == TourTargetId.bottomNavDashboard ||
                step.targetId == TourTargetId.bottomNavCalendar ||
                step.targetId == TourTargetId.bottomNavAssistant ||
                step.targetId == TourTargetId.bottomNavSettings;
            if (scrollableState != null &&
                scrollableState.position.axis == Axis.vertical) {
              final screenH = MediaQuery.of(rootContext).size.height;
              double? desiredDelta;
              if (measured.top < 92.0 && step.targetId != TourTargetId.topAvatar) {
                desiredDelta = -(96.0 - measured.top);
              } else if (measured.bottom > screenH - 104.0 &&
                  !isBottomNav &&
                  step.targetId != TourTargetId.assistantInput &&
                  step.targetId != TourTargetId.calendarFab) {
                desiredDelta = measured.bottom - (screenH - 110.0);
              }
              if (desiredDelta != null) {
                final pos = scrollableState.position;
                final nextOffset = (pos.pixels + desiredDelta)
                    .clamp(pos.minScrollExtent, pos.maxScrollExtent);
                if ((nextOffset - pos.pixels).abs() > 2.0) {
                  pos.jumpTo(nextOffset);
                  await Future<void>.delayed(const Duration(milliseconds: 80));
                  await waitNextFrame();
                  measured = measureTarget(step.targetId);
                }
              }
            }
          }

          targetRect = measured;
          rebuildOverlay();
        }

        // Post-settle re-measurements in case async data (e.g. prayer banner) or route transitions finish late.
        void refreshTargetIfSettled() {
          if (!_isRunning || currentIndex != idx) return;
          final settled = measureTarget(step.targetId);
          if (settled == null) return;
          if (targetRect == null ||
              (settled.top - targetRect!.top).abs() > 2.0 ||
              (settled.left - targetRect!.left).abs() > 2.0 ||
              (settled.height - targetRect!.height).abs() > 2.0) {
            targetRect = settled;
            rebuildOverlay();
          }
        }

        for (final delayMs in const [250, 700, 1500, 2500]) {
          _settleTimers.add(
            Timer(Duration(milliseconds: delayMs), refreshTargetIfSettled),
          );
        }
      } finally {
        isTransitioning = false;
      }
    }

    Future<void> finishTour() async {
      _cancelSettleTimers();
      showTaskSheetPreview = false;
      try {
        _activeOverlay?.remove();
      } catch (_) {}
      _activeOverlay = null;
      _isRunning = false;

      if (getCurrentTab() != originTab) {
        onSelectTab(originTab);
      }

      if (completedVersionId != null) {
        final prefs = await SharedPreferences.getInstance();
        final list = prefs.getStringList(completedToursKey) ?? <String>[];
        if (!list.contains(completedVersionId)) {
          await prefs.setStringList(
            completedToursKey,
            [...list, completedVersionId],
          );
        }
      }
      onComplete?.call();
      if (!completer.isCompleted) completer.complete();
    }

    void goNext() {
      if (isTransitioning) return;
      if (currentIndex < steps.length - 1) {
        currentIndex++;
        prepareStep(currentIndex);
      } else {
        finishTour();
      }
    }

    void goPrev() {
      if (isTransitioning) return;
      if (currentIndex > 0) {
        currentIndex--;
        prepareStep(currentIndex);
      }
    }

    _activeOverlay = OverlayEntry(
      builder: (overlayCtx) {
        final step = steps[currentIndex];
        return _SpotlightTourOverlayWidget(
          step: step,
          targetRect: targetRect,
          showTaskSheetPreview: showTaskSheetPreview,
          currentStepNumber: currentIndex + 1,
          totalSteps: steps.length,
          fallbackBadgeLabel:
              overlayCtx.isArabic ? fallbackLabelAr : fallbackLabelEn,
          onNext: goNext,
          onPrevious: currentIndex > 0 ? goPrev : null,
          onSkip: finishTour,
        );
      },
    );

    try {
      overlay.insert(_activeOverlay!);
      await prepareStep(0);
      return await completer.future;
    } catch (e) {
      await finishTour();
      return;
    }
  }
}

class _SpotlightTourOverlayWidget extends StatelessWidget {
  final TourStep step;
  final Rect? targetRect;
  final bool showTaskSheetPreview;
  final int currentStepNumber;
  final int totalSteps;
  final String fallbackBadgeLabel;
  final VoidCallback onNext;
  final VoidCallback? onPrevious;
  final VoidCallback onSkip;

  const _SpotlightTourOverlayWidget({
    required this.step,
    required this.targetRect,
    required this.showTaskSheetPreview,
    required this.currentStepNumber,
    required this.totalSteps,
    required this.fallbackBadgeLabel,
    required this.onNext,
    this.onPrevious,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    final viewPadding = MediaQuery.of(context).padding;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final isAr = context.isArabic;

    final badgePrefix = step.versionLabel.isNotEmpty
        ? step.versionLabel
        : fallbackBadgeLabel;
    final badgeText = l10n.tourStepBadge(
      badgePrefix,
      currentStepNumber,
      totalSteps,
    );

    final double cardWidth = math.min(360.0, screen.width - 32.0);
    final bool hasSpotlight = targetRect != null &&
        targetRect!.width > 0 &&
        targetRect!.height > 0;

    double cardLeft = (screen.width - cardWidth) / 2;
    double? cardTop;
    double? cardBottom;

    if (hasSpotlight) {
      final tCenterX = targetRect!.center.dx;
      cardLeft = (tCenterX - (cardWidth / 2))
          .clamp(16.0, math.max(16.0, screen.width - cardWidth - 16.0));

      final double spaceBelow =
          screen.height - viewPadding.bottom - targetRect!.bottom - 18.0;
      final double spaceAbove = targetRect!.top - viewPadding.top - 18.0;

      if (spaceBelow >= 210.0 || spaceBelow >= spaceAbove) {
        cardTop = (targetRect!.bottom + 14.0).clamp(
          viewPadding.top + 12.0,
          math.max(
            viewPadding.top + 12.0,
            screen.height - viewPadding.bottom - 220.0,
          ),
        ).toDouble();
      } else {
        cardBottom = (screen.height - targetRect!.top + 14.0).clamp(
          viewPadding.bottom + 12.0,
          math.max(
            viewPadding.bottom + 12.0,
            screen.height - viewPadding.top - 220.0,
          ),
        ).toDouble();
      }
    } else if (step.previewKind == TourPreviewKind.taskAdditionSheet) {
      cardTop = viewPadding.top + 28.0;
    } else {
      cardTop = (screen.height - 230.0) / 2;
    }

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // Interactive tour preview sheet rendered underneath spotlight scrim
          if (showTaskSheetPreview)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: screen.height * 0.62,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
                child: IgnorePointer(
                  child: TaskAdditionSheet(
                    initialDate: DateTime.now(),
                    allowedTaskType: 'single_date',
                    scrollToPrayerReaction: true,
                  ),
                ),
              ),
            ),

          // Dimmed scrim blocking stray clicks outside spotlight
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: CustomPaint(
                painter: _SpotlightCutoutPainter(
                  targetRect: hasSpotlight ? targetRect : null,
                  borderRadius: step.borderRadius,
                  glowColor: isDark
                      ? SiyaqColors.accentGold
                      : const Color(0xFFD97706),
                ),
              ),
            ),
          ),

          // Safe tap-on-spotlight-to-advance hitbox
          if (hasSpotlight)
            Positioned.fromRect(
              rect: targetRect!,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onNext,
                child: const SizedBox.expand(),
              ),
            ),

          // Frosted Glass Tooltip Card (or centered Fallback Card)
          Positioned(
            left: cardLeft,
            top: cardTop,
            bottom: cardBottom,
            width: cardWidth,
            child: SolariumGlassContainer(
              borderRadius: 24,
              padding: const EdgeInsets.all(18),
              customBgColor: isDark
                  ? const Color(0xEB0F172A)
                  : const Color(0xF5FFFFFF),
              customBorderColor: isDark
                  ? SiyaqColors.accentGold.withOpacity(0.55)
                  : const Color(0xFFD97706).withOpacity(0.5),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (isDark
                                  ? SiyaqColors.accentGold
                                  : const Color(0xFFB45309))
                              .withOpacity(0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? SiyaqColors.accentGold
                                : const Color(0xFFB45309),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: onSkip,
                        style: TextButton.styleFrom(
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          l10n.tourSkipBtn,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.white60
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    step.title(isArabic: isAr),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    step.description(isArabic: isAr),
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: isDark ? Colors.white70 : const Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (onPrevious != null) ...[
                        OutlinedButton(
                          onPressed: onPrevious,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: isDark
                                ? Colors.white70
                                : const Color(0xFF334155),
                            side: BorderSide(
                              color: isDark
                                  ? Colors.white24
                                  : const Color(0xFFCBD5E1),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                          ),
                          child: Text(l10n.tourPrevBtn),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: ElevatedButton(
                          onPressed: onNext,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDark
                                ? SiyaqColors.accentGold
                                : const Color(0xFFD97706),
                            foregroundColor: isDark
                                ? const Color(0xFF0F172A)
                                : Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                          child: Text(
                            currentStepNumber == totalSteps
                                ? l10n.tourFinishBtn
                                : l10n.tourNextBtn,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightCutoutPainter extends CustomPainter {
  final Rect? targetRect;
  final double borderRadius;
  final Color glowColor;

  _SpotlightCutoutPainter({
    required this.targetRect,
    required this.borderRadius,
    required this.glowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    final overlayPaint = Paint()..color = const Color(0xB8050A14);

    if (targetRect == null) {
      canvas.drawRect(fullRect, overlayPaint);
      return;
    }

    final cutoutRRect =
        RRect.fromRectAndRadius(targetRect!, Radius.circular(borderRadius));
    final cutoutPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(fullRect)
      ..addRRect(cutoutRRect);
    canvas.drawPath(cutoutPath, overlayPaint);

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = glowColor;
    canvas.drawRRect(cutoutRRect, glowPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightCutoutPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.glowColor != glowColor;
  }
}
