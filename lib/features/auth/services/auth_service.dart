import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/services/firebase_bootstrap.dart';

class AuthExceptionMessage implements Exception {
  final String messageAr;
  final String messageEn;

  const AuthExceptionMessage(this.messageAr, this.messageEn);

  String resolve({required bool isArabic}) => isArabic ? messageAr : messageEn;
}

class AuthService {
  static FirebaseAuth? get _auth {
    if (!FirebaseBootstrap.isReady) return null;
    return FirebaseAuth.instance;
  }

  static User? get currentUser {
    try {
      return _auth?.currentUser;
    } catch (_) {
      return null;
    }
  }

  static Stream<User?> authStateChanges() {
    final auth = _auth;
    if (auth == null) return Stream<User?>.value(null);
    return auth.authStateChanges();
  }

  static Future<UserCredential> signInWithGoogle() async {
    final auth = _auth;
    if (auth == null) {
      throw const AuthExceptionMessage(
        'خدمة المزامنة السحابية غير مفعلة حالياً.',
        'Cloud sync service is not configured yet.',
      );
    }

    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.setCustomParameters({'prompt': 'select_account'});
        return await auth.signInWithPopup(provider);
      } else {
        final googleUser = await GoogleSignIn.instance.authenticate();
        final googleAuth = googleUser.authentication;
        final idToken = googleAuth.idToken;
        if (idToken == null || idToken.isEmpty) {
          throw const AuthExceptionMessage(
            'تعذر استلام رمز المصادقة من حساب Google.',
            'Could not obtain an ID token from Google Sign-In.',
          );
        }
        final credential = GoogleAuthProvider.credential(idToken: idToken);
        return await auth.signInWithCredential(credential);
      }
    } on AuthExceptionMessage {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    } catch (e) {
      throw AuthExceptionMessage(
        'تعذر تسجيل الدخول بحساب Google: $e',
        'Google Sign-In failed: $e',
      );
    }
  }

  static Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null) {
      throw const AuthExceptionMessage(
        'خدمة المزامنة السحابية غير مفعلة حالياً.',
        'Cloud sync service is not configured yet.',
      );
    }
    try {
      return await auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  static Future<UserCredential> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final auth = _auth;
    if (auth == null) {
      throw const AuthExceptionMessage(
        'خدمة المزامنة السحابية غير مفعلة حالياً.',
        'Cloud sync service is not configured yet.',
      );
    }
    try {
      final cred = await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      if (displayName != null && displayName.trim().isNotEmpty) {
        await cred.user?.updateDisplayName(displayName.trim());
      }
      return cred;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  static Future<void> sendPasswordResetEmail(String email) async {
    final auth = _auth;
    if (auth == null) {
      throw const AuthExceptionMessage(
        'خدمة المزامنة السحابية غير مفعلة حالياً.',
        'Cloud sync service is not configured yet.',
      );
    }
    try {
      await auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    }
  }

  static Future<void> signOut() async {
    try {
      if (!kIsWeb) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {}
    try {
      await _auth?.signOut();
    } catch (_) {}
  }

  static Future<void> deleteAccountAndCloudData() async {
    final auth = _auth;
    final user = auth?.currentUser;
    if (user == null) return;

    final uid = user.uid;
    try {
      final db = FirebaseFirestore.instance;
      final chunks = await db
          .collection('users')
          .doc(uid)
          .collection('sync_chunks')
          .get();
      for (final doc in chunks.docs) {
        await doc.reference.delete();
      }
      final schedules = await db
          .collection('users')
          .doc(uid)
          .collection('schedules')
          .get();
      for (final doc in schedules.docs) {
        await doc.reference.delete();
      }
      await db.collection('users').doc(uid).delete();
      await user.delete();
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseError(e);
    } finally {
      if (!kIsWeb) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {}
      }
    }
  }

  static AuthExceptionMessage _mapFirebaseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'invalid-credential':
        return const AuthExceptionMessage(
          'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
          'Incorrect email address or password.',
        );
      case 'wrong-password':
        return const AuthExceptionMessage(
          'كلمة المرور غير صحيحة.',
          'Incorrect password.',
        );
      case 'email-already-in-use':
        return const AuthExceptionMessage(
          'هذا البريد الإلكتروني مسجل مسبقاً. جرب تسجيل الدخول.',
          'This email is already registered. Try signing in instead.',
        );
      case 'weak-password':
        return const AuthExceptionMessage(
          'كلمة المرور ضعيفة جداً (يجب أن لا تقل عن 6 أحرف).',
          'Password is too weak (must be at least 6 characters).',
        );
      case 'invalid-email':
        return const AuthExceptionMessage(
          'صيغة البريد الإلكتروني غير صحيحة.',
          'Please enter a valid email address.',
        );
      case 'popup-closed-by-user':
        return const AuthExceptionMessage(
          'تم إغلاق نافذة تسجيل الدخول قبل إكمال العملية.',
          'Sign-in popup was closed before completing.',
        );
      case 'requires-recent-login':
        return const AuthExceptionMessage(
          'لأسباب أمنية، يرجى إعادة تسجيل الدخول ثم المحاولة مجدداً.',
          'For security, please sign in again before deleting your account.',
        );
      default:
        return AuthExceptionMessage(
          'تعذر إكمال العملية: ${e.message ?? e.code}',
          'Authentication failed: ${e.message ?? e.code}',
        );
    }
  }
}
