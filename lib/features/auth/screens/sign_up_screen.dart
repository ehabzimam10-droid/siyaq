import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/floating_app_bar.dart';
import '../../../core/widgets/fluid_background.dart';
import '../../../core/widgets/meeqaf_avatars.dart';
import '../../../core/widgets/siyaq_toast.dart';
import '../../../core/widgets/solarium_glass_container.dart';
import '../providers/user_profile_provider.dart';
import '../services/auth_service.dart';
import '../services/cloud_sync_service.dart';

/// Dedicated Sign-Up screen with Quick Google registration plus Email onboarding
/// (basic required fields + optional lightweight bio & avatar picker).
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  static const List<int> _quickAvatarIndices = [0, 10, 11, 20, 22, 30, 40, 42];

  final ScrollController _scrollController = ScrollController();
  late final TextEditingController _nameController;
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  late final TextEditingController _bioController;

  late int _selectedAvatarIndex;
  String? _customAvatarBase64;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isBusy = false;
  bool _isUploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(userProfileProvider);
    final initialName = (profile.displayName != 'مستخدم ميقاف' &&
            profile.displayName != 'Meeqaf User')
        ? profile.displayName
        : '';
    _nameController = TextEditingController(text: initialName);
    _bioController = TextEditingController(text: profile.bio ?? '');
    _selectedAvatarIndex = profile.avatarIndex;
    _customAvatarBase64 = profile.customAvatarBase64;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _handleQuickGoogleSignUp() async {
    setState(() => _isBusy = true);
    try {
      final cred = await AuthService.signInWithGoogle();
      final user = cred.user;
      if (user != null && mounted) {
        await ref
            .read(cloudSyncProvider.notifier)
            .reconcileAfterSignIn(context, user);
        if (mounted) {
          SiyaqToast.show(
            context,
            context.l10n.settingsProfileSubtitleSignedIn,
            type: SiyaqToastType.success,
          );
          Navigator.of(context).pop(true);
        }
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
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _pickCustomPhoto() async {
    setState(() => _isUploadingPhoto = true);
    try {
      final dataUrl = await AvatarImageProcessor.pickAndCompressAvatar();
      if (dataUrl != null && mounted) {
        setState(() => _customAvatarBase64 = dataUrl);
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
      if (mounted) setState(() => _isUploadingPhoto = false);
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

  Future<void> _openFullAvatarPicker() async {
    AvatarCategory sheetCategory =
        MeeqafAvatars.specFor(_selectedAvatarIndex).category;
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final accent =
            isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final avatars = MeeqafAvatars.byCategory(sheetCategory);
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SolariumGlassContainer(
                  borderRadius: 28,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        ctx.l10n.profileAvatarSectionTitle,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: AvatarCategory.values.map((cat) {
                            final selected = sheetCategory == cat;
                            return Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: ChoiceChip(
                                label: Text(_categoryLabel(ctx, cat)),
                                selected: selected,
                                selectedColor: accent,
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
                                onSelected: (_) => setSheetState(
                                  () => sheetCategory = cat,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 64,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                        ),
                        itemCount: avatars.length,
                        itemBuilder: (_, i) {
                          final spec = avatars[i];
                          final isSelected = _customAvatarBase64 == null &&
                              _selectedAvatarIndex == spec.index;
                          return InkWell(
                            borderRadius: BorderRadius.circular(36),
                            onTap: () => Navigator.of(ctx).pop(spec.index),
                            child: Container(
                              padding: EdgeInsets.all(isSelected ? 3 : 0),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: isSelected
                                    ? Border.all(color: accent, width: 2.5)
                                    : null,
                              ),
                              child: MeeqafAvatarPreview(
                                avatarIndex: spec.index,
                                size: 52,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedAvatarIndex = picked;
        _customAvatarBase64 = null;
      });
    }
  }

  Future<void> _handleEmailSignUp() async {
    final l10n = context.l10n;
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final pass = _passwordController.text;
    final confirm = _confirmController.text;
    final bio = _bioController.text.trim();

    if (name.isEmpty) {
      SiyaqToast.show(
        context,
        l10n.authNameRequiredToast,
        type: SiyaqToastType.warning,
      );
      return;
    }
    if (email.isEmpty || pass.isEmpty) {
      SiyaqToast.show(
        context,
        context.isArabic
            ? 'يرجى إدخال البريد الإلكتروني وكلمة المرور'
            : 'Please enter both email and password',
        type: SiyaqToastType.warning,
      );
      return;
    }
    if (pass.length < 6) {
      SiyaqToast.show(
        context,
        l10n.authPasswordTooShortToast,
        type: SiyaqToastType.warning,
      );
      return;
    }
    if (pass != confirm) {
      SiyaqToast.show(
        context,
        l10n.authPasswordMismatchToast,
        type: SiyaqToastType.warning,
      );
      return;
    }

    setState(() => _isBusy = true);
    try {
      final cred = await AuthService.signUpWithEmail(
        email: email,
        password: pass,
        displayName: name,
      );
      final profileNotifier = ref.read(userProfileProvider.notifier);
      await profileNotifier.updateProfileInfo(displayName: name, bio: bio);
      if (_customAvatarBase64 != null) {
        await profileNotifier.setCustomAvatarBase64(_customAvatarBase64);
      } else {
        await profileNotifier.setAvatarIndex(_selectedAvatarIndex);
      }

      final user = cred.user;
      if (user != null && mounted) {
        await ref
            .read(cloudSyncProvider.notifier)
            .reconcileAfterSignIn(context, user);
        _passwordController.clear();
        _confirmController.clear();
        if (mounted) {
          SiyaqToast.show(
            context,
            l10n.settingsProfileSubtitleSignedIn,
            type: SiyaqToastType.success,
          );
          Navigator.of(context).pop(true);
        }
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
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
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
            l10n.authCreateAccountTitle,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Quick Google Registration
                    SolariumGlassContainer(
                      padding: const EdgeInsets.all(20),
                      borderRadius: 24,
                      margin: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.authCreateAccountSubtitle,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: isDark
                                  ? Colors.white70
                                  : const Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed:
                                _isBusy ? null : _handleQuickGoogleSignUp,
                            icon: const Icon(Icons.login_rounded),
                            label: Text(
                              l10n.authQuickGoogleSignUp,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14.5,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                              foregroundColor: isDark
                                  ? const Color(0xFF0F172A)
                                  : Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Divider(
                              color: isDark
                                  ? Colors.white12
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          Flexible(
                            flex: 4,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Text(
                                l10n.authOrEmailSignUp,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? Colors.white60
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Divider(
                              color: isDark
                                  ? Colors.white12
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // 2. Basic Required Account Fields
                    SolariumGlassContainer(
                      padding: const EdgeInsets.all(20),
                      borderRadius: 24,
                      margin: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _nameController,
                            textInputAction: TextInputAction.next,
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                            decoration: InputDecoration(
                              labelText: l10n.profileDisplayNameLabel,
                              prefixIcon: const Icon(
                                Icons.badge_outlined,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                            decoration: InputDecoration(
                              labelText: l10n.authEmailLabel,
                              prefixIcon: const Icon(Icons.email_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.next,
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                            decoration: InputDecoration(
                              labelText: l10n.authPasswordLabel,
                              prefixIcon:
                                  const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _confirmController,
                            obscureText: _obscureConfirm,
                            textInputAction: TextInputAction.next,
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                            decoration: InputDecoration(
                              labelText: l10n.authConfirmPasswordLabel,
                              prefixIcon:
                                  const Icon(Icons.lock_reset_rounded),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirm
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () => setState(
                                  () => _obscureConfirm = !_obscureConfirm,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 3. Optional Quick Setup (Avatar + Bio)
                    SolariumGlassContainer(
                      padding: const EdgeInsets.all(20),
                      borderRadius: 24,
                      margin: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.authOptionalSectionTitle,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              MeeqafAvatarPreview(
                                avatarIndex: _selectedAvatarIndex,
                                customAvatarBase64: _customAvatarBase64,
                                size: 52,
                                borderColor: primaryAccent,
                                borderWidth: 2,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  l10n.authChooseAvatarLabel,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? Colors.white70
                                        : const Color(0xFF334155),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: _quickAvatarIndices.map((idx) {
                                final isSelected = _customAvatarBase64 == null &&
                                    _selectedAvatarIndex == idx;
                                return Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: 8,
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(28),
                                    onTap: () => setState(() {
                                      _selectedAvatarIndex = idx;
                                      _customAvatarBase64 = null;
                                    }),
                                    child: Container(
                                      padding: EdgeInsets.all(
                                        isSelected ? 2.5 : 0,
                                      ),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: isSelected
                                            ? Border.all(
                                                color: primaryAccent,
                                                width: 2,
                                              )
                                            : null,
                                      ),
                                      child: MeeqafAvatarPreview(
                                        avatarIndex: idx,
                                        size: 42,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed:
                                    _isBusy ? null : _openFullAvatarPicker,
                                icon: const Icon(
                                  Icons.grid_view_rounded,
                                  size: 16,
                                ),
                                label: Text(l10n.authBrowseAllAvatarsBtn),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: primaryAccent,
                                  side: BorderSide(
                                    color: primaryAccent.withOpacity(0.5),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _isBusy || _isUploadingPhoto
                                    ? null
                                    : _pickCustomPhoto,
                                icon: _isUploadingPhoto
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.add_photo_alternate_outlined,
                                        size: 16,
                                      ),
                                label: Text(l10n.profileUploadPhotoBtn),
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
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _bioController,
                            maxLines: 2,
                            maxLength: 160,
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                            decoration: InputDecoration(
                              labelText: l10n.profileBioLabel,
                              hintText: l10n.profileBioHint,
                              prefixIcon: const Icon(Icons.edit_note_rounded),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 4. Create Account Button + Back to Sign In
                    ElevatedButton(
                      onPressed: _isBusy ? null : _handleEmailSignUp,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryAccent,
                        foregroundColor: isDark
                            ? const Color(0xFF0F172A)
                            : Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _isBusy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              l10n.authCreateAndStartBtn,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15.5,
                              ),
                            ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _isBusy
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: Text(
                        l10n.authToggleToSignIn,
                        style: TextStyle(
                          color: isDark
                              ? Colors.white70
                              : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
