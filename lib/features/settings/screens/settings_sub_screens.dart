import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/services/app_update_service.dart';
import '../../../core/services/hijri_calendar_service.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/fluid_background.dart';
import '../../../core/widgets/floating_app_bar.dart';
import '../../../core/widgets/siyaq_toast.dart';
import '../../../core/widgets/solarium_glass_container.dart';
import '../../../core/widgets/solarium_glass_dropdown.dart';
import '../../dashboard/providers/schedule_provider.dart';
import '../../feedback/screens/feedback_screen.dart';
import '../../tours/screens/update_history_screen.dart';
import '../../tours/tour_controller.dart';
import '../providers/settings_provider.dart';
import 'api_keys_manager_screen.dart';
import 'prayer_settings_screen.dart';
import 'templates_manager_screen.dart';
import 'weekly_schedule_manager.dart';
import 'weekly_schedules_hub_screen.dart';

class _SettingsSubScaffold extends StatefulWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSubScaffold({
    required this.title,
    required this.children,
  });

  @override
  State<_SettingsSubScaffold> createState() => _SettingsSubScaffoldState();
}

class _SettingsSubScaffoldState extends State<_SettingsSubScaffold> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FluidBackground(
      isDark: isDark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: FloatingAppBar(
          scrollController: _scrollController,
          showBackButton: true,
          title: Text(
            widget.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView(
                controller: _scrollController,
                padding: EdgeInsets.fromLTRB(
                  16,
                  MediaQuery.of(context).padding.top + 92,
                  16,
                  40,
                ),
                children: widget.children,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _subNavTile({
  required BuildContext context,
  required IconData icon,
  required Color iconColor,
  required String title,
  required String subtitle,
  required VoidCallback onTap,
  required bool isDark,
}) {
  return Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 4.0),
    leading: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: isDark ? 0.16 : 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: iconColor, size: 22),
    ),
    title: Text(
      title,
      style: TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 14.5,
        color: isDark ? Colors.white : const Color(0xFF0F172A),
      ),
    ),
    subtitle: Padding(
      padding: const EdgeInsets.only(top: 3.0),
      child: Text(
        subtitle,
        style: TextStyle(
          fontSize: 12,
          color: isDark ? Colors.white60 : const Color(0xFF64748B),
        ),
      ),
    ),
    trailing: Icon(
      Icons.arrow_forward_ios_rounded,
      size: 16,
      color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
    ),
    onTap: onTap,
    ),
  );
}

/// 1. إدارة الجداول والروتين (الجداول الأسبوعية المتعددة + قوالب الأيام المميزة)
class SchedulesSettingsScreen extends ConsumerWidget {
  const SchedulesSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final isAr = context.isArabic;

    return _SettingsSubScaffold(
      title: l10n.settingsSchedulesSection,
      children: [
        SolariumGlassContainer(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            children: [
              _subNavTile(
                context: context,
                icon: Icons.calendar_view_week_rounded,
                iconColor:
                    isDark ? SiyaqColors.accentGold : const Color(0xFFD97706),
                title: isAr
                    ? 'الجداول الأسبوعية والروتين'
                    : 'Weekly Schedules & Routines',
                subtitle: isAr
                    ? 'إنشاء جداول متعددة، خط زمني متصل للأسبوع، وتفعيل تلقائي أو يدوي'
                    : 'Manage multiple weekly schedules, continuous timeline & auto activation',
                isDark: isDark,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const WeeklySchedulesHubScreen(),
                    ),
                  );
                },
              ),
              Divider(
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                indent: 68,
              ),
              _subNavTile(
                context: context,
                icon: Icons.grid_view_rounded,
                iconColor:
                    isDark ? Colors.lightBlueAccent : const Color(0xFF0284C7),
                title: isAr
                    ? 'تقويم الأسبوع الشامل'
                    : 'Weekly Calendar Overview',
                subtitle: isAr
                    ? 'استعرض جميع أيام أسبوعك ومهامها مرتبة بوضوح وسرعة في شبكة واحدة'
                    : 'See all 7 days and tasks organized side-by-side at a glance',
                isDark: isDark,
                onTap: () {
                  final settings = ref.read(settingsProvider);
                  final active = ref
                      .read(scheduleProvider.notifier)
                      .resolveActiveRoutineForDate(
                        DateTime.now(),
                        manualOverrideId: settings.manualActiveRoutineId,
                      );
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => WeeklyScheduleManager(
                        routineId: active?.id ?? 'default_weekly',
                        routineName: active?.name,
                        initialCalendarMode: true,
                      ),
                    ),
                  );
                },
              ),
              Divider(
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                indent: 68,
              ),
              _subNavTile(
                context: context,
                icon: Icons.auto_awesome_rounded,
                iconColor:
                    isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488),
                title: l10n.settingsTemplatesTitle,
                subtitle: l10n.settingsTemplatesSubtitle,
                isDark: isDark,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const TemplatesManagerScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 2. الذكاء الاصطناعي والصلاة
class AiPrayerSettingsScreen extends ConsumerWidget {
  const AiPrayerSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;

    return _SettingsSubScaffold(
      title: l10n.settingsAiPrayerSection,
      children: [
        SolariumGlassContainer(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            children: [
              _subNavTile(
                context: context,
                icon: Icons.key_rounded,
                iconColor:
                    isDark ? SiyaqColors.accentGold : const Color(0xFFD97706),
                title: l10n.settingsApiKeysTitle,
                subtitle: l10n.settingsApiKeysSubtitle,
                isDark: isDark,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ApiKeysManagerScreen(),
                    ),
                  );
                },
              ),
              Divider(
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                indent: 68,
              ),
              _subNavTile(
                context: context,
                icon: Icons.mosque_rounded,
                iconColor:
                    isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488),
                title: l10n.settingsPrayerTitle,
                subtitle: l10n.settingsPrayerSubtitle,
                isDark: isDark,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PrayerSettingsScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 3. الجولات والتحديثات
class ToursUpdatesSettingsScreen extends ConsumerWidget {
  final int Function()? getCurrentTab;
  final void Function(int tabIndex)? onSelectTab;

  const ToursUpdatesSettingsScreen({
    super.key,
    this.getCurrentTab,
    this.onSelectTab,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final settings = ref.watch(settingsProvider);

    return _SettingsSubScaffold(
      title: l10n.settingsToursUpdatesSection,
      children: [
        SolariumGlassContainer(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            children: [
              _subNavTile(
                context: context,
                icon: Icons.system_update_rounded,
                iconColor:
                    isDark ? SiyaqColors.accentGold : const Color(0xFFD97706),
                title: l10n.settingsCheckUpdatesTitle,
                subtitle: l10n.settingsCheckUpdatesSubtitle,
                isDark: isDark,
                onTap: () =>
                    AppUpdateService.checkForUpdate(context, isManualCheck: true),
              ),
              Divider(
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                indent: 68,
              ),
              _subNavTile(
                context: context,
                icon: Icons.history_rounded,
                iconColor:
                    isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488),
                title: l10n.settingsUpdateHistoryTitle,
                subtitle: l10n.settingsUpdateHistorySubtitle,
                isDark: isDark,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => UpdateHistoryScreen(
                        onShowReleaseTour: (release) async {
                          final nav = Navigator.of(context);
                          final rootCtx = nav.context;
                          nav.popUntil((route) => route.isFirst);
                          await Future<void>.delayed(
                            const Duration(milliseconds: 340),
                          );
                          await TourController.startReleaseTour(
                            rootCtx,
                            release: release,
                            getCurrentTab: getCurrentTab ?? () => 3,
                            onSelectTab: onSelectTab ?? (_) {},
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
              Divider(
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                indent: 68,
              ),
              _subNavTile(
                context: context,
                icon: Icons.explore_rounded,
                iconColor: isDark
                    ? Colors.lightBlueAccent
                    : const Color(0xFF0284C7),
                title: l10n.settingsReplayTourTitle,
                subtitle: l10n.settingsReplayTourSubtitle,
                isDark: isDark,
                onTap: () {
                  final nav = Navigator.of(context);
                  final rootCtx = nav.context;
                  nav.pop();
                  TourController.startOnboardingTour(
                    rootCtx,
                    getCurrentTab: getCurrentTab ?? () => 3,
                    onSelectTab: onSelectTab ?? (_) {},
                  );
                },
              ),
              Divider(
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                indent: 68,
              ),
              SwitchListTile.adaptive(
                value: settings.autoShowWhatsNew,
                activeTrackColor: SiyaqColors.accentGold,
                secondary: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: SiyaqColors.accentGold
                        .withValues(alpha: isDark ? 0.16 : 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.new_releases_outlined,
                    color: isDark
                        ? SiyaqColors.accentGold
                        : const Color(0xFFB45309),
                    size: 22,
                  ),
                ),
                title: Text(
                  l10n.settingsAutoWhatsNewTitle,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                subtitle: Text(
                  l10n.settingsAutoWhatsNewSubtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                  ),
                ),
                onChanged: (val) {
                  ref.read(settingsProvider.notifier).setAutoShowWhatsNew(val);
                },
              ),
              Divider(
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                indent: 68,
              ),
              _subNavTile(
                context: context,
                icon: Icons.campaign_rounded,
                iconColor:
                    isDark ? SiyaqColors.accentGold : const Color(0xFFD97706),
                title: context.isArabic
                    ? 'الدعم والاقتراحات والإبلاغ عن المشاكل'
                    : 'Feedback, Suggestions & Bug Reports',
                subtitle: context.isArabic
                    ? 'أرسل اقتراحاً أو بلّغ عن مشكلة لتصل مباشرة لمطور التطبيق'
                    : 'Send ideas or report issues directly to the developer',
                isDark: isDark,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const FeedbackScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 4. الإعدادات العامة (اللغة، المظهر، تأكيد الحذف، إعادة الضبط)
class GeneralSettingsScreen extends ConsumerWidget {
  const GeneralSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final settings = ref.watch(settingsProvider);

    return _SettingsSubScaffold(
      title: l10n.settingsGeneralSection,
      children: [
        SolariumGlassContainer(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: (isDark
                              ? SiyaqColors.accentTeal
                              : const Color(0xFF0D9488))
                          .withValues(alpha: isDark ? 0.16 : 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.language_rounded,
                      color: isDark
                          ? SiyaqColors.accentTeal
                          : const Color(0xFF0D9488),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.settingsLanguageTitle,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14.5,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.settingsLanguageSubtitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? Colors.white60
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SolariumGlassDropdown<String>(
                value: settings.languageCode,
                items: [
                  SolariumDropdownItem(
                    value: 'ar',
                    label: l10n.languageArabic,
                    icon: Icons.translate_rounded,
                  ),
                  SolariumDropdownItem(
                    value: 'en',
                    label: l10n.languageEnglish,
                    icon: Icons.language_rounded,
                  ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    ref.read(settingsProvider.notifier).setLanguageCode(val);
                  }
                },
              ),
              Divider(
                height: 26,
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
              ),
              Text(
                context.isArabic ? 'مظهر التطبيق' : 'App Appearance',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.5,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _themeChip(
                    context: context,
                    label: context.isArabic ? 'تلقائي' : 'System',
                    icon: Icons.brightness_auto_rounded,
                    selected: settings.themeMode == 'system',
                    isDark: isDark,
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .setThemeMode('system'),
                  ),
                  const SizedBox(width: 8),
                  _themeChip(
                    context: context,
                    label: l10n.lightModeTooltip,
                    icon: Icons.wb_sunny_rounded,
                    selected: settings.themeMode == 'light',
                    isDark: isDark,
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .setThemeMode('light'),
                  ),
                  const SizedBox(width: 8),
                  _themeChip(
                    context: context,
                    label: l10n.darkModeTooltip,
                    icon: Icons.nightlight_round,
                    selected: settings.themeMode == 'dark',
                    isDark: isDark,
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .setThemeMode('dark'),
                  ),
                ],
              ),
              Divider(
                height: 26,
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
              ),
              Text(
                context.isArabic ? 'نظام التاريخ والتقويم' : 'Calendar System',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14.5,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                HijriCalendarService.formatDate(
                  DateTime.now(),
                  calendarType: settings.calendarType,
                  isArabic: context.isArabic,
                  hijriOffsetDays: settings.hijriOffsetDays,
                  hijriAutoAdjust: settings.hijriAutoAdjust,
                ),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? SiyaqColors.accentGold
                      : const Color(0xFFB45309),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _themeChip(
                    context: context,
                    label: context.isArabic ? 'هجري' : 'Hijri',
                    icon: Icons.dark_mode_rounded,
                    selected: settings.calendarType == 'hijri',
                    isDark: isDark,
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .setCalendarType('hijri'),
                  ),
                  const SizedBox(width: 8),
                  _themeChip(
                    context: context,
                    label: context.isArabic ? 'ميلادي' : 'Gregorian',
                    icon: Icons.calendar_today_rounded,
                    selected: settings.calendarType == 'gregorian',
                    isDark: isDark,
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .setCalendarType('gregorian'),
                  ),
                  const SizedBox(width: 8),
                  _themeChip(
                    context: context,
                    label: context.isArabic ? 'الاثنين معاً' : 'Both',
                    icon: Icons.date_range_rounded,
                    selected: settings.calendarType == 'both',
                    isDark: isDark,
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .setCalendarType('both'),
                  ),
                ],
              ),
              if (settings.calendarType != 'gregorian') ...[
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: settings.hijriAutoAdjust,
                  activeTrackColor: SiyaqColors.accentGold,
                  title: Text(
                    context.isArabic
                        ? 'ضبط الهلال تلقائياً (أم القرى)'
                        : 'Auto-adjust Hijri date (Umm al-Qura)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  subtitle: Text(
                    context.isArabic
                        ? 'يتعدل التاريخ الهجري تلقائياً مع الأشهر القمرية (29 أو 30 يوماً)'
                        : 'Automatically aligns lunar month lengths (29/30 days)',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    ),
                  ),
                  onChanged: (val) => ref
                      .read(settingsProvider.notifier)
                      .setHijriAutoAdjust(val),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.isArabic
                            ? 'تعديل يدوي إضافي للأيام الهجرية'
                            : 'Manual Hijri day offset',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? Colors.white70
                              : const Color(0xFF334155),
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 4,
                      children: [-2, -1, 0, 1, 2].map((delta) {
                        final selected = settings.hijriOffsetDays == delta;
                        final accent = isDark
                            ? SiyaqColors.accentGold
                            : const Color(0xFFD97706);
                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => ref
                              .read(settingsProvider.notifier)
                              .setHijriOffsetDays(delta),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? accent.withValues(alpha: isDark ? 0.25 : 0.16)
                                  : (isDark
                                      ? Colors.white.withValues(alpha: 0.06)
                                      : const Color(0xFFF1F5F9)),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected
                                    ? accent
                                    : (isDark
                                        ? Colors.white12
                                        : const Color(0xFFE2E8F0)),
                              ),
                            ),
                            child: Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                delta > 0 ? '+$delta' : '$delta',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: selected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: selected
                                      ? (isDark
                                          ? Colors.white
                                          : const Color(0xFF0F172A))
                                      : (isDark
                                          ? Colors.white70
                                          : const Color(0xFF475569)),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ],
              Divider(
                height: 26,
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: settings.reducedEffectsMode,
                activeTrackColor: SiyaqColors.accentTeal,
                title: Text(
                  context.isArabic
                      ? 'الوضع الخفيف (تسريع الأداء للأجهزة الضعيفة)'
                      : 'Lightweight Mode (Faster on Older Devices)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                subtitle: Text(
                  context.isArabic
                      ? 'يقلل التأثيرات الثقيلة والضبابية المتحركة لتجربة أسرع وأسلس'
                      : 'Reduces heavy blur and background animation for smoother 60fps',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                  ),
                ),
                onChanged: (val) => ref
                    .read(settingsProvider.notifier)
                    .setReducedEffectsMode(val),
              ),
              Divider(
                height: 22,
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: settings.confirmDeleteTasks,
                activeTrackColor: SiyaqColors.accentGold,
                title: Text(
                  l10n.settingsConfirmDeleteTitle,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                subtitle: Text(
                  l10n.settingsConfirmDeleteSubtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                  ),
                ),
                onChanged: (val) => ref
                    .read(settingsProvider.notifier)
                    .setConfirmDeleteTasks(val),
              ),
              Divider(
                height: 18,
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
              ),
              _subNavTile(
                context: context,
                icon: Icons.restart_alt_rounded,
                iconColor: Colors.redAccent,
                title: l10n.settingsResetTitle,
                subtitle: l10n.settingsResetSubtitle,
                isDark: isDark,
                onTap: () {
                  showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor:
                          isDark ? const Color(0xFF1E293B) : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      title: Text(
                        l10n.settingsResetTitle,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF0F172A),
                        ),
                      ),
                      content: Text(
                        l10n.resetConfirmMessage,
                        style: TextStyle(
                          color: isDark
                              ? Colors.white70
                              : const Color(0xFF475569),
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: Text(l10n.cancelAction),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            ref.read(settingsProvider.notifier).resetSettings();
                            Navigator.of(ctx).pop();
                            SiyaqToast.show(
                              context,
                              l10n.resetSuccessToast,
                              type: SiyaqToastType.info,
                            );
                          },
                          child: Text(l10n.resetButtonLabel),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _themeChip({
    required BuildContext context,
    required String label,
    required IconData icon,
    required bool selected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final accent = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: isDark ? 0.22 : 0.14)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : const Color(0xFFF8FAFC)),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? accent
                  : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected
                    ? accent
                    : (isDark ? Colors.white60 : const Color(0xFF64748B)),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  color: selected
                      ? (isDark ? Colors.white : const Color(0xFF0F172A))
                      : (isDark ? Colors.white70 : const Color(0xFF475569)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
