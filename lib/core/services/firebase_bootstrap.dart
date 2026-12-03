import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../firebase_options.dart';

/// Initializes Firebase, Firestore offline persistence, and mobile Google Sign-In.
class FirebaseBootstrap {
  static bool _initialized = false;
  static bool _ready = false;

  static bool get isReady => _ready;

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    if (!DefaultFirebaseOptions.isConfigured) {
      _ready = false;
      return;
    }

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // Enable offline persistence cleanly
      try {
        FirebaseFirestore.instance.settings = const Settings(
          persistenceEnabled: true,
        );
      } catch (_) {}

      // CRITICAL: On Web, GoogleSignIn.instance.initialize() without meta/client
      // can hang DWDS; Web uses FirebaseAuth.signInWithPopup exclusively.
      if (!kIsWeb) {
        try {
          await GoogleSignIn.instance.initialize(
            serverClientId: DefaultFirebaseOptions.googleServerClientId,
          );
        } catch (e) {
          debugPrint('GoogleSignIn native init skipped/error: $e');
        }
      }

      _ready = true;
    } catch (e) {
      debugPrint('FirebaseBootstrap error: $e');
      _ready = false;
    }
  }
}
