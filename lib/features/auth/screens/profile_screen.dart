import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/floating_app_bar.dart';
import '../../../core/widgets/fluid_background.dart';
import '../../../core/widgets/meeqaf_avatars.dart';
import '../../../core/widgets/siyaq_toast.dart';
import '../../../core/widgets/solarium_glass_container.dart';
import '../../dashboard/providers/schedule_provider.dart';
import '../models/user_profile.dart';
import '../providers/user_profile_provider.dart';
import '../services/auth_service.dart';
import '../services/cloud_sync_service.dart';
import 'sign_in_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final ScrollController _scrollController = ScrollController();

  AvatarCategory _selectedCategory = AvatarCategory.celestial;
  bool _isAuthBusy = false;
  bool _isUploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(userProfileProvider);
    _selectedCategory = MeeqafAvatars.specFor(profile.avatarIndex).category;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _showEditProfileSheet(UserProfile profile) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _EditProfileSheet(
        initialName: profile.displayName,
        initialBio: profile.bio ?? '',
      ),
    );
    if (saved == true && mounted) {
      SiyaqToast.show(
        context,
        context.l10n.profileSavedToast,
        type: SiyaqToastType.success,
      );
    }
  }

  Future<void> _openSignInScreen() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const SignInScreen()),
    );
  }

  Future<void> _uploadCustomAvatar() async {
    setState(() => _isUploadingAvatar = true);
    try {
      final dataUrl = await AvatarImageProcessor.pickAndCompressAvatar();
      if (dataUrl != null) {
        await ref
            .read(userProfileProvider.notifier)
            .setCustomAvatarBase64(dataUrl);
        if (mounted) {
          SiyaqToast.show(
            context,
            context.l10n.profilePhotoUpdatedToast,
            type: SiyaqToastType.success,
          );
        }
      }
    } catch (_) {
      if (mounted) {
        SiyaqToast.show(
          context,
          context.isArabic
              ? 'تعذر معالجة الصورة المختارة'
              : 'Failed to process selected image',
          type: SiyaqToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingAvatar = false);
    }
  }

  Future<void> _handleSignOut() async {
    setState(() => _isAuthBusy = true);
    try {
      await ref.read(cloudSyncProvider.notifier).signOutAndIsolate();
      if (mounted) {
        SiyaqToast.show(
          context,
          context.l10n.authSignedOutToast,
          type: SiyaqToastType.info,
        );
      }
    } finally {
      if (mounted) setState(() => _isAuthBusy = false);
    }
  }

  Future<void> _handleDeleteAccount() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(l10n.authDeleteConfirmTitle),
        content: Text(l10n.authDeleteConfirmDesc),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancelAction),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.deleteAction),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isAuthBusy = true);
    try {
      await ref.read(cloudSyncProvider.notifier).deleteAccountAndReset();
      if (mounted) {
        SiyaqToast.show(
          context,
          l10n.authSignedOutToast,
          type: SiyaqToastType.info,
        );
      }
    } on AuthExceptionMessage catch (e) {
      if (mounted) {
        SiyaqToast.show(
          context,
          e.resolve(isArabic: context.isArabic),
          type: SiyaqToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isAuthBusy = false);
    }
  }

  String _categoryLabel(BuildContext context, AvatarCategory cat) {
    final l10n = context.l10n;
    switch (cat) {
      case AvatarCategory.celestial:
        return l10n.avatarCatCelestial;
      case AvatarCategory.geometry:
        return l10n.avatarCatGeometry;
      case AvatarCategory.nature:
        return l10n.avatarCatNature;
      case AvatarCategory.neon:
        return l10n.avatarCatNeon;
      case AvatarCategory.emblems:
        return l10n.avatarCatEmblems;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final profile = ref.watch(userProfileProvider);
    final syncState = ref.watch(cloudSyncProvider);
    final scheduleState = ref.watch(scheduleProvider);
    final selectedDate = ref.watch(selectedDateProvider);

    final effectiveSyncStatus = profile.isSignedIn ? syncState : SyncStatus.guest;
    final Color syncColor;
    final String syncLabel;
    final IconData syncIcon;
    switch (effectiveSyncStatus) {
      case SyncStatus.synced:
        syncColor = isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488);
        syncLabel = l10n.profileSyncConnected;
        syncIcon = Icons.cloud_done_rounded;
        break;
      case SyncStatus.syncing:
        syncColor = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);
        syncLabel = l10n.profileSyncSyncing;
        syncIcon = Icons.cloud_sync_rounded;
        break;
      case SyncStatus.offline:
        syncColor = const Color(0xFFF59E0B);
        syncLabel = l10n.profileSyncOffline;
        syncIcon = Icons.cloud_off_rounded;
        break;
      case SyncStatus.guest:
        syncColor = isDark ? Colors.white60 : const Color(0xFF64748B);
        syncLabel = l10n.profileGuestMode;
        syncIcon = Icons.person_outline_rounded;
        break;
    }

    final int routineCount = scheduleState.allTasks
        .where((t) => t.taskType == 'weekly_routine' || t.taskType == 'ramadan')
        .length;
    final int specialCount =
        scheduleState.allTasks.where((t) => t.taskType == 'special_day').length;
    final int todaySingleCount = scheduleState.allTasks
        .where(
          (t) =>
              t.taskType == 'single_date' &&
              t.startTime.year == selectedDate.year &&
              t.startTime.month == selectedDate.month &&
              t.startTime.day == selectedDate.day,
        )
        .length;

    final primaryAccent =
        isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);

    return FluidBackground(
      isDark: isDark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: FloatingAppBar(
          scrollController: _scrollController,
          showBackButton: true,
          title: Text(
            l10n.profileTitle,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                children: [
                  // 1. Sleek Hero Card (Name, Bio, Edit Button, Account Actions / Sign-In CTA)
                  SolariumGlassContainer(
                    padding: const EdgeInsets.all(20),
                    borderRadius: 26,
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Tooltip(
                              message: l10n.profileAvatarSectionTitle,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(42),
                                onTap: _showAvatarStudioSheet,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    MeeqafAvatarPreview(
                                      avatarIndex: profile.avatarIndex,
                                      customAvatarBase64:
                                          profile.customAvatarBase64,
                                      size: 72,
                                      borderColor: primaryAccent,
                                      borderWidth: 2.5,
                                    ),
                                    PositionedDirectional(
                                      end: -2,
                                      bottom: -2,
                                      child: Container(
                                        padding: const EdgeInsets.all(5),
                                        decoration: BoxDecoration(
                                          color: primaryAccent,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: isDark
                                                ? const Color(0xFF0F172A)
                                                : Colors.white,
                                            width: 2,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.camera_alt_rounded,
                                          size: 12,
                                          color: isDark
                                              ? const Color(0xFF0F172A)
                                              : Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          profile.displayName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: isDark
                                                ? Colors.white
                                                : const Color(0xFF0F172A),
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: l10n.profileEditTitle,
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () =>
                                            _showEditProfileSheet(profile),
                                        icon: Icon(
                                          Icons.edit_outlined,
                                          size: 18,
                                          color: primaryAccent,
                                        ),
                                      ),
                                      if (profile.isSignedIn) ...[
                                        IconButton(
                                          tooltip: l10n.profileSyncNowBtn,
                                          visualDensity: VisualDensity.compact,
                                          onPressed: _isAuthBusy
                                              ? null
                                              : () => ref
                                                  .read(cloudSyncProvider
                                                      .notifier)
                                                  .pushNow(),
                                          icon: Icon(
                                            Icons.sync_rounded,
                                            size: 19,
                                            color: primaryAccent,
                                          ),
                                        ),
                                        PopupMenuButton<String>(
                                          tooltip: l10n.profileMoreMenuTooltip,
                                          enabled: !_isAuthBusy,
                                          color: isDark
                                              ? const Color(0xFF1E293B)
                                              : Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                          ),
                                          icon: Icon(
                                            Icons.more_vert_rounded,
                                            size: 20,
                                            color: isDark
                                                ? Colors.white70
                                                : const Color(0xFF475569),
                                          ),
                                          onSelected: (value) {
                                            if (value == 'sync') {
                                              ref
                                                  .read(cloudSyncProvider
                                                      .notifier)
                                                  .pushNow();
                                            } else if (value == 'signout') {
                                              _handleSignOut();
                                            } else if (value == 'delete') {
                                              _handleDeleteAccount();
                                            }
                                          },
                                          itemBuilder: (ctx) => [
                                            PopupMenuItem(
                                              value: 'sync',
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.cloud_upload_outlined,
                                                    size: 18,
                                                    color: primaryAccent,
                                                  ),
                                                  const SizedBox(width: 10),
                                                  Text(
                                                    l10n.profileSyncNowBtn,
                                                    style: TextStyle(
                                                      color: isDark
                                                          ? Colors.white
                                                          : const Color(
                                                              0xFF0F172A,
                                                            ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            PopupMenuItem(
                                              value: 'signout',
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.logout_rounded,
                                                    size: 18,
                                                    color: isDark
                                                        ? Colors.white70
                                                        : const Color(
                                                            0xFF334155,
                                                          ),
                                                  ),
                                                  const SizedBox(width: 10),
                                                  Text(
                                                    l10n.authSignOutBtn,
                                                    style: TextStyle(
                                                      color: isDark
                                                          ? Colors.white
                                                          : const Color(
                                                              0xFF0F172A,
                                                            ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            PopupMenuItem(
                                              value: 'delete',
                                              child: Row(
                                                children: [
                                                  const Icon(
                                                    Icons
                                                        .delete_forever_rounded,
                                                    size: 18,
                                                    color: Color(0xFFEF4444),
                                                  ),
                                                  const SizedBox(width: 10),
                                                  Text(
                                                    l10n.authDeleteAccountBtn,
                                                    style: const TextStyle(
                                                      color: Color(0xFFEF4444),
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (profile.bio != null &&
                                      profile.bio!.trim().isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      profile.bio!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        height: 1.35,
                                        color: isDark
                                            ? Colors.white70
                                            : const Color(0xFF475569),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 4),
                                  Text(
                                    profile.isSignedIn
                                        ? (profile.email ?? '')
                                        : l10n.profileGuestMode,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark
                                          ? Colors.white60
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: syncColor.withOpacity(0.14),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: syncColor.withOpacity(0.45),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          syncIcon,
                                          size: 14,
                                          color: syncColor,
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            syncLabel,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: syncColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (!profile.isSignedIn) ...[
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _openSignInScreen,
                            icon: const Icon(Icons.login_rounded, size: 19),
                            label: Text(
                              l10n.profileSignInHeroBtn,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14.5,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryAccent,
                              foregroundColor: isDark
                                  ? const Color(0xFF0F172A)
                                  : Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // 2. Quick Stats + Commitment Points (Coming Soon)
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          l10n.profileStatTodayTasks,
                          '$todaySingleCount',
                          Icons.today_rounded,
                          primaryAccent,
                          isDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildStatCard(
                          l10n.profileStatRoutines,
                          '$routineCount',
                          Icons.repeat_rounded,
                          isDark
                              ? SiyaqColors.accentTeal
                              : const Color(0xFF0D9488),
                          isDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildStatCard(
                          l10n.profileStatTemplates,
                          '$specialCount',
                          Icons.auto_awesome_rounded,
                          const Color(0xFF8B5CF6),
                          isDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  SolariumGlassContainer(
                    padding: const EdgeInsets.all(18),
                    borderRadius: 24,
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: (isDark
                                    ? SiyaqColors.accentGold
                                    : const Color(0xFFB45309))
                                .withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.workspace_premium_rounded,
                            color: isDark
                                ? SiyaqColors.accentGold
                                : const Color(0xFFB45309),
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      l10n.profileCommitmentTitle,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: isDark
                                            ? Colors.white
                                            : const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: (isDark
                                              ? SiyaqColors.accentTeal
                                              : const Color(0xFF0D9488))
                                          .withOpacity(0.16),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      l10n.profileCommitmentSoon,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: isDark
                                            ? SiyaqColors.accentTeal
                                            : const Color(0xFF0D9488),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.profileCommitmentDesc,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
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
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Opens the 50-avatar & custom photo picker sheet when tapping the avatar.
  Future<void> _showAvatarStudioSheet() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAccent =
        isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) => Consumer(
          builder: (ctx, sheetRef, _) {
            final l10n = ctx.l10n;
            final profile = sheetRef.watch(userProfileProvider);
            final categoryAvatars = MeeqafAvatars.byCategory(_selectedCategory);

            return DraggableScrollableSheet(
              initialChildSize: 0.72,
              minChildSize: 0.45,
              maxChildSize: 0.92,
              expand: false,
              builder: (_, scrollCtrl) {
                return Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFA0E1524) : Colors.white,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.16)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white24 : Colors.black12,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.profileAvatarSectionTitle,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(sheetCtx).pop(),
                            icon: Icon(
                              Icons.close_rounded,
                              color: isDark
                                  ? Colors.white70
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _isUploadingAvatar
                                ? null
                                : () async {
                                    await _uploadCustomAvatar();
                                  },
                            icon: _isUploadingAvatar
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.add_photo_alternate_outlined,
                                    size: 18,
                                  ),
                            label: Text(l10n.profileUploadPhotoBtn),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: isDark
                                  ? SiyaqColors.accentGold
                                  : const Color(0xFFB45309),
                              side: BorderSide(
                                color: primaryAccent.withValues(alpha: 0.55),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          if (profile.customAvatarBase64 != null)
                            TextButton.icon(
                              onPressed: () => sheetRef
                                  .read(userProfileProvider.notifier)
                                  .setCustomAvatarBase64(null),
                              icon: const Icon(
                                Icons.auto_awesome_rounded,
                                size: 17,
                              ),
                              label: Text(l10n.profileRemovePhotoBtn),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: AvatarCategory.values.map((cat) {
                            final selected = _selectedCategory == cat;
                            return Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: ChoiceChip(
                                label: Text(_categoryLabel(ctx, cat)),
                                selected: selected,
                                selectedColor: isDark
                                    ? SiyaqColors.accentGold
                                    : const Color(0xFFB45309),
                                backgroundColor: isDark
                                    ? const Color(0xFF1E293B)
                                    : const Color(0xFFF1F5F9),
                                labelStyle: TextStyle(
                                  fontSize: 12,
                                  fontWeight: selected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: selected
                                      ? (isDark
                                          ? const Color(0xFF0F172A)
                                          : Colors.white)
                                      : (isDark
                                          ? Colors.white70
                                          : const Color(0xFF334155)),
                                ),
                                onSelected: (_) {
                                  if (mounted) {
                                    setState(() => _selectedCategory = cat);
                                  }
                                  setSheetState(() {});
                                },
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: GridView.builder(
                          controller: scrollCtrl,
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 68,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                          ),
                          itemCount: categoryAvatars.length,
                          itemBuilder: (_, i) {
                            final spec = categoryAvatars[i];
                            final isSelected =
                                profile.customAvatarBase64 == null &&
                                    profile.avatarIndex == spec.index;
                            return Semantics(
                              button: true,
                              label: 'Avatar ${spec.index + 1}',
                              child: InkWell(
                                borderRadius: BorderRadius.circular(40),
                                onTap: () => sheetRef
                                    .read(userProfileProvider.notifier)
                                    .setAvatarIndex(spec.index),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: EdgeInsets.all(isSelected ? 3 : 0),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: isSelected
                                        ? Border.all(
                                            color: primaryAccent,
                                            width: 2.5,
                                          )
                                        : null,
                                  ),
                                  child: MeeqafAvatarPreview(
                                    avatarIndex: spec.index,
                                    size: 56,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
          ),
        );
      },
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
    bool isDark,
  ) {
    return SolariumGlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      borderRadius: 20,
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: isDark ? Colors.white60 : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  final String initialName;
  final String initialBio;

  const _EditProfileSheet({
    required this.initialName,
    required this.initialBio,
  });

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _bioCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _bioCtrl = TextEditingController(text: widget.initialBio);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final cleanName = _nameCtrl.text.trim();
    if (cleanName.isEmpty) {
      SiyaqToast.show(
        context,
        l10n.authNameRequiredToast,
        type: SiyaqToastType.warning,
      );
      return;
    }
    await ref.read(userProfileProvider.notifier).updateProfileInfo(
          displayName: cleanName,
          bio: _bioCtrl.text.trim(),
        );
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final accent = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: SolariumGlassContainer(
            borderRadius: 28,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.profileEditTitle,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _nameCtrl,
                  autofocus: true,
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.profileDisplayNameLabel,
                    prefixIcon: const Icon(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bioCtrl,
                  maxLines: 2,
                  maxLength: 160,
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.profileBioLabel,
                    hintText: l10n.profileBioHint,
                    prefixIcon: const Icon(Icons.edit_note_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: Text(l10n.cancelAction),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: isDark
                              ? const Color(0xFF0F172A)
                              : Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          l10n.apiSaveBtn,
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
      ),
    );
  }
}
