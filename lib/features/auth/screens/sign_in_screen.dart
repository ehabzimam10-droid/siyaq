import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/floating_app_bar.dart';
import '../../../core/widgets/fluid_background.dart';
import '../../../core/widgets/siyaq_toast.dart';
import '../../../core/widgets/solarium_glass_container.dart';
import '../services/auth_service.dart';
import '../services/cloud_sync_service.dart';
import 'sign_up_screen.dart';

/// Dedicated Sign-In screen featuring provider cards with smooth expandable email login.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _emailExpanded = false;
  bool _obscurePassword = true;
  bool _isBusy = false;

  @override
  void dispose() {
    _scrollController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleGoogleSignIn() async {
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

  Future<void> _handleEmailSignIn() async {
    final email = _emailController.text.trim();
    final pass = _passwordController.text;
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

    setState(() => _isBusy = true);
    try {
      final cred = await AuthService.signInWithEmail(
        email: email,
        password: pass,
      );
      final user = cred.user;
      if (user != null && mounted) {
        await ref
            .read(cloudSyncProvider.notifier)
            .reconcileAfterSignIn(context, user);
        _passwordController.clear();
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

  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      SiyaqToast.show(
        context,
        context.isArabic
            ? 'اكتب بريدك الإلكتروني أولاً لنرسل لك رابط الاستعادة'
            : 'Enter your email address first to receive the reset link',
        type: SiyaqToastType.warning,
      );
      return;
    }

    setState(() => _isBusy = true);
    try {
      await AuthService.sendPasswordResetEmail(email);
      if (mounted) {
        SiyaqToast.show(
          context,
          context.l10n.authResetSentToast,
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
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _openSignUpScreen() async {
    final signedUp = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const SignUpScreen()),
    );
    if (signedUp == true && mounted) {
      Navigator.of(context).pop(true);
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
            l10n.authScreenTitle,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Sleek Welcome Banner Card
                    SolariumGlassContainer(
                      padding: const EdgeInsets.all(24),
                      borderRadius: 28,
                      margin: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        children: [
                          Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: primaryAccent.withOpacity(0.14),
                              border: Border.all(
                                color: primaryAccent.withOpacity(0.45),
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              Icons.cloud_sync_rounded,
                              color: primaryAccent,
                              size: 30,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            l10n.authWelcomeHeadline,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.authCardSignInSubtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: isDark
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 22),

                          // Provider 1: Google Sign-In
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _isBusy ? null : _handleGoogleSignIn,
                              icon: const Icon(Icons.login_rounded),
                              label: Text(
                                l10n.authContinueGoogle,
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
                                padding: const EdgeInsets.symmetric(vertical: 15),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Divider
                          Row(
                            children: [
                              Expanded(
                                child: Divider(
                                  color: isDark
                                      ? Colors.white12
                                      : const Color(0xFFE2E8F0),
                                ),
                              ),
                              Flexible(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Text(
                                    l10n.authOrDivider,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark
                                          ? Colors.white54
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
                          const SizedBox(height: 14),

                          // Provider 2: Expandable Email & Password Option
                          Container(
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withOpacity(0.04)
                                  : Colors.white.withOpacity(0.55),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: _emailExpanded
                                    ? primaryAccent.withOpacity(0.6)
                                    : (isDark
                                        ? Colors.white12
                                        : const Color(0xFFE2E8F0)),
                              ),
                            ),
                            child: Column(
                              children: [
                                InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: _isBusy
                                      ? null
                                      : () => setState(
                                            () => _emailExpanded =
                                                !_emailExpanded,
                                          ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 15,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.email_outlined,
                                          size: 20,
                                          color: _emailExpanded
                                              ? primaryAccent
                                              : (isDark
                                                  ? Colors.white70
                                                  : const Color(0xFF334155)),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            l10n.authSignInWithEmailOption,
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w600,
                                              color: isDark
                                                  ? Colors.white
                                                  : const Color(0xFF0F172A),
                                            ),
                                          ),
                                        ),
                                        AnimatedRotation(
                                          turns: _emailExpanded ? 0.5 : 0.0,
                                          duration: const Duration(
                                            milliseconds: 240,
                                          ),
                                          child: Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            color: isDark
                                                ? Colors.white60
                                                : const Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 260),
                                  curve: Curves.easeOutCubic,
                                  alignment: Alignment.topCenter,
                                  child: _emailExpanded
                                      ? Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            16,
                                            2,
                                            16,
                                            16,
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Divider(
                                                height: 1,
                                                color: isDark
                                                    ? Colors.white10
                                                    : const Color(0xFFE2E8F0),
                                              ),
                                              const SizedBox(height: 14),
                                              TextField(
                                                controller: _emailController,
                                                keyboardType: TextInputType
                                                    .emailAddress,
                                                style: TextStyle(
                                                  color: isDark
                                                      ? Colors.white
                                                      : const Color(0xFF0F172A),
                                                ),
                                                decoration: InputDecoration(
                                                  labelText:
                                                      l10n.authEmailLabel,
                                                  prefixIcon: const Icon(
                                                    Icons.email_outlined,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                              TextField(
                                                controller:
                                                    _passwordController,
                                                obscureText: _obscurePassword,
                                                style: TextStyle(
                                                  color: isDark
                                                      ? Colors.white
                                                      : const Color(0xFF0F172A),
                                                ),
                                                decoration: InputDecoration(
                                                  labelText:
                                                      l10n.authPasswordLabel,
                                                  prefixIcon: const Icon(
                                                    Icons.lock_outline_rounded,
                                                  ),
                                                  suffixIcon: IconButton(
                                                    icon: Icon(
                                                      _obscurePassword
                                                          ? Icons
                                                              .visibility_outlined
                                                          : Icons
                                                              .visibility_off_outlined,
                                                    ),
                                                    onPressed: () => setState(
                                                      () => _obscurePassword =
                                                          !_obscurePassword,
                                                    ),
                                                  ),
                                                ),
                                                onSubmitted: (_) =>
                                                    _handleEmailSignIn(),
                                              ),
                                              Align(
                                                alignment:
                                                    AlignmentDirectional
                                                        .centerEnd,
                                                child: TextButton(
                                                  onPressed: _isBusy
                                                      ? null
                                                      : _handleForgotPassword,
                                                  child: Text(
                                                    l10n.authForgotPassword,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: primaryAccent,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              ElevatedButton(
                                                onPressed: _isBusy
                                                    ? null
                                                    : _handleEmailSignIn,
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      primaryAccent,
                                                  foregroundColor: isDark
                                                      ? const Color(0xFF0F172A)
                                                      : Colors.white,
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    vertical: 14,
                                                  ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      14,
                                                    ),
                                                  ),
                                                ),
                                                child: _isBusy
                                                    ? const SizedBox(
                                                        width: 20,
                                                        height: 20,
                                                        child:
                                                            CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                        ),
                                                      )
                                                    : Text(
                                                        l10n.authSignInBtn,
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 15,
                                                        ),
                                                      ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Bottom Link -> Sign Up Screen
                    SolariumGlassContainer(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      borderRadius: 20,
                      child: TextButton(
                        onPressed: _isBusy ? null : _openSignUpScreen,
                        child: Text(
                          l10n.authToggleToSignUp,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: primaryAccent,
                          ),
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
