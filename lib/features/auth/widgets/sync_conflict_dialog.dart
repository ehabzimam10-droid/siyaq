import 'package:flutter/material.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/solarium_glass_container.dart';

enum CloudSyncResolution {
  mergeBoth,
  useCloud,
  useLocal,
}

class SyncConflictDialog extends StatelessWidget {
  final int localCount;
  final int cloudCount;

  const SyncConflictDialog({
    super.key,
    required this.localCount,
    required this.cloudCount,
  });

  static Future<CloudSyncResolution> show(
    BuildContext context, {
    required int localCount,
    required int cloudCount,
  }) async {
    final result = await showDialog<CloudSyncResolution>(
      context: context,
      barrierDismissible: false,
      builder: (_) => SyncConflictDialog(
        localCount: localCount,
        cloudCount: cloudCount,
      ),
    );
    return result ?? CloudSyncResolution.mergeBoth;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final isAr = context.isArabic;

    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: SolariumGlassContainer(
          borderRadius: 28,
          padding: const EdgeInsets.all(22),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (isDark
                                  ? SiyaqColors.accentGold
                                  : const Color(0xFFB45309))
                              .withOpacity(0.16),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.cloud_sync_rounded,
                          color: isDark
                              ? SiyaqColors.accentGold
                              : const Color(0xFFB45309),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.syncConflictTitle,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.syncConflictDesc,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: isDark ? Colors.white70 : const Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _countPill(
                        isAr ? 'هذا الجهاز: $localCount' : 'Device: $localCount',
                        isDark,
                      ),
                      const SizedBox(width: 8),
                      _countPill(
                        isAr ? 'الحساب السحابي: $cloudCount' : 'Cloud: $cloudCount',
                        isDark,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _choiceTile(
                    context: context,
                    resolution: CloudSyncResolution.mergeBoth,
                    icon: Icons.merge_type_rounded,
                    color: isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488),
                    title: l10n.syncConflictMergeTitle,
                    subtitle: l10n.syncConflictMergeDesc,
                    isDark: isDark,
                    recommended: true,
                  ),
                  const SizedBox(height: 10),
                  _choiceTile(
                    context: context,
                    resolution: CloudSyncResolution.useCloud,
                    icon: Icons.cloud_download_rounded,
                    color: const Color(0xFF3B82F6),
                    title: l10n.syncConflictCloudTitle,
                    subtitle: l10n.syncConflictCloudDesc,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 10),
                  _choiceTile(
                    context: context,
                    resolution: CloudSyncResolution.useLocal,
                    icon: Icons.cloud_upload_rounded,
                    color: isDark ? SiyaqColors.accentGold : const Color(0xFFD97706),
                    title: l10n.syncConflictLocalTitle,
                    subtitle: l10n.syncConflictLocalDesc,
                    isDark: isDark,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _countPill(String text, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: isDark ? Colors.white70 : const Color(0xFF334155),
        ),
      ),
    );
  }

  Widget _choiceTile({
    required BuildContext context,
    required CloudSyncResolution resolution,
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required bool isDark,
    bool recommended = false,
  }) {
    return InkWell(
      onTap: () => Navigator.of(context).pop(resolution),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: recommended
              ? color.withOpacity(isDark ? 0.14 : 0.08)
              : (isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF8FAFC)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: recommended
                ? color.withOpacity(0.6)
                : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
            width: recommended ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withOpacity(isDark ? 0.2 : 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.35,
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
