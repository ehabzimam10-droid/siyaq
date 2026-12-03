import 'package:flutter/material.dart';

enum TourTargetId {
  prayerBanner,
  dashboardFilters,
  bottomNavDashboard,
  bottomNavCalendar,
  bottomNavAssistant,
  bottomNavSettings,
  topAvatar,
  calendarDateHeader,
  calendarFab,
  taskSheetPrayerReaction,
  assistantInput,
  settingsProfileCard,
  settingsLanguageTile,
  settingsWeeklyTile,
  settingsToursUpdatesSection,
}

enum TourPreviewKind {
  none,
  taskAdditionSheet,
}

class TourTargetRegistry {
  static final Map<TourTargetId, GlobalKey> _keys = {
    for (final id in TourTargetId.values) id: GlobalKey(debugLabel: 'tour_${id.name}'),
  };

  static GlobalKey keyFor(TourTargetId id) => _keys[id]!;
}

/// Wraps any UI element so it can be spotlighted cleanly by [SpotlightTourOverlay].
class TourTarget extends StatelessWidget {
  final TourTargetId id;
  final Widget child;

  const TourTarget({
    super.key,
    required this.id,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: TourTargetRegistry.keyFor(id),
      child: child,
    );
  }
}

class TourStep {
  final String id;
  final TourTargetId targetId;
  final int tabIndex;
  final String titleAr;
  final String titleEn;
  final String descAr;
  final String descEn;
  final String versionLabel;
  final TourPreviewKind previewKind;
  final double borderRadius;

  const TourStep({
    required this.id,
    required this.targetId,
    required this.tabIndex,
    required this.titleAr,
    required this.titleEn,
    required this.descAr,
    required this.descEn,
    this.versionLabel = '',
    this.previewKind = TourPreviewKind.none,
    this.borderRadius = 20.0,
  });

  String title({required bool isArabic}) => isArabic ? titleAr : titleEn;
  String description({required bool isArabic}) => isArabic ? descAr : descEn;
}

class AppReleaseEntry {
  final String version;
  final int buildNumber;
  final String titleAr;
  final String titleEn;
  final List<String> bulletsAr;
  final List<String> bulletsEn;
  final List<TourStep> tourSteps;

  const AppReleaseEntry({
    required this.version,
    required this.buildNumber,
    required this.titleAr,
    required this.titleEn,
    required this.bulletsAr,
    required this.bulletsEn,
    this.tourSteps = const [],
  });

  bool get hasTour => tourSteps.isNotEmpty;

  String title({required bool isArabic}) => isArabic ? titleAr : titleEn;
  List<String> bullets({required bool isArabic}) => isArabic ? bulletsAr : bulletsEn;
}
