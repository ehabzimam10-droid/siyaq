// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'ميقاف - Meeqaf';

  @override
  String get navDashboard => 'الرئيسية';

  @override
  String get navCalendar => 'التقويم';

  @override
  String get navAssistant => 'المساعد';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get appBarDaily => 'ميقاف • اليومي';

  @override
  String get appBarCalendar => 'تقويم ميقاف';

  @override
  String get appBarAssistant => 'ميقاف AI';

  @override
  String get appBarSettings => 'الإعدادات';

  @override
  String get appBarDefault => 'ميقاف';

  @override
  String get lightModeTooltip => 'الوضع النهاري';

  @override
  String get darkModeTooltip => 'الوضع الليلي';

  @override
  String get noNotifications => 'لا توجد إشعارات جديدة حالياً';

  @override
  String get prayerFajr => 'الفجر';

  @override
  String get prayerSunrise => 'الشروق';

  @override
  String get prayerDhuhr => 'الظهر';

  @override
  String get prayerAsr => 'العصر';

  @override
  String get prayerMaghrib => 'المغرب';

  @override
  String get prayerIsha => 'العشاء';

  @override
  String prayerWithName(String name) {
    return 'صلاة $name';
  }

  @override
  String nextPrayerTitle(String name) {
    return 'الصلاة القادمة: $name';
  }

  @override
  String remainingHoursMinutes(int hours, int minutes) {
    return 'متبقي $hours ساعة و $minutes دقيقة';
  }

  @override
  String remainingMinutes(int minutes) {
    return 'متبقي $minutes دقيقة';
  }

  @override
  String get todayProgress => 'إنجاز مهام اليوم';

  @override
  String progressRatio(int completed, int total, int percent) {
    return '$completed من $total ($percent%)';
  }

  @override
  String filterAll(int count) {
    return 'الكل ($count)';
  }

  @override
  String filterRemaining(int count) {
    return 'المتبقية ($count)';
  }

  @override
  String filterCompleted(int count) {
    return 'المكتملة ($count)';
  }

  @override
  String get filterPrayers => 'الصلوات';

  @override
  String get filterSleep => 'النوم';

  @override
  String get dashboardScheduleTitle => 'جدول اليوم في ميقاف';

  @override
  String get dashboardEmptyFilter => 'لا توجد مهام مطابقة لهذا الفلتر اليوم.';

  @override
  String get dashboardRefreshed => 'تم تحديث جدول اليوم ومواقيت الصلاة 🔄';

  @override
  String prayerLoadError(String error) {
    return 'خطأ في جلب أوقات الصلاة: $error';
  }

  @override
  String get freeTimeTapToAdd => 'وقت فراغ - اضغط للإضافة';

  @override
  String get prayerEndedBadge => 'انتهى وقتها';

  @override
  String get prayerObligatoryBadge => 'صلاة مفروضة';

  @override
  String get prayerEndedDesc => 'انقضى وقت أداء هذه الصلاة';

  @override
  String get prayerActiveDesc => 'وقت الصلاة المفروضة وأداء السنن';

  @override
  String get sleepQuietDesc => 'وضع الهدوء وكتم الإشعارات مفعل';

  @override
  String get badgeContinuation => 'تكملة';

  @override
  String get badgePast => 'مضى وقتها';

  @override
  String get badgeCompleted => 'مكتملة ✓';

  @override
  String get badgeEnded => 'انتهت';

  @override
  String get badgeFlexible => 'مرن';

  @override
  String get badgeFixed => 'ثابت';

  @override
  String get badgeSleep => 'نوم';

  @override
  String get badgeRamadan => 'رمضان';

  @override
  String get taskDoneToast => 'أحسنت! تم إنجاز المهمة بنجاح 🎯';

  @override
  String get taskUndoneToast => 'تم إلغاء تحديد إنجاز المهمة 🔄';

  @override
  String get tooltipMarkDone => 'إنهاء المهمة';

  @override
  String get tooltipUnmarkDone => 'إلغاء الإنجاز';

  @override
  String get calendarPrevDay => 'اليوم السابق';

  @override
  String get calendarNextDay => 'اليوم التالي';

  @override
  String get calendarBackToday => 'العودة لليوم الحالي';

  @override
  String get calendarTodayBadge => 'اليوم';

  @override
  String get calendarPrayerTimesTitle => 'أوقات الصلاة المعتمدة لليوم';

  @override
  String get calendarTasksForDate => 'المهام المقررة في هذا التاريخ';

  @override
  String calendarTasksCount(int count) {
    return '$count مهام';
  }

  @override
  String get calendarEmptyTasks =>
      'لا توجد مهام مقررة لهذا اليوم. اضغط على زر الإضافة (+) لإدراج مهمة.';

  @override
  String get calendarRefreshed => 'تم تحديث جدول التقويم ومواقيت الصلاة 🔄';

  @override
  String get tooltipEditTask => 'تعديل المهمة';

  @override
  String get tooltipDeleteTaskDay => 'حذف المهمة من هذا اليوم';

  @override
  String get deleteConfirmTitle => 'تأكيد حذف المهمة';

  @override
  String deleteConfirmMessage(String title) {
    return 'هل أنت متأكد من رغبتك في حذف المهمة \"$title\" من جدول هذا اليوم؟';
  }

  @override
  String get deleteDontAskAgain => 'عدم تذكيري مرة أخرى';

  @override
  String get cancelAction => 'إلغاء';

  @override
  String get deleteAction => 'حذف';

  @override
  String get taskDeletedDayToast => 'تم حذف المهمة من جدول هذا اليوم بنجاح 🗑️';

  @override
  String get assistantWelcome =>
      'أهلاً بك! أنا مساعدك الذكي ميقاف AI. كيف يمكنني مساعدتك في تخطيط وجدولة يومك بما يتناسب مع صلواتك اليوم؟ يمكنك إخباري بجدولك المعتاد وسأقوم بتعديله لك تلقائياً.';

  @override
  String get assistantLoadPrayerFirst =>
      'عذراً، يجب تحميل أوقات الصلاة أولاً للتاريخ المحدد ليتمكن المساعد من تعديل الجدول.';

  @override
  String get assistantInputHint => 'اطلب من ميقاف تنظيم يومك...';

  @override
  String assistantTaskAddedToast(String title) {
    return 'تمت إضافة مهمة \"$title\" بنجاح وتعديلها تلقائياً مع الصلاة! ✨';
  }

  @override
  String assistantTaskDeletedToast(String title) {
    return 'تم حذف مهمة \"$title\" بنجاح.';
  }

  @override
  String get settingsAccountSection => 'الحساب والملف الشخصي';

  @override
  String get settingsProfileTitle => 'الملف الشخصي والمزامنة';

  @override
  String get settingsProfileSubtitleGuest =>
      'وضع الضيف • سجل دخولك لحفظ جداولك سحابياً';

  @override
  String get settingsProfileSubtitleSignedIn =>
      'متصل بحسابك • مزامنة سحابية تلقائية';

  @override
  String get settingsSchedulesSection => 'إدارة الجداول والروتين';

  @override
  String get settingsWeeklyTitle => 'الجدول الأسبوعي الثابت';

  @override
  String get settingsWeeklySubtitle => 'تخصيص روتين متكرر لجميع أيام الأسبوع';

  @override
  String get settingsRamadanTitle => 'جدول شهر رمضان المبارك';

  @override
  String get settingsRamadanSubtitle =>
      'تخصيص روتين العبادة والجدول اليومي لشهر رمضان';

  @override
  String get settingsTemplatesTitle => 'قوالب الأيام المميزة';

  @override
  String get settingsTemplatesSubtitle =>
      'تخصيص وتطبيق قوالب لأيام وتواريخ خاصة';

  @override
  String get settingsAiPrayerSection => 'الذكاء الاصطناعي وأوقات الصلاة';

  @override
  String get settingsApiKeysTitle => 'مزودي الذكاء الاصطناعي (API Keys)';

  @override
  String get settingsApiKeysSubtitle =>
      'ربط Gemini, OpenAI, Claude, DeepSeek, Groq...';

  @override
  String get settingsPrayerTitle => 'إعدادات أوقات وتنبيهات الصلاة';

  @override
  String get settingsPrayerSubtitle =>
      'تخصيص فترات وبداية/نهاية الصلوات وطرق الحساب';

  @override
  String get settingsGeneralSection => 'إدارة الإعدادات العامة';

  @override
  String get settingsLanguageTitle => 'لغة التطبيق';

  @override
  String get settingsLanguageSubtitle =>
      'التبديل بين العربية والإنجليزية في جميع الواجهات';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsConfirmDeleteTitle => 'تأكيد حذف المهام';

  @override
  String get settingsConfirmDeleteSubtitle =>
      'إظهار نافذة تنبيه لتأكيد الحذف قبل حذف أي مهمة من الجدول';

  @override
  String get confirmDeleteEnabledToast => 'تم تفعيل تنبيه تأكيد الحذف 🔔';

  @override
  String get confirmDeleteDisabledToast => 'تم تعطيل تنبيه تأكيد الحذف 🔕';

  @override
  String get settingsToursUpdatesSection => 'الجولات والتحديثات';

  @override
  String get settingsCheckUpdatesTitle => 'التحقق من وجود تحديثات';

  @override
  String get settingsCheckUpdatesSubtitle =>
      'البحث عن إصدارات أحدث وتثبيتها مباشرة بضغطة زر';

  @override
  String get checkAction => 'فحص 🔄';

  @override
  String get settingsUpdateHistoryTitle => 'سجل التحديثات ومزايا الإصدارات';

  @override
  String get settingsUpdateHistorySubtitle =>
      'استعرض كل ما أُضيف في كل إصدار وشاهد جولة المزايا';

  @override
  String get settingsReplayTourTitle => 'إعادة الجولة التعريفية الأساسية';

  @override
  String get settingsReplayTourSubtitle =>
      'استعرض جولة سريعة لأهم أقسام ومزايا ميقاف الأساسية';

  @override
  String get settingsAutoWhatsNewTitle => 'إظهار مزايا التحديث تلقائياً';

  @override
  String get settingsAutoWhatsNewSubtitle =>
      'عرض نافذة ما الجديد تلقائياً بعد كل تحديث للتطبيق';

  @override
  String get settingsResetTitle => 'إعادة ضبط الإعدادات';

  @override
  String get settingsResetSubtitle =>
      'مسح التفضيلات واستعادة الوضع الافتراضي للتطبيق';

  @override
  String get resetButtonLabel => 'إعادة ضبط';

  @override
  String get resetConfirmMessage =>
      'هل أنت متأكد من رغبتك في إعادة ضبط جميع الإعدادات للوضع الافتراضي؟';

  @override
  String get resetSuccessToast => 'تمت استعادة الإعدادات الافتراضية بنجاح! 🔄';

  @override
  String get aboutAppName => 'تطبيق ميقاف (Meeqaf)';

  @override
  String aboutAppVersion(String version) {
    return 'الإصدار $version • النسخة الفخمة';
  }

  @override
  String get aboutAppCopyright =>
      'صُنع بكل حب بواسطة EHABOOO © جميع الحقوق محفوظة';

  @override
  String get dayMonday => 'الاثنين';

  @override
  String get dayTuesday => 'الثلاثاء';

  @override
  String get dayWednesday => 'الأربعاء';

  @override
  String get dayThursday => 'الخميس';

  @override
  String get dayFriday => 'الجمعة';

  @override
  String get daySaturday => 'السبت';

  @override
  String get daySunday => 'الأحد';

  @override
  String get taskSheetAddTitle => 'إضافة مهمة في ميقاف';

  @override
  String get taskSheetEditTitle => 'تعديل المهمة';

  @override
  String get taskSheetRepeatDay => 'يوم التكرار';

  @override
  String get taskSheetTitleLabel => 'عنوان المهمة';

  @override
  String get taskSheetDescLabel => 'تفاصيل إضافية (اختياري)';

  @override
  String get taskSheetTimingTitle => 'توقيت المهمة والمدة';

  @override
  String taskSheetDuration(String duration) {
    return 'المدة: $duration';
  }

  @override
  String get taskSheetStartTime => 'وقت البدء';

  @override
  String get taskSheetEndTime => 'وقت الانتهاء';

  @override
  String get taskSheetSleepTitle => 'هذه المهمة تمثل وقت النوم';

  @override
  String get taskSheetSleepSubtitle =>
      'سيقوم التطبيق بكتم الإشعارات وتلوينها بلون نوم مخصص';

  @override
  String get taskSheetSleepWarning =>
      '⚠️ تنبيه حرج: يرجى التأكد من عدم النوم عن أداء الصلاة المكتوبة في وقتها!';

  @override
  String get taskSheetPrayerReactionTitle =>
      'التفاعل مع أوقات الصلاة المتقاطعة';

  @override
  String get reactionShiftTitle => '⏩ إزاحة المهمة بعد الصلاة';

  @override
  String get reactionShiftSubtitle =>
      'تبدأ المهمة فور انتهاء وقت الصلاة المحدد';

  @override
  String get reactionShiftBeforeTitle => '⏪ إزاحة المهمة قبل الصلاة';

  @override
  String get reactionShiftBeforeSubtitle =>
      'يتم تقديم المهمة لتنتهي قبل دخول وقت الصلاة';

  @override
  String get reactionPauseTitle => '⏸️ تقطيع المهمة (إيقاف مؤقت)';

  @override
  String get reactionPauseSubtitle => 'أداء جزء قبل الصلاة وتكملة الباقي بعدها';

  @override
  String get reactionCancelTitle => '✂️ إلغاء الجزء المتعارض فقط';

  @override
  String get reactionCancelSubtitle => 'تقليص المهمة بما يغطي وقت الصلاة فقط';

  @override
  String get reactionNoneTitle => '⏺️ إبقاء كما هي (بدون تغيير)';

  @override
  String get reactionNoneSubtitle =>
      'المحافظة على موعد المهمة الأصلي بدون تعديل';

  @override
  String get taskSheetApplyWeeklyTitle => 'اعتماد التعديل على الروتين الأسبوعي';

  @override
  String get taskSheetApplyWeeklyOn =>
      'سيتم تطبيق التعديل على هذا اليوم وكافة الأسابيع القادمة في الروتين الأسبوعي 🔄';

  @override
  String get taskSheetApplyWeeklyOff =>
      'سيتم تطبيق التعديل على جدول هذا اليوم فقط دون التأثير على باقي الأسابيع 📅';

  @override
  String get taskSheetSaveEdits => 'حفظ التعديلات';

  @override
  String get taskSheetSaveNew => 'حفظ المهمة في ميقاف';

  @override
  String get taskTitleRequiredToast => 'الرجاء إدخال عنوان المهمة';

  @override
  String get taskZeroDurationToast =>
      'وقت البدء والانتهاء متطابقان (المدة 0 دقيقة)، يرجى تحديد فترة زمنية للمهمة';

  @override
  String get taskUpdatedWeeklyToast =>
      'تم حفظ التعديل وتطبيقه على الروتين الأسبوعي بنجاح! 🔄';

  @override
  String get taskUpdatedSingleToast =>
      'تم حفظ التعديل لهذا اليوم المحدد فقط بنجاح! 📅';

  @override
  String get taskAddedToast => 'تمت إضافة المهمة بنجاح في ميقاف ✨';

  @override
  String get taskConflictTitle => 'تعارض في المواعيد!';

  @override
  String get taskConflictTrim => 'قص واقتطاع أوقات المهام المتعارضة';

  @override
  String get taskConflictDelete => 'حذف واستبدال المهام المتعارضة تماماً';

  @override
  String get taskConflictCancel => 'إلغاء الإضافة';

  @override
  String get apiPrivacyBannerTitle => 'خصوصية مفاتيحك أولوية قصوى';

  @override
  String get apiPrivacyBannerBody =>
      'تُحفظ جميع مفاتيح الذكاء الاصطناعي والروابط المخصصة محلياً على هذا الجهاز فقط، ولا تُرفع أو تُزامن مع السحابة إطلاقاً حتى عند تسجيل الدخول.';

  @override
  String get apiScreenTitle => 'مزودي الذكاء الاصطناعي و الـ API';

  @override
  String get apiActiveProviderBadge => 'المزود النشط حالياً';

  @override
  String get apiEndpointLabel => 'رابط السيرفر المخصص (Endpoint URL):';

  @override
  String get apiKeyLabel => 'مفتاح الـ API Key:';

  @override
  String get apiModelLabel => 'النموذج:';

  @override
  String get apiCustomModelTooltip => 'كتابة اسم نموذج مخصص يدوياً';

  @override
  String get apiSaveBtn => 'حفظ';

  @override
  String apiWebsiteLabel(String url) {
    return 'الموقع: $url';
  }

  @override
  String get prayerSettingsTitle => 'إعدادات أوقات الصلاة';

  @override
  String get prayerCalcMethodTitle => 'طريقة حساب أوقات الصلاة';

  @override
  String get prayerCalcMethodSubtitle =>
      'الجهة المعتمدة لحساب درجات الشفق وزوايا الصلاة في منطقتك';

  @override
  String get prayerCalcUpdatedToast => 'تم تحديث طريقة حساب أوقات الصلاة! 🕌';

  @override
  String get prayerCustomizePeriodsTitle => 'تخصيص فترات وبداية/نهاية كل صلاة:';

  @override
  String get weeklyTitle => 'الجدول الأسبوعي الثابت';

  @override
  String get weeklyImportBtn => 'استيراد يوم آخر';

  @override
  String get weeklyCopyDialogTitle => 'نسخ جدول من يوم آخر';

  @override
  String get weeklyCopyDialogDesc =>
      'اختر اليوم الذي تريد استيراد ونسخ مهامه إلى هذا اليوم:';

  @override
  String get weeklyImportConfirm => 'استيراد ونسخ';

  @override
  String get weeklyEmptyMsg =>
      'لا توجد مهام روتينية مضافة لهذا اليوم.\nالأوقات غير المحددة تعتبر تلقائياً \"وقت فراغ\".';

  @override
  String get weeklyAddRoutineBtn => 'إضافة مهمة روتينية';

  @override
  String get ramadanTitle => 'جدول شهر رمضان المبارك';

  @override
  String get ramadanAutoTitle => 'تفعيل وضع جدول رمضان تلقائياً';

  @override
  String get ramadanAutoSubtitle =>
      'استبدال الروتين العادي بجدول رمضان وإرسال تنبيهات العبادة';

  @override
  String get ramadanCopyTitle => 'نسخ جدول يوم رمضاني';

  @override
  String get ramadanCopyDesc =>
      'اختر اليوم الرمضاني المصدر لنسخ مهامه إلى هذا اليوم:';

  @override
  String get templatesTitle => 'قوالب الأيام المميزة';

  @override
  String get templatesApplyCardTitle => 'تطبيق قالب روتين على يوم مميز';

  @override
  String get templatesApplyCardDesc =>
      'يمكنك اختيار تاريخ يوم مميز مستقبلي (مثل يوم إجازة، سفر، أو مناسبة) ونسخ روتين أحد أيام الأسبوع إليه للتعديل عليه مباشرة دون الحاجة للبدء من الصفر.';

  @override
  String get templatesSelectSourceDay => 'اختر يوم الأسبوع (المصدر/القالب):';

  @override
  String get templatesSelectTargetDate =>
      'اختر التاريخ المستهدف (اليوم المميز):';

  @override
  String templatesSelectedDate(String date) {
    return 'التاريخ المختار: $date';
  }

  @override
  String get templatesApplyBtn => 'تطبيق كقالب لليوم المميز';

  @override
  String get profileTitle => 'الملف الشخصي والحساب';

  @override
  String get profileDisplayNameLabel => 'الاسم المعروض';

  @override
  String get profileSaveNameBtn => 'حفظ الاسم';

  @override
  String get profileNameSavedToast => 'تم تحديث اسمك بنجاح ✨';

  @override
  String get profileGuestMode => 'وضع الضيف (محلي)';

  @override
  String get profileSyncConnected => 'متصل بالمزامنة السحابية';

  @override
  String get profileSyncSyncing => 'جارٍ المزامنة...';

  @override
  String get profileSyncOffline => 'غير متصل — التغييرات محفوظة محلياً';

  @override
  String get profileSyncNowBtn => 'مزامنة الآن';

  @override
  String get profileStatsTitle => 'إحصائياتك السريعة';

  @override
  String get profileStatTodayTasks => 'مهام اليوم';

  @override
  String get profileStatRoutines => 'مهام روتينية';

  @override
  String get profileStatTemplates => 'أيام مخصصة';

  @override
  String get profileCommitmentTitle => 'نقاط الالتزام والإنجاز';

  @override
  String get profileCommitmentSoon => 'قريباً في تحديث قادم';

  @override
  String get profileCommitmentDesc =>
      'تتبّع سلسلة التزامك بالصلوات وإنجاز مهامك اليومية بنقاط ومكافآت تحفيزية.';

  @override
  String get profileAvatarSectionTitle =>
      'استوديو الأفاتارات (50 تصميماً فنياً)';

  @override
  String get profileUploadPhotoBtn => 'رفع صورة من الجهاز';

  @override
  String get profileRemovePhotoBtn => 'استخدام أفاتار فني';

  @override
  String get profilePhotoUpdatedToast => 'تم تحديث صورتك الشخصية بنجاح ✨';

  @override
  String get profileEditTitle => 'تعديل الاسم والنبذة';

  @override
  String get profileBioLabel => 'نبذة أو هدفك اليومي (اختياري)';

  @override
  String get profileBioHint =>
      'مثال: طالب هندسة • أسعى لترتيب مهامي حول الصلوات';

  @override
  String get profileSavedToast => 'تم حفظ بيانات ملفك الشخصي';

  @override
  String get profileSignInHeroBtn => 'تسجيل الدخول والمزامنة';

  @override
  String get profileMoreMenuTooltip => 'خيارات الحساب';

  @override
  String get avatarCatCelestial => 'سماوي';

  @override
  String get avatarCatGeometry => 'زخارف';

  @override
  String get avatarCatNature => 'طبيعة';

  @override
  String get avatarCatNeon => 'نيون';

  @override
  String get avatarCatEmblems => 'رموز';

  @override
  String get authScreenTitle => 'تسجيل الدخول';

  @override
  String get authWelcomeHeadline => 'أهلاً بك في حساب ميقاف';

  @override
  String get authCardSignInTitle => 'سجّل دخولك للمزامنة السحابية الفورية';

  @override
  String get authCardSignInSubtitle =>
      'احفظ جداولك وروتينك وإعداداتك بأمان لتعمل معك على جميع أجهزتك تلقائياً.';

  @override
  String get authContinueGoogle => 'المتابعة بحساب Google';

  @override
  String get authSignInWithEmailOption => 'الدخول بالبريد الإلكتروني';

  @override
  String get authOrDivider => 'أو';

  @override
  String get authCreateAccountTitle => 'تسجيل حساب جديد';

  @override
  String get authCreateAccountSubtitle =>
      'أنشئ حسابك السحابي لحفظ جداولك ومزامنتها فوراً.';

  @override
  String get authQuickGoogleSignUp => 'التسجيل السريع عبر Google';

  @override
  String get authOrEmailSignUp => 'أو أنشئ حساباً بالبريد الإلكتروني';

  @override
  String get authEmailLabel => 'البريد الإلكتروني';

  @override
  String get authPasswordLabel => 'كلمة المرور';

  @override
  String get authConfirmPasswordLabel => 'تأكيد كلمة المرور';

  @override
  String get authPasswordMismatchToast => 'كلمتا المرور غير متطابقتين';

  @override
  String get authPasswordTooShortToast => 'كلمة المرور يجب أن لا تقل عن 6 أحرف';

  @override
  String get authNameRequiredToast => 'يرجى كتابة الاسم المعروض';

  @override
  String get authOptionalSectionTitle => 'بيانات إضافية (اختيارية)';

  @override
  String get authChooseAvatarLabel => 'اختر أفاتاراً سريعاً أو ارفع صورتك';

  @override
  String get authBrowseAllAvatarsBtn => 'عرض الـ 50 أفاتاراً';

  @override
  String get authCreateAndStartBtn => 'إنشاء الحساب والانطلاق';

  @override
  String get authSignInBtn => 'تسجيل الدخول';

  @override
  String get authSignUpBtn => 'إنشاء حساب جديد';

  @override
  String get authToggleToSignUp => 'ليس لديك حساب؟ أنشئ حساباً جديداً';

  @override
  String get authToggleToSignIn => 'لديك حساب بالفعل؟ سجّل الدخول';

  @override
  String get authForgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get authResetSentToast =>
      'تم إرسال رابط استعادة كلمة المرور إلى بريدك الإلكتروني ✉️';

  @override
  String get authSignOutBtn => 'تسجيل الخروج';

  @override
  String get authDeleteAccountBtn => 'حذف الحساب نهائياً';

  @override
  String get authDeleteConfirmTitle => 'حذف الحساب نهائياً';

  @override
  String get authDeleteConfirmDesc =>
      'سيتم حذف حسابك وجميع بياناتك السحابية نهائياً ولا يمكن التراجع عن هذا الإجراء. هل أنت متأكد؟';

  @override
  String get authSignedOutToast => 'تم تسجيل الخروج بنجاح';

  @override
  String get syncConflictTitle => 'تعارض بين بيانات الجهاز والحساب';

  @override
  String get syncConflictDesc =>
      'وجدنا جداول ومهام محفوظة على هذا الجهاز وأيضاً في حسابك السحابي. كيف تفضّل المتابعة؟';

  @override
  String get syncConflictMergeTitle => 'دمج البيانات معاً (موصى به)';

  @override
  String get syncConflictMergeDesc =>
      'الاحتفاظ بجميع مهامك المحلية وإضافتها إلى مهام الحساب بدون فقدان أي شيء.';

  @override
  String get syncConflictCloudTitle => 'اعتماد بيانات الحساب السحابي';

  @override
  String get syncConflictCloudDesc =>
      'استبدال البيانات المحلية الموجودة على هذا الجهاز بنسخة حسابك السحابية.';

  @override
  String get syncConflictLocalTitle => 'اعتماد بيانات هذا الجهاز';

  @override
  String get syncConflictLocalDesc =>
      'رفع بيانات هذا الجهاز لتصبح النسخة الأساسية في حسابك السحابي.';

  @override
  String get welcomeModalTitle => 'مرحباً بك في ميقاف 🌙';

  @override
  String get welcomeModalBody =>
      'تطبيقك الذكي لترتيب يومك حول مواقيت الصلاة بمرونة وأناقة.\nهل ترغب في جولة سريعة وممتعة على أهم المزايا؟';

  @override
  String get welcomeStartTourBtn => 'ابدأ الجولة السريعة ✨';

  @override
  String get welcomeSkipBtn => 'تخطي الآن';

  @override
  String get whatsNewTitle => 'ما الجديد في ميقاف ✨';

  @override
  String whatsNewVersionRange(String version) {
    return 'ملخص المزايا الجديدة حتى الإصدار $version';
  }

  @override
  String get whatsNewTakeTourBtn => 'أرني في جولة';

  @override
  String get whatsNewGotItBtn => 'رائع، حسناً!';

  @override
  String tourStepBadge(String label, int current, int total) {
    return '$label • $current/$total';
  }

  @override
  String get tourOnboardingLabel => 'الجولة الأساسية';

  @override
  String get tourPrevBtn => 'السابق';

  @override
  String get tourNextBtn => 'التالي';

  @override
  String get tourFinishBtn => 'إنهاء الجولة';

  @override
  String get tourSkipBtn => 'تخطي';

  @override
  String get updateHistoryTitle => 'سجل التحديثات';

  @override
  String get updateHistorySubtitle => 'كل ما أُضيف وحُسّن في مسيرة ميقاف';

  @override
  String get updateHistoryCurrentBadge => 'الإصدار الحالي';

  @override
  String get updateHistoryShowTourBtn => 'عرض جولة لهذا التحديث';

  @override
  String get updateHistoryTextOnlyNote =>
      'تحسينات داخلية وسرعة استجابة (لا تتطلب جولة مرئية)';

  @override
  String get updateDialogTitle => 'تحديث جديد متوفر لميقاف ✨';

  @override
  String updateDialogMissedMulti(int count) {
    return 'ما الجديد عبر $count تحديثات فائتة:';
  }

  @override
  String get updateDialogMissedSingle => 'ما الجديد في هذا الإصدار:';

  @override
  String get updateDialogLaterBtn => 'لاحقاً';

  @override
  String get updateDialogInstallBtn => 'تحديث وتثبيت الآن 🚀';

  @override
  String get updateDialogDownloadingBtn => 'جارٍ التحميل...';
}
