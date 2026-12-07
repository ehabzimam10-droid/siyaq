import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../../../core/services/firebase_bootstrap.dart';
import '../../auth/services/auth_service.dart';
import '../../tours/app_release_registry.dart';

class FeedbackReport {
  final String id;
  final String type; // 'bug' | 'feature' | 'improvement' | 'other'
  final String title;
  final String message;
  final String? contactEmail;
  final String? uid;
  final String? displayName;
  final String? appVersion;
  final String? platform;
  final String? locale;
  final String? themeMode;
  final String status; // 'new' | 'reviewed' | 'resolved' | 'closed'
  final String? adminReply;
  final String createdAt;
  final String? updatedAt;

  const FeedbackReport({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    this.contactEmail,
    this.uid,
    this.displayName,
    this.appVersion,
    this.platform,
    this.locale,
    this.themeMode,
    this.status = 'new',
    this.adminReply,
    required this.createdAt,
    this.updatedAt,
  });

  factory FeedbackReport.fromDoc(String id, Map<String, dynamic> data) {
    String parseDate(dynamic v) {
      if (v is Timestamp) return v.toDate().toUtc().toIso8601String();
      if (v is String) return v;
      return '';
    }

    return FeedbackReport(
      id: id,
      type: (data['type'] ?? 'other').toString(),
      title: (data['title'] ?? '').toString(),
      message: (data['message'] ?? '').toString(),
      contactEmail: data['contactEmail'] as String?,
      uid: data['uid'] as String?,
      displayName: data['displayName'] as String?,
      appVersion: data['appVersion'] as String?,
      platform: data['platform'] as String?,
      locale: data['locale'] as String?,
      themeMode: data['themeMode'] as String?,
      status: (data['status'] ?? 'new').toString(),
      adminReply: data['adminReply'] as String?,
      createdAt: parseDate(data['createdAt']),
      updatedAt: data['updatedAt'] != null ? parseDate(data['updatedAt']) : null,
    );
  }
}

class FeedbackService {
  static const String adminEmail = 'ehab.zimam1@gmail.com';
  static const String _collection = 'feedback';
  static const String _googleWorkspaceBridgeUrl =
      'https://script.google.com/macros/s/AKfycbxH4SYULaSHBC_VKEuLnuyAi64Y6yMlsjv-MinljX6qV1gcDF4b3oAcqxovr4Cnaa_X/exec';

  static bool isCurrentUserAdmin() {
    final user = AuthService.currentUser;
    if (user == null) return false;
    return (user.email ?? '').trim().toLowerCase() == adminEmail &&
        user.emailVerified;
  }

  static String currentPlatformLabel() {
    if (kIsWeb) return 'Web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android';
      case TargetPlatform.iOS:
        return 'iOS';
      case TargetPlatform.windows:
        return 'Windows';
      case TargetPlatform.macOS:
        return 'macOS';
      case TargetPlatform.linux:
        return 'Linux';
      case TargetPlatform.fuchsia:
        return 'Fuchsia';
    }
  }

  static Future<void> submitReport({
    required String type,
    required String title,
    required String message,
    String? contactEmail,
    String? displayName,
    String? locale,
    String? themeMode,
  }) async {
    if (!FirebaseBootstrap.isReady) {
      throw StateError('Firebase is not initialized');
    }

    final user = AuthService.currentUser;
    final cleanTitle = title.trim();
    final cleanMsg = message.trim();
    final rawEmail = (contactEmail ?? user?.email ?? '').trim();
    final validEmail =
        RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
                .hasMatch(rawEmail)
            ? rawEmail
            : null;
    final rawName = (displayName ?? user?.displayName ?? '').trim();
    final cleanName = rawName.isEmpty
        ? null
        : (rawName.length > 80 ? rawName.substring(0, 80) : rawName);

    final id = const Uuid().v4();
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final safeTitle =
        cleanTitle.length > 140 ? cleanTitle.substring(0, 140) : cleanTitle;
    final safeMsg =
        cleanMsg.length > 4000 ? cleanMsg.substring(0, 4000) : cleanMsg;
    final platform = currentPlatformLabel();

    await FirebaseFirestore.instance.collection(_collection).doc(id).set({
      'type': type,
      'title': safeTitle,
      'message': safeMsg,
      'contactEmail': validEmail,
      'uid': user?.uid,
      'displayName': cleanName,
      'appVersion': AppReleaseRegistry.currentVersion,
      'platform': platform,
      'locale': locale,
      'themeMode': themeMode,
      'status': 'new',
      'adminReply': null,
      'createdAt': nowIso,
      'updatedAt': nowIso,
    });

    // Silently forward to Google Workspace bridge (Gmail + Drive Feedback Log)
    await _forwardToGoogleBridge({
      'id': id,
      'type': type,
      'title': safeTitle,
      'message': safeMsg,
      'contactEmail': validEmail,
      'displayName': cleanName,
      'appVersion': AppReleaseRegistry.currentVersion,
      'platform': platform,
      'createdAt': nowIso,
    });
  }

  static Future<void> _forwardToGoogleBridge(
    Map<String, dynamic> payload,
  ) async {
    if (_googleWorkspaceBridgeUrl.isEmpty) return;
    try {
      await http
          .post(
            Uri.parse(_googleWorkspaceBridgeUrl),
            // text/plain avoids CORS preflight OPTIONS on Flutter Web while Apps Script parses JSON normally
            headers: const {'Content-Type': 'text/plain; charset=utf-8'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint('Feedback bridge forward skipped: $e');
    }
  }

  static Future<List<FeedbackReport>> fetchMyReports(String uid) async {
    if (!FirebaseBootstrap.isReady) return const [];
    final snap = await FirebaseFirestore.instance
        .collection(_collection)
        .where('uid', isEqualTo: uid)
        .get();
    final list = snap.docs
        .map((d) => FeedbackReport.fromDoc(d.id, d.data()))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  static Future<List<FeedbackReport>> fetchAllReportsForAdmin() async {
    if (!FirebaseBootstrap.isReady || !isCurrentUserAdmin()) return const [];
    final snap = await FirebaseFirestore.instance.collection(_collection).get();
    final list = snap.docs
        .map((d) => FeedbackReport.fromDoc(d.id, d.data()))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  static Future<void> updateReportAdmin({
    required String id,
    required String status,
    String? adminReply,
  }) async {
    if (!FirebaseBootstrap.isReady || !isCurrentUserAdmin()) return;
    final cleanReply = (adminReply ?? '').trim();
    await FirebaseFirestore.instance.collection(_collection).doc(id).update({
      'status': status,
      'adminReply': cleanReply.isEmpty
          ? null
          : (cleanReply.length > 1500
              ? cleanReply.substring(0, 1500)
              : cleanReply),
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  static Future<void> deleteReportAdmin(String id) async {
    if (!FirebaseBootstrap.isReady || !isCurrentUserAdmin()) return;
    await FirebaseFirestore.instance.collection(_collection).doc(id).delete();
  }
}
