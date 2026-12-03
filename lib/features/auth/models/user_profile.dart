enum SyncStatus {
  guest,
  synced,
  syncing,
  offline,
}

class UserProfile {
  final String? uid;
  final String displayName;
  final String? email;
  final String? bio;
  final int avatarIndex;
  final String? customAvatarBase64;
  final SyncStatus syncStatus;
  final DateTime? lastSyncAt;

  const UserProfile({
    this.uid,
    this.displayName = 'مستخدم ميقاف',
    this.email,
    this.bio,
    this.avatarIndex = 0,
    this.customAvatarBase64,
    this.syncStatus = SyncStatus.guest,
    this.lastSyncAt,
  });

  bool get isSignedIn => uid != null && uid!.isNotEmpty;

  UserProfile copyWith({
    String? uid,
    bool clearUid = false,
    String? displayName,
    String? email,
    bool clearEmail = false,
    String? bio,
    bool clearBio = false,
    int? avatarIndex,
    String? customAvatarBase64,
    bool clearCustomAvatar = false,
    SyncStatus? syncStatus,
    DateTime? lastSyncAt,
    bool clearLastSyncAt = false,
  }) {
    return UserProfile(
      uid: clearUid ? null : (uid ?? this.uid),
      displayName: displayName ?? this.displayName,
      email: clearEmail ? null : (email ?? this.email),
      bio: clearBio ? null : (bio ?? this.bio),
      avatarIndex: (avatarIndex ?? this.avatarIndex).clamp(0, 49),
      customAvatarBase64: clearCustomAvatar
          ? null
          : (customAvatarBase64 ?? this.customAvatarBase64),
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncAt: clearLastSyncAt ? null : (lastSyncAt ?? this.lastSyncAt),
    );
  }
}
