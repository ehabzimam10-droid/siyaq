import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';

class UserProfileNotifier extends Notifier<UserProfile> {
  static const String _displayNameKey = 'profile_display_name';
  static const String _bioKey = 'profile_bio';
  static const String _avatarIdxKey = 'selected_user_avatar_idx';
  static const String _customAvatarKey = 'profile_custom_avatar_b64';
  static const String _emailKey = 'profile_email';
  static const String _uidKey = 'profile_uid';
  static const String _lastSyncKey = 'profile_last_sync';

  @override
  UserProfile build() {
    _loadLocal();
    return const UserProfile();
  }

  Future<void> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString(_uidKey);
    final displayName = prefs.getString(_displayNameKey);
    final bio = prefs.getString(_bioKey);
    final email = prefs.getString(_emailKey);
    final avatarIndex = (prefs.getInt(_avatarIdxKey) ?? 0).clamp(0, 49);
    final customAvatar = prefs.getString(_customAvatarKey);
    final lastSyncStr = prefs.getString(_lastSyncKey);

    state = UserProfile(
      uid: uid,
      displayName: (displayName != null && displayName.isNotEmpty)
          ? displayName
          : 'مستخدم ميقاف',
      email: email,
      bio: (bio != null && bio.isNotEmpty) ? bio : null,
      avatarIndex: avatarIndex,
      customAvatarBase64: customAvatar,
      syncStatus: uid != null && uid.isNotEmpty ? SyncStatus.synced : SyncStatus.guest,
      lastSyncAt: lastSyncStr != null ? DateTime.tryParse(lastSyncStr) : null,
    );
  }

  Future<void> setDisplayName(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    final clamped = clean.length > 80 ? clean.substring(0, 80) : clean;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_displayNameKey, clamped);
    state = state.copyWith(displayName: clamped);
  }

  Future<void> setBio(String? bio) async {
    final clean = bio?.trim() ?? '';
    final prefs = await SharedPreferences.getInstance();
    if (clean.isEmpty) {
      await prefs.remove(_bioKey);
      state = state.copyWith(clearBio: true);
      return;
    }
    final clamped = clean.length > 160 ? clean.substring(0, 160) : clean;
    await prefs.setString(_bioKey, clamped);
    state = state.copyWith(bio: clamped);
  }

  Future<void> updateProfileInfo({
    required String displayName,
    String? bio,
  }) async {
    await setDisplayName(displayName);
    await setBio(bio);
  }

  Future<void> setAvatarIndex(int index) async {
    final safe = index.clamp(0, 49);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_avatarIdxKey, safe);
    await prefs.remove(_customAvatarKey);
    state = state.copyWith(avatarIndex: safe, clearCustomAvatar: true);
  }

  Future<void> setCustomAvatarBase64(String? dataUrl) async {
    final prefs = await SharedPreferences.getInstance();
    if (dataUrl == null || dataUrl.isEmpty) {
      await prefs.remove(_customAvatarKey);
      state = state.copyWith(clearCustomAvatar: true);
    } else {
      await prefs.setString(_customAvatarKey, dataUrl);
      state = state.copyWith(customAvatarBase64: dataUrl);
    }
  }

  Future<void> setSignedInAccount({
    required String uid,
    String? email,
    String? displayName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_uidKey, uid);
    if (email != null && email.isNotEmpty) {
      await prefs.setString(_emailKey, email);
    }
    final resolvedName = (displayName != null && displayName.trim().isNotEmpty)
        ? displayName.trim()
        : state.displayName;
    await prefs.setString(_displayNameKey, resolvedName);
    state = state.copyWith(
      uid: uid,
      email: email ?? state.email,
      displayName: resolvedName,
      syncStatus: SyncStatus.syncing,
    );
  }

  Future<void> applyCloudProfile({
    String? displayName,
    String? email,
    String? bio,
    bool hasBioField = false,
    int? avatarIndex,
    String? customAvatarBase64,
    bool hasCustomAvatarField = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final nextName = (displayName != null && displayName.trim().isNotEmpty)
        ? displayName.trim()
        : state.displayName;
    final nextIdx = (avatarIndex ?? state.avatarIndex).clamp(0, 49);

    await prefs.setString(_displayNameKey, nextName);
    await prefs.setInt(_avatarIdxKey, nextIdx);
    if (email != null && email.isNotEmpty) {
      await prefs.setString(_emailKey, email);
    }
    String? nextBio = state.bio;
    bool clearBio = false;
    if (hasBioField) {
      final trimmedBio = bio?.trim() ?? '';
      if (trimmedBio.isEmpty) {
        await prefs.remove(_bioKey);
        nextBio = null;
        clearBio = true;
      } else {
        final clampedBio =
            trimmedBio.length > 160 ? trimmedBio.substring(0, 160) : trimmedBio;
        await prefs.setString(_bioKey, clampedBio);
        nextBio = clampedBio;
      }
    }
    if (hasCustomAvatarField) {
      if (customAvatarBase64 == null || customAvatarBase64.isEmpty) {
        await prefs.remove(_customAvatarKey);
      } else {
        await prefs.setString(_customAvatarKey, customAvatarBase64);
      }
    }

    state = state.copyWith(
      displayName: nextName,
      email: email ?? state.email,
      bio: nextBio,
      clearBio: clearBio,
      avatarIndex: nextIdx,
      customAvatarBase64: hasCustomAvatarField ? customAvatarBase64 : state.customAvatarBase64,
      clearCustomAvatar: hasCustomAvatarField && (customAvatarBase64 == null || customAvatarBase64.isEmpty),
    );
  }

  void setSyncStatus(SyncStatus status) {
    state = state.copyWith(syncStatus: status);
  }

  Future<void> markSyncedNow() async {
    final now = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastSyncKey, now.toIso8601String());
    state = state.copyWith(syncStatus: SyncStatus.synced, lastSyncAt: now);
  }

  Future<void> clearAccountOnSignOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_uidKey);
    await prefs.remove(_emailKey);
    await prefs.remove(_bioKey);
    await prefs.remove(_lastSyncKey);
    await prefs.remove(_customAvatarKey);
    await prefs.setInt(_avatarIdxKey, 0);
    await prefs.setString(_displayNameKey, 'مستخدم ميقاف');
    state = const UserProfile();
  }
}

final userProfileProvider =
    NotifierProvider<UserProfileNotifier, UserProfile>(UserProfileNotifier.new);
