import 'package:flutter/material.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/floating_app_bar.dart';
import '../../../core/widgets/fluid_background.dart';
import '../../../core/widgets/solarium_glass_container.dart';
import '../app_release_registry.dart';
import '../tour_models.dart';

class UpdateHistoryScreen extends StatefulWidget {
  final Future<void> Function(AppReleaseEntry release) onShowReleaseTour;

  const UpdateHistoryScreen({
    super.key,
    required this.onShowReleaseTour,
  });

  @override
  State<UpdateHistoryScreen> createState() => _UpdateHistoryScreenState();
}

class _UpdateHistoryScreenState extends State<UpdateHistoryScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final isAr = context.isArabic;
    final releases = AppReleaseRegistry.releasesNewestFirst;

    return FluidBackground(
      isDark: isDark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: FloatingAppBar(
          scrollController: _scrollController,
          showBackButton: true,
          title: Text(
            l10n.updateHistoryTitle,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView(
                controller: _scrollController,
                padding: EdgeInsets.fromLTRB(
                  16,
                  MediaQuery.of(context).padding.top + 92,
                  16,
                  36,
                ),
                children: [
                  SolariumGlassContainer(
                    padding: const EdgeInsets.all(16),
                    borderRadius: 22,
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: (isDark
                                    ? SiyaqColors.accentGold
                                    : const Color(0xFFD97706))
                                .withOpacity(0.16),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.history_edu_rounded,
                            color: isDark
                                ? SiyaqColors.accentGold
                                : const Color(0xFFB45309),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l10n.updateHistorySubtitle,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (final release in releases)
                    SolariumGlassContainer(
                      padding: const EdgeInsets.all(18),
                      borderRadius: 24,
                      margin: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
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
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'v${release.version}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: isDark
                                        ? SiyaqColors.accentGold
                                        : const Color(0xFFB45309),
                                  ),
                                ),
                              ),
                              if (release.version ==
                                  AppReleaseRegistry.currentVersion) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (isDark
                                            ? SiyaqColors.accentTeal
                                            : const Color(0xFF0D9488))
                                        .withOpacity(0.16),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    l10n.updateHistoryCurrentBadge,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? SiyaqColors.accentTeal
                                          : const Color(0xFF0D9488),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            release.title(isArabic: isAr),
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (final bullet in release.bullets(isArabic: isAr))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                      bullet,
                                      style: TextStyle(
                                        fontSize: 13,
                                        height: 1.45,
                                        color: isDark
                                            ? Colors.white70
                                            : const Color(0xFF334155),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 10),
                          if (release.hasTour)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  Navigator.of(context).pop();
                                  await Future<void>.delayed(
                                    const Duration(milliseconds: 340),
                                  );
                                  await widget.onShowReleaseTour(release);
                                },
                                icon: const Icon(Icons.explore_rounded, size: 17),
                                label: Text(l10n.updateHistoryShowTourBtn),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isDark
                                      ? SiyaqColors.accentGold
                                      : const Color(0xFFD97706),
                                  foregroundColor: isDark
                                      ? const Color(0xFF0F172A)
                                      : Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            )
                          else
                            Text(
                              l10n.updateHistoryTextOnlyNote,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontStyle: FontStyle.italic,
                                color: isDark
                                    ? Colors.white38
                                    : const Color(0xFF64748B),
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
}
