import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/models/user_profile.dart';
import '../../features/auth/providers/user_profile_provider.dart';
import '../../features/auth/screens/profile_screen.dart';
import '../../features/auth/services/cloud_sync_service.dart';
import '../localization/l10n_ext.dart';
import '../theme/colors.dart';
import 'meeqaf_avatars.dart';

class AvatarWidget extends ConsumerWidget {
  final double size;

  const AvatarWidget({super.key, this.size = 40.0});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final syncState = ref.watch(cloudSyncProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveSync = profile.isSignedIn ? syncState : SyncStatus.guest;

    final Color dotColor = switch (effectiveSync) {
      SyncStatus.synced => const Color(0xFF10B981),
      SyncStatus.syncing => SiyaqColors.accentGold,
      SyncStatus.offline => const Color(0xFFF59E0B),
      SyncStatus.guest =>
        isDark ? Colors.white38 : const Color(0xFF94A3B8),
    };

    final double dotSize = (size * 0.28).clamp(10.0, 13.0);

    return Tooltip(
      message: context.l10n.profileTitle,
      child: SizedBox(
        width: size,
        height: size,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
            customBorder: const CircleBorder(),
            child: Stack(
              clipBehavior: Clip.none,
              fit: StackFit.expand,
              children: [
                MeeqafAvatarPreview(
                  avatarIndex: profile.avatarIndex,
                  customAvatarBase64: profile.customAvatarBase64,
                  size: size,
                  borderColor: isDark
                      ? SiyaqColors.accentGold.withOpacity(0.6)
                      : const Color(0xFFCBD5E1),
                  borderWidth: 1.5,
                ),
                PositionedDirectional(
                  bottom: -1,
                  end: -1,
                  child: Container(
                    width: dotSize,
                    height: dotSize,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark ? const Color(0xFF0F172A) : Colors.white,
                        width: 1.8,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
