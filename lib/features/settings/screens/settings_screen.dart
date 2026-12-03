import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/services/app_update_service.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/meeqaf_avatars.dart';
import '../../../core/widgets/siyaq_toast.dart';
import '../../../core/widgets/solarium_glass_container.dart';
import '../../../core/widgets/solarium_glass_dropdown.dart';
import '../../auth/models/user_profile.dart';
import '../../auth/providers/user_profile_provider.dart';
import '../../auth/screens/profile_screen.dart';
import '../../auth/services/cloud_sync_service.dart';
import '../../tours/app_release_registry.dart';
import '../../tours/screens/update_history_screen.dart';
import '../../tours/tour_controller.dart';
import '../../tours/tour_models.dart';
import '../providers/settings_provider.dart';
import 'api_keys_manager_screen.dart';
import 'prayer_settings_screen.dart';
import 'ramadan_schedule_manager.dart';
import 'templates_manager_screen.dart';
import 'weekly_schedule_manager.dart';

class SettingsScreen extends ConsumerWidget {
  final ScrollController scrollController;
  final int Function()? getCurrentTab;
  final void Function(int tabIndex)? onSelectTab;

  const SettingsScreen({
    super.key,
    required this.scrollController,
    this.getCurrentTab,
    this.onSelectTab,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(settingsProvider);
    final profile = ref.watch(userProfileProvider);
    final syncState = ref.watch(cloudSyncProvider);
    final l10n = context.l10n;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    final effectiveSync = profile.isSignedIn ? syncState : SyncStatus.guest;
    final syncColor = switch (effectiveSync) {
      SyncStatus.synced =>
        isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488),
      SyncStatus.syncing => SiyaqColors.accentGold,
      SyncStatus.offline => const Color(0xFFF59E0B),
      SyncStatus.guest =>
        isDark ? Colors.white60 : const Color(0xFF64748B),
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        color: Colors.transparent,
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView(
                controller: scrollController,
                cacheExtent: 1600.0,
                padding: EdgeInsets.only(
                  top: 90.0,
                  left: isMobile ? 12.0 : 20.0,
                  right: isMobile ? 12.0 : 20.0,
                  bottom: 100.0,
                ),
                children: [
                  // 0. الحساب والملف الشخصي والمزامنة
                  _buildSectionHeader(l10n.settingsAccountSection, isDark),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20.0),
                    child: TourTarget(
                      id: TourTargetId.settingsProfileCard,
                      child: SolariumGlassContainer(
                        margin: EdgeInsets.zero,
                        padding: const EdgeInsets.all(6.0),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ProfileScreen(),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              MeeqafAvatarPreview(
                                avatarIndex: profile.avatarIndex,
                                customAvatarBase64: profile.customAvatarBase64,
                                size: 46,
                                borderColor: isDark
                                    ? SiyaqColors.accentGold.withOpacity(0.55)
                                    : const Color(0xFFD97706).withOpacity(0.45),
                                borderWidth: 1.5,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      profile.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: isDark
                                            ? Colors.white
                                            : const Color(0xFF0F172A),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      profile.isSignedIn
                                          ? (profile.email ??
                                              l10n.settingsProfileSubtitleSignedIn)
                                          : l10n.settingsProfileSubtitleGuest,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: isDark
                                            ? SiyaqColors.darkTextSecondary
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: syncColor.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  profile.isSignedIn
                                      ? (effectiveSync == SyncStatus.synced
                                          ? '☁️'
                                          : '🔄')
                                      : l10n.navSettings,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: syncColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 14,
                                color: isDark
                                    ? Colors.white38
                                    : const Color(0xFF94A3B8),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                  // 1. قسم إدارة الجداول والقوالب
                  _buildSectionHeader(l10n.settingsSchedulesSection, isDark),
                  SolariumGlassContainer(
                    margin: const EdgeInsets.only(bottom: 20.0),
                    padding: const EdgeInsets.symmetric(
                      vertical: 4.0,
                      horizontal: 4.0,
                    ),
                    child: Column(
                      children: [
                        TourTarget(
                          id: TourTargetId.settingsWeeklyTile,
                          child: _buildNavTile(
                            context: context,
                            icon: Icons.calendar_view_week_rounded,
                            iconColor: isDark
                                ? SiyaqColors.accentGold
                                : const Color(0xFFB45309),
                            iconBgColor: isDark
                                ? SiyaqColors.accentGold.withOpacity(0.15)
                                : const Color(0xFFFEF3C7),
                            title: l10n.settingsWeeklyTitle,
                            subtitle: l10n.settingsWeeklySubtitle,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const WeeklyScheduleManager(),
                              ),
                            ),
                            isDark: isDark,
                          ),
                        ),
                        Divider(
                          height: 1,
                          color: isDark
                              ? Colors.white10
                              : const Color(0xFFE2E8F0),
                        ),
                        _buildNavTile(
                          context: context,
                          icon: Icons.nightlight_round,
                          iconColor: isDark
                              ? SiyaqColors.accentGold
                              : const Color(0xFFB45309),
                          iconBgColor: isDark
                              ? SiyaqColors.accentGold.withOpacity(0.15)
                              : const Color(0xFFFEF3C7),
                          title: l10n.settingsRamadanTitle,
                          subtitle: l10n.settingsRamadanSubtitle,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const RamadanScheduleManager(),
                            ),
                          ),
                          isDark: isDark,
                        ),
                        Divider(
                          height: 1,
                          color: isDark
                              ? Colors.white10
                              : const Color(0xFFE2E8F0),
                        ),
                        _buildNavTile(
                          context: context,
                          icon: Icons.auto_awesome_rounded,
                          iconColor: isDark
                              ? SiyaqColors.accentGold
                              : const Color(0xFFB45309),
                          iconBgColor: isDark
                              ? SiyaqColors.accentGold.withOpacity(0.15)
                              : const Color(0xFFFEF3C7),
                          title: l10n.settingsTemplatesTitle,
                          subtitle: l10n.settingsTemplatesSubtitle,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const TemplatesManagerScreen(),
                            ),
                          ),
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ),

                  // 2. قسم الذكاء الاصطناعي وأوقات الصلاة
                  _buildSectionHeader(l10n.settingsAiPrayerSection, isDark),
                  SolariumGlassContainer(
                    margin: const EdgeInsets.only(bottom: 20.0),
                    padding: const EdgeInsets.symmetric(
                      vertical: 4.0,
                      horizontal: 4.0,
                    ),
                    child: Column(
                      children: [
                        _buildNavTile(
                          context: context,
                          icon: Icons.psychology_rounded,
                          iconColor: const Color(0xFF3B82F6),
                          iconBgColor: const Color(0xFF3B82F6)
                              .withOpacity(isDark ? 0.2 : 0.12),
                          title: l10n.settingsApiKeysTitle,
                          subtitle: l10n.settingsApiKeysSubtitle,
                          trailingWidget: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3B82F6).withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              settings.activeAiProvider.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF3B82F6),
                              ),
                            ),
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ApiKeysManagerScreen(),
                            ),
                          ),
                          isDark: isDark,
                        ),
                        Divider(
                          height: 1,
                          color: isDark
                              ? Colors.white10
                              : const Color(0xFFE2E8F0),
                        ),
                        _buildNavTile(
                          context: context,
                          icon: Icons.mosque_rounded,
                          iconColor: isDark
                              ? Colors.cyanAccent
                              : const Color(0xFF0D9488),
                          iconBgColor: (isDark
                                  ? Colors.cyanAccent
                                  : const Color(0xFF0D9488))
                              .withOpacity(isDark ? 0.2 : 0.12),
                          title: l10n.settingsPrayerTitle,
                          subtitle: l10n.settingsPrayerSubtitle,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const PrayerSettingsScreen(),
                            ),
                          ),
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ),

                  // 3. قسم الجولات والتحديثات
                  _buildSectionHeader(l10n.settingsToursUpdatesSection, isDark),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20.0),
                    child: TourTarget(
                      id: TourTargetId.settingsToursUpdatesSection,
                      child: SolariumGlassContainer(
                        margin: EdgeInsets.zero,
                        padding: const EdgeInsets.symmetric(
                          vertical: 4.0,
                          horizontal: 4.0,
                        ),
                      child: Column(
                        children: [
                          _buildNavTile(
                            context: context,
                            icon: Icons.system_update_rounded,
                            iconColor: SiyaqColors.accentGold,
                            iconBgColor: SiyaqColors.accentGold
                                .withOpacity(isDark ? 0.2 : 0.1),
                            title: l10n.settingsCheckUpdatesTitle,
                            subtitle: l10n.settingsCheckUpdatesSubtitle,
                            trailingWidget: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: SiyaqColors.accentGold.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                l10n.checkAction,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: SiyaqColors.accentGold,
                                ),
                              ),
                            ),
                            onTap: () {
                              AppUpdateService.checkForUpdate(
                                context,
                                isManualCheck: true,
                              );
                            },
                            isDark: isDark,
                          ),
                          Divider(
                            height: 1,
                            color: isDark
                                ? Colors.white10
                                : const Color(0xFFE2E8F0),
                          ),
                          _buildNavTile(
                            context: context,
                            icon: Icons.history_edu_rounded,
                            iconColor: isDark
                                ? SiyaqColors.accentTeal
                                : const Color(0xFF0D9488),
                            iconBgColor: (isDark
                                    ? SiyaqColors.accentTeal
                                    : const Color(0xFF0D9488))
                                .withOpacity(isDark ? 0.2 : 0.12),
                            title: l10n.settingsUpdateHistoryTitle,
                            subtitle: l10n.settingsUpdateHistorySubtitle,
                            onTap: () {
                              final container = ProviderScope.containerOf(
                                context,
                                listen: false,
                              );
                              final rootContext = Navigator.of(
                                context,
                                rootNavigator: true,
                              ).overlay!.context;
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => UpdateHistoryScreen(
                                    onShowReleaseTour: (release) async {
                                      if (!rootContext.mounted) return;
                                      await TourController.startReleaseTour(
                                        rootContext,
                                        release: release,
                                        getCurrentTab: getCurrentTab ?? () => 3,
                                        onSelectTab: onSelectTab ?? (_) {},
                                        onComplete: () => container
                                            .read(cloudSyncProvider.notifier)
                                            .pushNow(),
                                      );
                                    },
                                  ),
                                ),
                              );
                            },
                            isDark: isDark,
                          ),
                          Divider(
                            height: 1,
                            color: isDark
                                ? Colors.white10
                                : const Color(0xFFE2E8F0),
                          ),
                          _buildNavTile(
                            context: context,
                            icon: Icons.explore_rounded,
                            iconColor: const Color(0xFF8B5CF6),
                            iconBgColor: const Color(0xFF8B5CF6)
                                .withOpacity(isDark ? 0.2 : 0.12),
                            title: l10n.settingsReplayTourTitle,
                            subtitle: l10n.settingsReplayTourSubtitle,
                            onTap: () {
                              final container = ProviderScope.containerOf(
                                context,
                                listen: false,
                              );
                              final rootContext = Navigator.of(
                                context,
                                rootNavigator: true,
                              ).overlay!.context;
                              TourController.startOnboardingTour(
                                rootContext,
                                getCurrentTab: getCurrentTab ?? () => 3,
                                onSelectTab: onSelectTab ?? (_) {},
                                onComplete: () => container
                                    .read(cloudSyncProvider.notifier)
                                    .pushNow(),
                              );
                            },
                            isDark: isDark,
                          ),
                          Divider(
                            height: 1,
                            color: isDark
                                ? Colors.white10
                                : const Color(0xFFE2E8F0),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12.0,
                              vertical: 8.0,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: SiyaqColors.accentGold
                                        .withOpacity(isDark ? 0.2 : 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.auto_awesome_motion_rounded,
                                    color: isDark
                                        ? SiyaqColors.accentGold
                                        : const Color(0xFFB45309),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l10n.settingsAutoWhatsNewTitle,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: isDark
                                              ? Colors.white
                                              : const Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        l10n.settingsAutoWhatsNewSubtitle,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: isDark
                                              ? SiyaqColors.darkTextSecondary
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch.adaptive(
                                  value: settings.autoShowWhatsNew,
                                  activeColor: SiyaqColors.accentGold,
                                  onChanged: (val) {
                                    ref
                                        .read(settingsProvider.notifier)
                                        .setAutoShowWhatsNew(val);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                  // 4. قسم الإعدادات العامة (اللغة + تأكيد الحذف + إعادة الضبط)
                  _buildSectionHeader(l10n.settingsGeneralSection, isDark),
                  SolariumGlassContainer(
                    margin: const EdgeInsets.only(bottom: 20.0),
                    padding: const EdgeInsets.symmetric(
                      vertical: 4.0,
                      horizontal: 4.0,
                    ),
                    child: Column(
                      children: [
                        TourTarget(
                          id: TourTargetId.settingsLanguageTile,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12.0,
                              vertical: 10.0,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0EA5E9)
                                        .withOpacity(isDark ? 0.2 : 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.translate_rounded,
                                    color: Color(0xFF0EA5E9),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l10n.settingsLanguageTitle,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: isDark
                                              ? Colors.white
                                              : const Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        l10n.settingsLanguageSubtitle,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: isDark
                                              ? SiyaqColors.darkTextSecondary
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: isMobile ? 120 : 140,
                                  child: SolariumGlassDropdown<String>(
                                    value: settings.languageCode,
                                    compact: true,
                                    borderRadius: 12,
                                    minPopupWidth: 150,
                                    items: [
                                      SolariumDropdownItem(
                                        value: 'ar',
                                        label: l10n.languageArabic,
                                      ),
                                      SolariumDropdownItem(
                                        value: 'en',
                                        label: l10n.languageEnglish,
                                      ),
                                    ],
                                    onChanged: (val) {
                                      if (val != null) {
                                        ref
                                            .read(settingsProvider.notifier)
                                            .setLanguageCode(val);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Divider(
                          height: 1,
                          color: isDark
                              ? Colors.white10
                              : const Color(0xFFE2E8F0),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12.0,
                            vertical: 8.0,
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF59E0B)
                                      .withOpacity(isDark ? 0.2 : 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.notifications_active_outlined,
                                  color: Color(0xFFF59E0B),
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.settingsConfirmDeleteTitle,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: isDark
                                            ? Colors.white
                                            : const Color(0xFF0F172A),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      l10n.settingsConfirmDeleteSubtitle,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isDark
                                            ? SiyaqColors.darkTextSecondary
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch.adaptive(
                                value: settings.confirmDeleteTasks,
                                activeColor: SiyaqColors.accentGold,
                                onChanged: (val) {
                                  ref
                                      .read(settingsProvider.notifier)
                                      .setConfirmDeleteTasks(val);
                                  SiyaqToast.show(
                                    context,
                                    val
                                        ? l10n.confirmDeleteEnabledToast
                                        : l10n.confirmDeleteDisabledToast,
                                    type: SiyaqToastType.info,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        Divider(
                          height: 1,
                          color: isDark
                              ? Colors.white10
                              : const Color(0xFFE2E8F0),
                        ),
                        _buildNavTile(
                          context: context,
                          icon: Icons.restore_rounded,
                          iconColor: const Color(0xFFEF4444),
                          iconBgColor: const Color(0xFFEF4444)
                              .withOpacity(isDark ? 0.2 : 0.1),
                          title: l10n.settingsResetTitle,
                          subtitle: l10n.settingsResetSubtitle,
                          trailingWidget: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444).withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              l10n.resetButtonLabel,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFEF4444),
                              ),
                            ),
                          ),
                          onTap: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                backgroundColor: isDark
                                    ? const Color(0xFF1E293B)
                                    : Colors.white,
                                title: Text(l10n.settingsResetTitle),
                                content: Text(l10n.resetConfirmMessage),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(ctx).pop(false),
                                    child: Text(l10n.cancelAction),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFEF4444),
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: () =>
                                        Navigator.of(ctx).pop(true),
                                    child: Text(l10n.resetButtonLabel),
                                  ),
                                ],
                              ),
                            );

                            if (confirmed == true) {
                              await ref
                                  .read(settingsProvider.notifier)
                                  .resetSettings();
                              if (context.mounted) {
                                SiyaqToast.show(
                                  context,
                                  l10n.resetSuccessToast,
                                  type: SiyaqToastType.info,
                                );
                              }
                            }
                          },
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ),

                  // كارت معلومات التطبيق والحقوق
                  SolariumGlassContainer(
                    padding: const EdgeInsets.symmetric(
                      vertical: 16.0,
                      horizontal: 16.0,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          color: isDark
                              ? SiyaqColors.accentGold
                              : const Color(0xFFB45309),
                          size: 32,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.aboutAppName,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.aboutAppVersion(
                            AppReleaseRegistry.currentVersion,
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? SiyaqColors.accentGold
                                : const Color(0xFFB45309),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.aboutAppCopyright,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? Colors.white70
                                : const Color(0xFF64748B),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 10.0, start: 4.0),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 15.5,
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white : const Color(0xFF0F172A),
        ),
      ),
    );
  }

  Widget _buildNavTile({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required bool isDark,
    Widget? trailingWidget,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? SiyaqColors.darkTextSecondary
                          : const Color(0xFF64748B),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (trailingWidget != null) ...[
              trailingWidget,
              const SizedBox(width: 6),
            ],
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}
