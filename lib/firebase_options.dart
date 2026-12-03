import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase project configuration for Meeqaf (`meeqaf-app`).
class DefaultFirebaseOptions {
  static const bool isConfigured = true;

  /// OAuth 2.0 Web Client ID used as `serverClientId` for native Android Google Sign-In.
  static const String googleServerClientId =
      '969368341826-ahmbs1lr3om5q3a772mehar9lsjqapiv.apps.googleusercontent.com';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyClBjRrxWI3of4K1vGto3qvhWN8gumoQ9Q',
    appId: '1:969368341826:web:c0273b3cd7cb12429bccdb',
    messagingSenderId: '969368341826',
    projectId: 'meeqaf-app',
    authDomain: 'meeqaf-app.firebaseapp.com',
    storageBucket: 'meeqaf-app.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDbClpX6tVhMKbZLiFdCRcNamsOQF_95MU',
    appId: '1:969368341826:android:5dd32088da8696e39bccdb',
    messagingSenderId: '969368341826',
    projectId: 'meeqaf-app',
    storageBucket: 'meeqaf-app.firebasestorage.app',
  );
}
