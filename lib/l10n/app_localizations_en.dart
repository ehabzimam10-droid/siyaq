// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Meeqaf - ميقاف';

  @override
  String get navDashboard => 'Home';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navAssistant => 'Assistant';

  @override
  String get navSettings => 'Settings';

  @override
  String get appBarDaily => 'Meeqaf • Today';

  @override
  String get appBarCalendar => 'Meeqaf Calendar';

  @override
  String get appBarAssistant => 'Meeqaf AI';

  @override
  String get appBarSettings => 'Settings';

  @override
  String get appBarDefault => 'Meeqaf';

  @override
  String get lightModeTooltip => 'Light Mode';

  @override
  String get darkModeTooltip => 'Dark Mode';

  @override
  String get noNotifications => 'No new notifications right now';

  @override
  String get prayerFajr => 'Fajr';

  @override
  String get prayerSunrise => 'Sunrise';

  @override
  String get prayerDhuhr => 'Dhuhr';

  @override
  String get prayerAsr => 'Asr';

  @override
  String get prayerMaghrib => 'Maghrib';

  @override
  String get prayerIsha => 'Isha';

  @override
  String prayerWithName(String name) {
    return '$name Prayer';
  }

  @override
  String nextPrayerTitle(String name) {
    return 'Next Prayer: $name';
  }

  @override
  String remainingHoursMinutes(int hours, int minutes) {
    return 'In ${hours}h ${minutes}m';
  }

  @override
  String remainingMinutes(int minutes) {
    return 'In $minutes min';
  }

  @override
  String get todayProgress => 'Today\'s Task Progress';

  @override
  String progressRatio(int completed, int total, int percent) {
    return '$completed of $total ($percent%)';
  }

  @override
  String filterAll(int count) {
    return 'All ($count)';
  }

  @override
  String filterRemaining(int count) {
    return 'Remaining ($count)';
  }

  @override
  String filterCompleted(int count) {
    return 'Done ($count)';
  }

  @override
  String get filterPrayers => 'Prayers';

  @override
  String get filterSleep => 'Sleep';

  @override
  String get dashboardScheduleTitle => 'Today\'s Schedule';

  @override
  String get dashboardEmptyFilter => 'No tasks match this filter today.';

  @override
  String get dashboardRefreshed =>
      'Today\'s schedule & prayer times refreshed 🔄';

  @override
  String prayerLoadError(String error) {
    return 'Error loading prayer times: $error';
  }

  @override
  String get freeTimeTapToAdd => 'Free time — tap to add task';

  @override
  String get prayerEndedBadge => 'Ended';

  @override
  String get prayerObligatoryBadge => 'Prayer';

  @override
  String get prayerEndedDesc => 'This prayer window has passed';

  @override
  String get prayerActiveDesc => 'Prayer & Sunnah window';

  @override
  String get sleepQuietDesc => 'Quiet mode active — notifications muted';

  @override
  String get badgeContinuation => 'Continued';

  @override
  String get badgePast => 'Passed';

  @override
  String get badgeCompleted => 'Completed ✓';

  @override
  String get badgeEnded => 'Ended';

  @override
  String get badgeFlexible => 'Flexible';

  @override
  String get badgeFixed => 'Fixed';

  @override
  String get badgeSleep => 'Sleep';

  @override
  String get badgeRamadan => 'Ramadan';

  @override
  String get taskDoneToast => 'Well done! Task completed 🎯';

  @override
  String get taskUndoneToast => 'Task marked as incomplete 🔄';

  @override
  String get tooltipMarkDone => 'Complete task';

  @override
  String get tooltipUnmarkDone => 'Mark incomplete';

  @override
  String get calendarPrevDay => 'Previous Day';

  @override
  String get calendarNextDay => 'Next Day';

  @override
  String get calendarBackToday => 'Back to Today';

  @override
  String get calendarTodayBadge => 'Today';

  @override
  String get calendarPrayerTimesTitle => 'Prayer Times for This Date';

  @override
  String get calendarTasksForDate => 'Scheduled Tasks';

  @override
  String calendarTasksCount(int count) {
    return '$count tasks';
  }

  @override
  String get calendarEmptyTasks =>
      'No tasks scheduled for this date. Tap (+) to add one.';

  @override
  String get calendarRefreshed => 'Calendar & prayer times refreshed 🔄';

  @override
  String get tooltipEditTask => 'Edit task';

  @override
  String get tooltipDeleteTaskDay => 'Remove task from this day';

  @override
  String get deleteConfirmTitle => 'Confirm Delete';

  @override
  String deleteConfirmMessage(String title) {
    return 'Are you sure you want to remove \"$title\" from this day\'s schedule?';
  }

  @override
  String get deleteDontAskAgain => 'Don\'t ask me again';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get deleteAction => 'Delete';

  @override
  String get taskDeletedDayToast =>
      'Task removed from this day\'s schedule 🗑️';

  @override
  String get assistantWelcome =>
      'Welcome! I\'m your smart Meeqaf AI assistant. Tell me about your daily goals or routine and I\'ll organize your schedule seamlessly around prayer times.';

  @override
  String get assistantLoadPrayerFirst =>
      'Please wait until prayer times finish loading for the selected date before modifying your schedule.';

  @override
  String get assistantInputHint => 'Ask Meeqaf AI to plan your day...';

  @override
  String assistantTaskAddedToast(String title) {
    return 'Added \"$title\" and aligned it automatically with prayers! ✨';
  }

  @override
  String assistantTaskDeletedToast(String title) {
    return 'Deleted task \"$title\".';
  }

  @override
  String get settingsAccountSection => 'Account & Profile';

  @override
  String get settingsProfileTitle => 'Profile & Cloud Sync';

  @override
  String get settingsProfileSubtitleGuest =>
      'Guest Mode • Sign in to sync schedules across devices';

  @override
  String get settingsProfileSubtitleSignedIn =>
      'Signed in • Automatic cloud sync active';

  @override
  String get settingsSchedulesSection => 'Schedules & Routines';

  @override
  String get settingsWeeklyTitle => 'Weekly Routine';

  @override
  String get settingsWeeklySubtitle =>
      'Customize recurring routines for each day of the week';

  @override
  String get settingsRamadanTitle => 'Ramadan Schedule';

  @override
  String get settingsRamadanSubtitle =>
      'Customize worship and daily routine for Ramadan';

  @override
  String get settingsTemplatesTitle => 'Special Day Templates';

  @override
  String get settingsTemplatesSubtitle =>
      'Apply and customize templates for holidays or special dates';

  @override
  String get settingsAiPrayerSection => 'AI & Prayer Times';

  @override
  String get settingsApiKeysTitle => 'AI Providers (API Keys)';

  @override
  String get settingsApiKeysSubtitle =>
      'Connect Gemini, OpenAI, Claude, DeepSeek, Groq...';

  @override
  String get settingsPrayerTitle => 'Prayer Times & Calculation Settings';

  @override
  String get settingsPrayerSubtitle =>
      'Adjust prayer windows, offsets, and calculation method';

  @override
  String get settingsGeneralSection => 'General Settings';

  @override
  String get settingsLanguageTitle => 'App Language';

  @override
  String get settingsLanguageSubtitle =>
      'Switch between Arabic and English across the app';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsConfirmDeleteTitle => 'Confirm Task Deletion';

  @override
  String get settingsConfirmDeleteSubtitle =>
      'Show a confirmation prompt before deleting any task';

  @override
  String get confirmDeleteEnabledToast => 'Delete confirmation enabled 🔔';

  @override
  String get confirmDeleteDisabledToast => 'Delete confirmation disabled 🔕';

  @override
  String get settingsToursUpdatesSection => 'Tours & Updates';

  @override
  String get settingsCheckUpdatesTitle => 'Check for Updates';

  @override
  String get settingsCheckUpdatesSubtitle =>
      'Look for newer releases and install updates directly';

  @override
  String get checkAction => 'Check 🔄';

  @override
  String get settingsUpdateHistoryTitle => 'Update History & Release Tours';

  @override
  String get settingsUpdateHistorySubtitle =>
      'Browse everything added in each release and replay feature tours';

  @override
  String get settingsReplayTourTitle => 'Replay Welcome Tour';

  @override
  String get settingsReplayTourSubtitle =>
      'Take a quick walkthrough of Meeqaf\'s core features';

  @override
  String get settingsAutoWhatsNewTitle => 'Auto-Show What\'s New';

  @override
  String get settingsAutoWhatsNewSubtitle =>
      'Automatically highlight new features after updating the app';

  @override
  String get settingsResetTitle => 'Reset Settings';

  @override
  String get settingsResetSubtitle =>
      'Clear preferences and restore default configuration';

  @override
  String get resetButtonLabel => 'Reset';

  @override
  String get resetConfirmMessage =>
      'Are you sure you want to restore all settings to their defaults?';

  @override
  String get resetSuccessToast => 'Default settings restored! 🔄';

  @override
  String get aboutAppName => 'Meeqaf (ميقاف)';

  @override
  String aboutAppVersion(String version) {
    return 'Version $version • Luxury Edition';
  }

  @override
  String get aboutAppCopyright =>
      'Crafted with love by EHABOOO © All Rights Reserved';

  @override
  String get dayMonday => 'Monday';

  @override
  String get dayTuesday => 'Tuesday';

  @override
  String get dayWednesday => 'Wednesday';

  @override
  String get dayThursday => 'Thursday';

  @override
  String get dayFriday => 'Friday';

  @override
  String get daySaturday => 'Saturday';

  @override
  String get daySunday => 'Sunday';

  @override
  String get taskSheetAddTitle => 'Add Task in Meeqaf';

  @override
  String get taskSheetEditTitle => 'Edit Task';

  @override
  String get taskSheetRepeatDay => 'Repeat Day';

  @override
  String get taskSheetTitleLabel => 'Task Title';

  @override
  String get taskSheetDescLabel => 'Additional Details (Optional)';

  @override
  String get taskSheetTimingTitle => 'Timing & Duration';

  @override
  String taskSheetDuration(String duration) {
    return 'Duration: $duration';
  }

  @override
  String get taskSheetStartTime => 'Start Time';

  @override
  String get taskSheetEndTime => 'End Time';

  @override
  String get taskSheetSleepTitle => 'This task is sleep time';

  @override
  String get taskSheetSleepSubtitle =>
      'Notifications will stay quiet and highlight with a sleep theme';

  @override
  String get taskSheetSleepWarning =>
      '⚠️ Important: Make sure sleep blocks do not overlap your obligatory prayer times!';

  @override
  String get taskSheetPrayerReactionTitle => 'When overlapping a prayer time';

  @override
  String get reactionShiftTitle => '⏩ Shift after prayer';

  @override
  String get reactionShiftSubtitle =>
      'Starts immediately after the prayer window ends';

  @override
  String get reactionShiftBeforeTitle => '⏪ Shift before prayer';

  @override
  String get reactionShiftBeforeSubtitle =>
      'Finishes right before the prayer window starts';

  @override
  String get reactionPauseTitle => '⏸️ Split around prayer';

  @override
  String get reactionPauseSubtitle =>
      'Run the first part before prayer and resume afterward';

  @override
  String get reactionCancelTitle => '✂️ Trim overlapping part';

  @override
  String get reactionCancelSubtitle =>
      'Keep only the portion outside the prayer window';

  @override
  String get reactionNoneTitle => '⏺️ Keep fixed time';

  @override
  String get reactionNoneSubtitle => 'Leave the original timing unchanged';

  @override
  String get taskSheetApplyWeeklyTitle => 'Apply changes to weekly routine';

  @override
  String get taskSheetApplyWeeklyOn =>
      'Applies to today and all upcoming weeks in your weekly routine 🔄';

  @override
  String get taskSheetApplyWeeklyOff =>
      'Applies to this specific day only without changing your weekly routine 📅';

  @override
  String get taskSheetSaveEdits => 'Save Changes';

  @override
  String get taskSheetSaveNew => 'Save Task';

  @override
  String get taskTitleRequiredToast => 'Please enter a task title';

  @override
  String get taskZeroDurationToast =>
      'Start and end times match (0 min). Please select a valid duration';

  @override
  String get taskUpdatedWeeklyToast =>
      'Saved and applied to your weekly routine! 🔄';

  @override
  String get taskUpdatedSingleToast => 'Saved changes for this date only! 📅';

  @override
  String get taskAddedToast => 'Task added to Meeqaf ✨';

  @override
  String get taskConflictTitle => 'Schedule Conflict!';

  @override
  String get taskConflictTrim => 'Trim overlapping existing tasks';

  @override
  String get taskConflictDelete => 'Replace conflicting tasks completely';

  @override
  String get taskConflictCancel => 'Cancel Adding';

  @override
  String get apiPrivacyBannerTitle => 'Your AI Keys Stay Strictly Local';

  @override
  String get apiPrivacyBannerBody =>
      'All AI API keys and custom endpoints are stored strictly on this device and are never uploaded or synced to the cloud, even when signed in.';

  @override
  String get apiScreenTitle => 'AI Providers & API Keys';

  @override
  String get apiActiveProviderBadge => 'Active Provider';

  @override
  String get apiEndpointLabel => 'Custom Endpoint URL:';

  @override
  String get apiKeyLabel => 'API Key:';

  @override
  String get apiModelLabel => 'Model:';

  @override
  String get apiCustomModelTooltip => 'Enter custom model ID';

  @override
  String get apiSaveBtn => 'Save';

  @override
  String apiWebsiteLabel(String url) {
    return 'Site: $url';
  }

  @override
  String get prayerSettingsTitle => 'Prayer Time Settings';

  @override
  String get prayerCalcMethodTitle => 'Calculation Method';

  @override
  String get prayerCalcMethodSubtitle =>
      'Authority used to compute twilight angles and prayer times in your region';

  @override
  String get prayerCalcUpdatedToast => 'Prayer calculation method updated! 🕌';

  @override
  String get prayerCustomizePeriodsTitle =>
      'Customize each prayer window & offset:';

  @override
  String get weeklyTitle => 'Weekly Routine';

  @override
  String get weeklyImportBtn => 'Copy Another Day';

  @override
  String get weeklyCopyDialogTitle => 'Copy From Another Day';

  @override
  String get weeklyCopyDialogDesc =>
      'Choose the day whose routine tasks you want to copy here:';

  @override
  String get weeklyImportConfirm => 'Import & Copy';

  @override
  String get weeklyEmptyMsg =>
      'No routine tasks added for this day yet.\nUnscheduled gaps automatically show as Free Time.';

  @override
  String get weeklyAddRoutineBtn => 'Add Routine Task';

  @override
  String get ramadanTitle => 'Ramadan Schedule';

  @override
  String get ramadanAutoTitle => 'Enable Ramadan Schedule Mode';

  @override
  String get ramadanAutoSubtitle =>
      'Switch your daily routine to Ramadan blocks & worship reminders';

  @override
  String get ramadanCopyTitle => 'Copy Ramadan Day Schedule';

  @override
  String get ramadanCopyDesc => 'Choose the Ramadan day to copy tasks from:';

  @override
  String get templatesTitle => 'Special Day Templates';

  @override
  String get templatesApplyCardTitle => 'Apply a Routine Template to a Date';

  @override
  String get templatesApplyCardDesc =>
      'Pick a special upcoming date (holiday, travel, event) and copy a weekday routine to customize it freely without starting from scratch.';

  @override
  String get templatesSelectSourceDay => 'Source Weekday Template:';

  @override
  String get templatesSelectTargetDate => 'Target Special Date:';

  @override
  String templatesSelectedDate(String date) {
    return 'Selected Date: $date';
  }

  @override
  String get templatesApplyBtn => 'Apply Template to Date';

  @override
  String get profileTitle => 'Profile & Account';

  @override
  String get profileDisplayNameLabel => 'Display Name';

  @override
  String get profileSaveNameBtn => 'Save Name';

  @override
  String get profileNameSavedToast => 'Display name updated ✨';

  @override
  String get profileGuestMode => 'Guest Mode (Local)';

  @override
  String get profileSyncConnected => 'Cloud Sync Active';

  @override
  String get profileSyncSyncing => 'Syncing...';

  @override
  String get profileSyncOffline => 'Offline — changes saved locally';

  @override
  String get profileSyncNowBtn => 'Sync Now';

  @override
  String get profileStatsTitle => 'Quick Overview';

  @override
  String get profileStatTodayTasks => 'Today';

  @override
  String get profileStatRoutines => 'Routines';

  @override
  String get profileStatTemplates => 'Special Days';

  @override
  String get profileCommitmentTitle => 'Commitment Points & Streaks';

  @override
  String get profileCommitmentSoon => 'Coming Soon';

  @override
  String get profileCommitmentDesc =>
      'Track your prayer consistency streaks and daily task completion milestones with motivating rewards.';

  @override
  String get profileAvatarSectionTitle => 'Avatar Studio (50 Artistic Designs)';

  @override
  String get profileUploadPhotoBtn => 'Upload Custom Photo';

  @override
  String get profileRemovePhotoBtn => 'Use Vector Avatar';

  @override
  String get profilePhotoUpdatedToast => 'Profile photo updated ✨';

  @override
  String get profileEditTitle => 'Edit Name & Bio';

  @override
  String get profileBioLabel => 'Short Bio or Daily Goal (Optional)';

  @override
  String get profileBioHint =>
      'e.g., University student • Staying aligned around prayer times';

  @override
  String get profileSavedToast => 'Profile details saved';

  @override
  String get profileSignInHeroBtn => 'Sign In & Cloud Sync';

  @override
  String get profileMoreMenuTooltip => 'Account options';

  @override
  String get avatarCatCelestial => 'Celestial';

  @override
  String get avatarCatGeometry => 'Geometry';

  @override
  String get avatarCatNature => 'Nature';

  @override
  String get avatarCatNeon => 'Cyber';

  @override
  String get avatarCatEmblems => 'Emblems';

  @override
  String get authScreenTitle => 'Sign In';

  @override
  String get authWelcomeHeadline => 'Welcome to Meeqaf Cloud';

  @override
  String get authCardSignInTitle => 'Sign In for Instant Cloud Sync';

  @override
  String get authCardSignInSubtitle =>
      'Keep your schedules, routines, and preferences backed up and synchronized seamlessly across every device.';

  @override
  String get authContinueGoogle => 'Continue with Google';

  @override
  String get authSignInWithEmailOption => 'Sign In with Email';

  @override
  String get authOrDivider => 'OR';

  @override
  String get authCreateAccountTitle => 'Create New Account';

  @override
  String get authCreateAccountSubtitle =>
      'Create your cloud account to back up and sync schedules seamlessly.';

  @override
  String get authQuickGoogleSignUp => 'Quick Sign Up with Google';

  @override
  String get authOrEmailSignUp => 'Or sign up with email';

  @override
  String get authEmailLabel => 'Email Address';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authConfirmPasswordLabel => 'Confirm Password';

  @override
  String get authPasswordMismatchToast => 'Passwords do not match';

  @override
  String get authPasswordTooShortToast =>
      'Password must be at least 6 characters';

  @override
  String get authNameRequiredToast => 'Please enter your display name';

  @override
  String get authOptionalSectionTitle => 'Optional Details';

  @override
  String get authChooseAvatarLabel => 'Quick Avatar or Upload Photo';

  @override
  String get authBrowseAllAvatarsBtn => 'Browse All 50';

  @override
  String get authCreateAndStartBtn => 'Create Account & Start';

  @override
  String get authSignInBtn => 'Sign In';

  @override
  String get authSignUpBtn => 'Create Account';

  @override
  String get authToggleToSignUp => 'New here? Create a free account';

  @override
  String get authToggleToSignIn => 'Already have an account? Sign in';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authResetSentToast => 'Password reset link sent to your email ✉️';

  @override
  String get authSignOutBtn => 'Sign Out';

  @override
  String get authDeleteAccountBtn => 'Delete Account Permanently';

  @override
  String get authDeleteConfirmTitle => 'Delete Account Permanently';

  @override
  String get authDeleteConfirmDesc =>
      'This will permanently remove your account and cloud data and cannot be undone. Are you sure?';

  @override
  String get authSignedOutToast => 'Signed out successfully';

  @override
  String get syncConflictTitle => 'Device & Cloud Data Conflict';

  @override
  String get syncConflictDesc =>
      'We found existing schedules both on this device and in your cloud account. How would you like to proceed?';

  @override
  String get syncConflictMergeTitle => 'Merge Both Together (Recommended)';

  @override
  String get syncConflictMergeDesc =>
      'Keep all local tasks and combine them with your cloud tasks without losing anything.';

  @override
  String get syncConflictCloudTitle => 'Use Cloud Account Data';

  @override
  String get syncConflictCloudDesc =>
      'Replace local schedules on this device with your saved cloud data.';

  @override
  String get syncConflictLocalTitle => 'Use This Device\'s Data';

  @override
  String get syncConflictLocalDesc =>
      'Upload this device\'s schedules to replace your cloud data.';

  @override
  String get welcomeModalTitle => 'Welcome to Meeqaf 🌙';

  @override
  String get welcomeModalBody =>
      'Your smart companion for organizing every day gracefully around prayer times.\nWould you like a quick interactive tour of the core features?';

  @override
  String get welcomeStartTourBtn => 'Start Quick Tour ✨';

  @override
  String get welcomeSkipBtn => 'Skip for Now';

  @override
  String get whatsNewTitle => 'What\'s New in Meeqaf ✨';

  @override
  String whatsNewVersionRange(String version) {
    return 'Highlights through version $version';
  }

  @override
  String get whatsNewTakeTourBtn => 'Show Me Tour';

  @override
  String get whatsNewGotItBtn => 'Awesome, Got It!';

  @override
  String tourStepBadge(String label, int current, int total) {
    return '$label • $current/$total';
  }

  @override
  String get tourOnboardingLabel => 'Welcome Tour';

  @override
  String get tourPrevBtn => 'Previous';

  @override
  String get tourNextBtn => 'Next';

  @override
  String get tourFinishBtn => 'Finish Tour';

  @override
  String get tourSkipBtn => 'Skip';

  @override
  String get updateHistoryTitle => 'Update History';

  @override
  String get updateHistorySubtitle =>
      'Everything added and improved across Meeqaf releases';

  @override
  String get updateHistoryCurrentBadge => 'Current';

  @override
  String get updateHistoryShowTourBtn => 'Show Feature Tour';

  @override
  String get updateHistoryTextOnlyNote =>
      'Behind-the-scenes reliability & speed improvements';

  @override
  String get updateDialogTitle => 'New Meeqaf Update Available ✨';

  @override
  String updateDialogMissedMulti(int count) {
    return 'What\'s new across $count missed updates:';
  }

  @override
  String get updateDialogMissedSingle => 'What\'s new in this release:';

  @override
  String get updateDialogLaterBtn => 'Later';

  @override
  String get updateDialogInstallBtn => 'Update & Install Now 🚀';

  @override
  String get updateDialogDownloadingBtn => 'Downloading...';
}
