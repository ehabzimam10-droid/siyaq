import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/meeqaf_avatars.dart';
import '../../../core/widgets/solarium_glass_container.dart';
import '../../auth/models/user_profile.dart';
import '../../auth/providers/user_profile_provider.dart';
import '../../auth/screens/profile_screen.dart';
import '../../auth/services/cloud_sync_service.dart';
import '../../feedback/screens/feedback_screen.dart';
import '../../tours/app_release_registry.dart';
import '../../tours/tour_models.dart';
import 'notifications_settings_screen.dart';
import 'settings_sub_screens.dart';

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
    final profile = ref.watch(userProfileProvider);
    final syncState = ref.watch(cloudSyncProvider);
    final l10n = context.l10n;
    final isAr = context.isArabic;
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
                  bottom: 124.0,
                ),
                children: [
                  // 0. الحساب والملف الشخصي والمزامنة (يبقى كما هو تماماً)
                  _buildSectionHeader(l10n.settingsAccountSection, isDark),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20.0),
                    child: TourTarget(
                      id: TourTargetId.settingsProfileCard,
                      child: SolariumGlassContainer(
                        margin: EdgeInsets.zero,
                        padding: const EdgeInsets.all(6.0),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(18),
                          clipBehavior: Clip.antiAlias,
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
                                  customAvatarBase64:
                                      profile.customAvatarBase64,
                                  size: 46,
                                  borderColor: isDark
                                      ? SiyaqColors.accentGold
                                          .withValues(alpha: 0.55)
                                      : const Color(0xFFD97706)
                                          .withValues(alpha: 0.45),
                                  borderWidth: 1.5,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                    color: syncColor.withValues(alpha: 0.15),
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
                  ),

                  // 4 خيارات منظمة ونظيفة لباقي أقسام الإعدادات
                  SolariumGlassContainer(
                    margin: const EdgeInsets.only(bottom: 20.0),
                    padding: const EdgeInsets.symmetric(
                      vertical: 6.0,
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
                                : const Color(0xFFD97706),
                            iconBgColor: isDark
                                ? SiyaqColors.accentGold.withValues(alpha: 0.14)
                                : const Color(0xFFFEF3C7),
                            title: l10n.settingsSchedulesSection,
                            subtitle: isAr
                                ? 'الجداول الأسبوعية المتعددة، فترات التفعيل، وقوالب الأيام المميزة'
                                : 'Multiple weekly schedules, date ranges & special day templates',
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const SchedulesSettingsScreen(),
                                ),
                              );
                            },
                            isDark: isDark,
                          ),
                        ),
                        Divider(
                          color: isDark
                              ? Colors.white12
                              : const Color(0xFFE2E8F0),
                          indent: 64,
                        ),
                        _buildNavTile(
                          context: context,
                          icon: Icons.auto_awesome_rounded,
                          iconColor: isDark
                              ? SiyaqColors.accentTeal
                              : const Color(0xFF0D9488),
                          iconBgColor: isDark
                              ? SiyaqColors.accentTeal.withValues(alpha: 0.14)
                              : const Color(0xFFCCFBF1),
                          title: l10n.settingsAiPrayerSection,
                          subtitle: isAr
                              ? 'مفاتيح الذكاء الاصطناعي، تكيّف الصلوات وطرق حساب المواقيت'
                              : 'AI keys & models, prayer adaptation & calculation methods',
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const AiPrayerSettingsScreen(),
                              ),
                            );
                          },
                          isDark: isDark,
                        ),
                        Divider(
                          color: isDark
                              ? Colors.white12
                              : const Color(0xFFE2E8F0),
                          indent: 64,
                        ),
                        _buildNavTile(
                          context: context,
                          icon: Icons.notifications_active_rounded,
                          iconColor: isDark
                              ? const Color(0xFFFBBF24)
                              : const Color(0xFFD97706),
                          iconBgColor: isDark
                              ? const Color(0xFFFBBF24).withValues(alpha: 0.14)
                              : const Color(0xFFFEF3C7),
                          title: isAr
                              ? 'الإشعارات والتنبيهات والودجت'
                              : 'Notifications & Home Widgets',
                          subtitle: isAr
                              ? 'أصوات التنبيه المخصصة، تذكير المهام والصلوات، وودجت الشاشة الرئيسية'
                              : 'Custom alert tones, task & prayer reminders, and Home Screen widgets',
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const NotificationsSettingsScreen(),
                              ),
                            );
                          },
                          isDark: isDark,
                        ),
                        Divider(
                          color: isDark
                              ? Colors.white12
                              : const Color(0xFFE2E8F0),
                          indent: 64,
                        ),
                        TourTarget(
                          id: TourTargetId.settingsToursUpdatesSection,
                          child: _buildNavTile(
                            context: context,
                            icon: Icons.system_update_rounded,
                            iconColor: isDark
                                ? Colors.lightBlueAccent
                                : const Color(0xFF0284C7),
                            iconBgColor: isDark
                                ? Colors.lightBlueAccent
                                    .withValues(alpha: 0.14)
                                : const Color(0xFFE0F2FE),
                            title: l10n.settingsToursUpdatesSection,
                            subtitle: isAr
                                ? 'التحقق من التحديثات، سجل الإصدارات، والجولة التعريفية'
                                : 'Check updates, release history & interactive walkthroughs',
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ToursUpdatesSettingsScreen(
                                    getCurrentTab: getCurrentTab,
                                    onSelectTab: onSelectTab,
                                  ),
                                ),
                              );
                            },
                            isDark: isDark,
                          ),
                        ),
                        Divider(
                          color: isDark
                              ? Colors.white12
                              : const Color(0xFFE2E8F0),
                          indent: 64,
                        ),
                        TourTarget(
                          id: TourTargetId.settingsLanguageTile,
                          child: _buildNavTile(
                            context: context,
                            icon: Icons.tune_rounded,
                            iconColor: isDark
                                ? Colors.purpleAccent
                                : const Color(0xFF7C3AED),
                            iconBgColor: isDark
                                ? Colors.purpleAccent.withValues(alpha: 0.14)
                                : const Color(0xFFF3E8FF),
                            title: l10n.settingsGeneralSection,
                            subtitle: isAr
                                ? 'اللغة، المظهر الليلي والنهاري، تأكيد الحذف وإعادة الضبط'
                                : 'Language, theme mode, delete confirmation & reset',
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const GeneralSettingsScreen(),
                                ),
                              );
                            },
                            isDark: isDark,
                          ),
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
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const FeedbackScreen(),
                              ),
                            );
                          },
                          icon: Icon(
                            Icons.campaign_rounded,
                            size: 16,
                            color: isDark
                                ? SiyaqColors.accentGold
                                : const Color(0xFFB45309),
                          ),
                          label: Text(
                            isAr
                                ? 'صندوق الاقتراحات والإبلاغ عن المشاكل'
                                : 'Feedback & Bug Reports',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: (isDark
                                      ? SiyaqColors.accentGold
                                      : const Color(0xFFD97706))
                                  .withValues(alpha: 0.45),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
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
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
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
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
