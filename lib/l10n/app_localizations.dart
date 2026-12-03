import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In ar, this message translates to:
  /// **'ميقاف - Meeqaf'**
  String get appTitle;

  /// No description provided for @navDashboard.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get navDashboard;

  /// No description provided for @navCalendar.
  ///
  /// In ar, this message translates to:
  /// **'التقويم'**
  String get navCalendar;

  /// No description provided for @navAssistant.
  ///
  /// In ar, this message translates to:
  /// **'المساعد'**
  String get navAssistant;

  /// No description provided for @navSettings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get navSettings;

  /// No description provided for @appBarDaily.
  ///
  /// In ar, this message translates to:
  /// **'ميقاف • اليومي'**
  String get appBarDaily;

  /// No description provided for @appBarCalendar.
  ///
  /// In ar, this message translates to:
  /// **'تقويم ميقاف'**
  String get appBarCalendar;

  /// No description provided for @appBarAssistant.
  ///
  /// In ar, this message translates to:
  /// **'ميقاف AI'**
  String get appBarAssistant;

  /// No description provided for @appBarSettings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get appBarSettings;

  /// No description provided for @appBarDefault.
  ///
  /// In ar, this message translates to:
  /// **'ميقاف'**
  String get appBarDefault;

  /// No description provided for @lightModeTooltip.
  ///
  /// In ar, this message translates to:
  /// **'الوضع النهاري'**
  String get lightModeTooltip;

  /// No description provided for @darkModeTooltip.
  ///
  /// In ar, this message translates to:
  /// **'الوضع الليلي'**
  String get darkModeTooltip;

  /// No description provided for @noNotifications.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد إشعارات جديدة حالياً'**
  String get noNotifications;

  /// No description provided for @prayerFajr.
  ///
  /// In ar, this message translates to:
  /// **'الفجر'**
  String get prayerFajr;

  /// No description provided for @prayerSunrise.
  ///
  /// In ar, this message translates to:
  /// **'الشروق'**
  String get prayerSunrise;

  /// No description provided for @prayerDhuhr.
  ///
  /// In ar, this message translates to:
  /// **'الظهر'**
  String get prayerDhuhr;

  /// No description provided for @prayerAsr.
  ///
  /// In ar, this message translates to:
  /// **'العصر'**
  String get prayerAsr;

  /// No description provided for @prayerMaghrib.
  ///
  /// In ar, this message translates to:
  /// **'المغرب'**
  String get prayerMaghrib;

  /// No description provided for @prayerIsha.
  ///
  /// In ar, this message translates to:
  /// **'العشاء'**
  String get prayerIsha;

  /// No description provided for @prayerWithName.
  ///
  /// In ar, this message translates to:
  /// **'صلاة {name}'**
  String prayerWithName(String name);

  /// No description provided for @nextPrayerTitle.
  ///
  /// In ar, this message translates to:
  /// **'الصلاة القادمة: {name}'**
  String nextPrayerTitle(String name);

  /// No description provided for @remainingHoursMinutes.
  ///
  /// In ar, this message translates to:
  /// **'متبقي {hours} ساعة و {minutes} دقيقة'**
  String remainingHoursMinutes(int hours, int minutes);

  /// No description provided for @remainingMinutes.
  ///
  /// In ar, this message translates to:
  /// **'متبقي {minutes} دقيقة'**
  String remainingMinutes(int minutes);

  /// No description provided for @todayProgress.
  ///
  /// In ar, this message translates to:
  /// **'إنجاز مهام اليوم'**
  String get todayProgress;

  /// No description provided for @progressRatio.
  ///
  /// In ar, this message translates to:
  /// **'{completed} من {total} ({percent}%)'**
  String progressRatio(int completed, int total, int percent);

  /// No description provided for @filterAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل ({count})'**
  String filterAll(int count);

  /// No description provided for @filterRemaining.
  ///
  /// In ar, this message translates to:
  /// **'المتبقية ({count})'**
  String filterRemaining(int count);

  /// No description provided for @filterCompleted.
  ///
  /// In ar, this message translates to:
  /// **'المكتملة ({count})'**
  String filterCompleted(int count);

  /// No description provided for @filterPrayers.
  ///
  /// In ar, this message translates to:
  /// **'الصلوات'**
  String get filterPrayers;

  /// No description provided for @filterSleep.
  ///
  /// In ar, this message translates to:
  /// **'النوم'**
  String get filterSleep;

  /// No description provided for @dashboardScheduleTitle.
  ///
  /// In ar, this message translates to:
  /// **'جدول اليوم في ميقاف'**
  String get dashboardScheduleTitle;

  /// No description provided for @dashboardEmptyFilter.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مهام مطابقة لهذا الفلتر اليوم.'**
  String get dashboardEmptyFilter;

  /// No description provided for @dashboardRefreshed.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث جدول اليوم ومواقيت الصلاة 🔄'**
  String get dashboardRefreshed;

  /// No description provided for @prayerLoadError.
  ///
  /// In ar, this message translates to:
  /// **'خطأ في جلب أوقات الصلاة: {error}'**
  String prayerLoadError(String error);

  /// No description provided for @freeTimeTapToAdd.
  ///
  /// In ar, this message translates to:
  /// **'وقت فراغ - اضغط للإضافة'**
  String get freeTimeTapToAdd;

  /// No description provided for @prayerEndedBadge.
  ///
  /// In ar, this message translates to:
  /// **'انتهى وقتها'**
  String get prayerEndedBadge;

  /// No description provided for @prayerObligatoryBadge.
  ///
  /// In ar, this message translates to:
  /// **'صلاة مفروضة'**
  String get prayerObligatoryBadge;

  /// No description provided for @prayerEndedDesc.
  ///
  /// In ar, this message translates to:
  /// **'انقضى وقت أداء هذه الصلاة'**
  String get prayerEndedDesc;

  /// No description provided for @prayerActiveDesc.
  ///
  /// In ar, this message translates to:
  /// **'وقت الصلاة المفروضة وأداء السنن'**
  String get prayerActiveDesc;

  /// No description provided for @sleepQuietDesc.
  ///
  /// In ar, this message translates to:
  /// **'وضع الهدوء وكتم الإشعارات مفعل'**
  String get sleepQuietDesc;

  /// No description provided for @badgeContinuation.
  ///
  /// In ar, this message translates to:
  /// **'تكملة'**
  String get badgeContinuation;

  /// No description provided for @badgePast.
  ///
  /// In ar, this message translates to:
  /// **'مضى وقتها'**
  String get badgePast;

  /// No description provided for @badgeCompleted.
  ///
  /// In ar, this message translates to:
  /// **'مكتملة ✓'**
  String get badgeCompleted;

  /// No description provided for @badgeEnded.
  ///
  /// In ar, this message translates to:
  /// **'انتهت'**
  String get badgeEnded;

  /// No description provided for @badgeFlexible.
  ///
  /// In ar, this message translates to:
  /// **'مرن'**
  String get badgeFlexible;

  /// No description provided for @badgeFixed.
  ///
  /// In ar, this message translates to:
  /// **'ثابت'**
  String get badgeFixed;

  /// No description provided for @badgeSleep.
  ///
  /// In ar, this message translates to:
  /// **'نوم'**
  String get badgeSleep;

  /// No description provided for @badgeRamadan.
  ///
  /// In ar, this message translates to:
  /// **'رمضان'**
  String get badgeRamadan;

  /// No description provided for @taskDoneToast.
  ///
  /// In ar, this message translates to:
  /// **'أحسنت! تم إنجاز المهمة بنجاح 🎯'**
  String get taskDoneToast;

  /// No description provided for @taskUndoneToast.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء تحديد إنجاز المهمة 🔄'**
  String get taskUndoneToast;

  /// No description provided for @tooltipMarkDone.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء المهمة'**
  String get tooltipMarkDone;

  /// No description provided for @tooltipUnmarkDone.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الإنجاز'**
  String get tooltipUnmarkDone;

  /// No description provided for @calendarPrevDay.
  ///
  /// In ar, this message translates to:
  /// **'اليوم السابق'**
  String get calendarPrevDay;

  /// No description provided for @calendarNextDay.
  ///
  /// In ar, this message translates to:
  /// **'اليوم التالي'**
  String get calendarNextDay;

  /// No description provided for @calendarBackToday.
  ///
  /// In ar, this message translates to:
  /// **'العودة لليوم الحالي'**
  String get calendarBackToday;

  /// No description provided for @calendarTodayBadge.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get calendarTodayBadge;

  /// No description provided for @calendarPrayerTimesTitle.
  ///
  /// In ar, this message translates to:
  /// **'أوقات الصلاة المعتمدة لليوم'**
  String get calendarPrayerTimesTitle;

  /// No description provided for @calendarTasksForDate.
  ///
  /// In ar, this message translates to:
  /// **'المهام المقررة في هذا التاريخ'**
  String get calendarTasksForDate;

  /// No description provided for @calendarTasksCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} مهام'**
  String calendarTasksCount(int count);

  /// No description provided for @calendarEmptyTasks.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مهام مقررة لهذا اليوم. اضغط على زر الإضافة (+) لإدراج مهمة.'**
  String get calendarEmptyTasks;

  /// No description provided for @calendarRefreshed.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث جدول التقويم ومواقيت الصلاة 🔄'**
  String get calendarRefreshed;

  /// No description provided for @tooltipEditTask.
  ///
  /// In ar, this message translates to:
  /// **'تعديل المهمة'**
  String get tooltipEditTask;

  /// No description provided for @tooltipDeleteTaskDay.
  ///
  /// In ar, this message translates to:
  /// **'حذف المهمة من هذا اليوم'**
  String get tooltipDeleteTaskDay;

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد حذف المهمة'**
  String get deleteConfirmTitle;

  /// No description provided for @deleteConfirmMessage.
  ///
  /// In ar, this message translates to:
  /// **'هل أنت متأكد من رغبتك في حذف المهمة \"{title}\" من جدول هذا اليوم؟'**
  String deleteConfirmMessage(String title);

  /// No description provided for @deleteDontAskAgain.
  ///
  /// In ar, this message translates to:
  /// **'عدم تذكيري مرة أخرى'**
  String get deleteDontAskAgain;

  /// No description provided for @cancelAction.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancelAction;

  /// No description provided for @deleteAction.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get deleteAction;

  /// No description provided for @taskDeletedDayToast.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف المهمة من جدول هذا اليوم بنجاح 🗑️'**
  String get taskDeletedDayToast;

  /// No description provided for @assistantWelcome.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً بك! أنا مساعدك الذكي ميقاف AI. كيف يمكنني مساعدتك في تخطيط وجدولة يومك بما يتناسب مع صلواتك اليوم؟ يمكنك إخباري بجدولك المعتاد وسأقوم بتعديله لك تلقائياً.'**
  String get assistantWelcome;

  /// No description provided for @assistantLoadPrayerFirst.
  ///
  /// In ar, this message translates to:
  /// **'عذراً، يجب تحميل أوقات الصلاة أولاً للتاريخ المحدد ليتمكن المساعد من تعديل الجدول.'**
  String get assistantLoadPrayerFirst;

  /// No description provided for @assistantInputHint.
  ///
  /// In ar, this message translates to:
  /// **'اطلب من ميقاف تنظيم يومك...'**
  String get assistantInputHint;

  /// No description provided for @assistantTaskAddedToast.
  ///
  /// In ar, this message translates to:
  /// **'تمت إضافة مهمة \"{title}\" بنجاح وتعديلها تلقائياً مع الصلاة! ✨'**
  String assistantTaskAddedToast(String title);

  /// No description provided for @assistantTaskDeletedToast.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف مهمة \"{title}\" بنجاح.'**
  String assistantTaskDeletedToast(String title);

  /// No description provided for @settingsAccountSection.
  ///
  /// In ar, this message translates to:
  /// **'الحساب والملف الشخصي'**
  String get settingsAccountSection;

  /// No description provided for @settingsProfileTitle.
  ///
  /// In ar, this message translates to:
  /// **'الملف الشخصي والمزامنة'**
  String get settingsProfileTitle;

  /// No description provided for @settingsProfileSubtitleGuest.
  ///
  /// In ar, this message translates to:
  /// **'وضع الضيف • سجل دخولك لحفظ جداولك سحابياً'**
  String get settingsProfileSubtitleGuest;

  /// No description provided for @settingsProfileSubtitleSignedIn.
  ///
  /// In ar, this message translates to:
  /// **'متصل بحسابك • مزامنة سحابية تلقائية'**
  String get settingsProfileSubtitleSignedIn;

  /// No description provided for @settingsSchedulesSection.
  ///
  /// In ar, this message translates to:
  /// **'إدارة الجداول والروتين'**
  String get settingsSchedulesSection;

  /// No description provided for @settingsWeeklyTitle.
  ///
  /// In ar, this message translates to:
  /// **'الجدول الأسبوعي الثابت'**
  String get settingsWeeklyTitle;

  /// No description provided for @settingsWeeklySubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تخصيص روتين متكرر لجميع أيام الأسبوع'**
  String get settingsWeeklySubtitle;

  /// No description provided for @settingsRamadanTitle.
  ///
  /// In ar, this message translates to:
  /// **'جدول شهر رمضان المبارك'**
  String get settingsRamadanTitle;

  /// No description provided for @settingsRamadanSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تخصيص روتين العبادة والجدول اليومي لشهر رمضان'**
  String get settingsRamadanSubtitle;

  /// No description provided for @settingsTemplatesTitle.
  ///
  /// In ar, this message translates to:
  /// **'قوالب الأيام المميزة'**
  String get settingsTemplatesTitle;

  /// No description provided for @settingsTemplatesSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تخصيص وتطبيق قوالب لأيام وتواريخ خاصة'**
  String get settingsTemplatesSubtitle;

  /// No description provided for @settingsAiPrayerSection.
  ///
  /// In ar, this message translates to:
  /// **'الذكاء الاصطناعي وأوقات الصلاة'**
  String get settingsAiPrayerSection;

  /// No description provided for @settingsApiKeysTitle.
  ///
  /// In ar, this message translates to:
  /// **'مزودي الذكاء الاصطناعي (API Keys)'**
  String get settingsApiKeysTitle;

  /// No description provided for @settingsApiKeysSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'ربط Gemini, OpenAI, Claude, DeepSeek, Groq...'**
  String get settingsApiKeysSubtitle;

  /// No description provided for @settingsPrayerTitle.
  ///
  /// In ar, this message translates to:
  /// **'إعدادات أوقات وتنبيهات الصلاة'**
  String get settingsPrayerTitle;

  /// No description provided for @settingsPrayerSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تخصيص فترات وبداية/نهاية الصلوات وطرق الحساب'**
  String get settingsPrayerSubtitle;

  /// No description provided for @settingsGeneralSection.
  ///
  /// In ar, this message translates to:
  /// **'إدارة الإعدادات العامة'**
  String get settingsGeneralSection;

  /// No description provided for @settingsLanguageTitle.
  ///
  /// In ar, this message translates to:
  /// **'لغة التطبيق'**
  String get settingsLanguageTitle;

  /// No description provided for @settingsLanguageSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'التبديل بين العربية والإنجليزية في جميع الواجهات'**
  String get settingsLanguageSubtitle;

  /// No description provided for @languageArabic.
  ///
  /// In ar, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In ar, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @settingsConfirmDeleteTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد حذف المهام'**
  String get settingsConfirmDeleteTitle;

  /// No description provided for @settingsConfirmDeleteSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'إظهار نافذة تنبيه لتأكيد الحذف قبل حذف أي مهمة من الجدول'**
  String get settingsConfirmDeleteSubtitle;

  /// No description provided for @confirmDeleteEnabledToast.
  ///
  /// In ar, this message translates to:
  /// **'تم تفعيل تنبيه تأكيد الحذف 🔔'**
  String get confirmDeleteEnabledToast;

  /// No description provided for @confirmDeleteDisabledToast.
  ///
  /// In ar, this message translates to:
  /// **'تم تعطيل تنبيه تأكيد الحذف 🔕'**
  String get confirmDeleteDisabledToast;

  /// No description provided for @settingsToursUpdatesSection.
  ///
  /// In ar, this message translates to:
  /// **'الجولات والتحديثات'**
  String get settingsToursUpdatesSection;

  /// No description provided for @settingsCheckUpdatesTitle.
  ///
  /// In ar, this message translates to:
  /// **'التحقق من وجود تحديثات'**
  String get settingsCheckUpdatesTitle;

  /// No description provided for @settingsCheckUpdatesSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'البحث عن إصدارات أحدث وتثبيتها مباشرة بضغطة زر'**
  String get settingsCheckUpdatesSubtitle;

  /// No description provided for @checkAction.
  ///
  /// In ar, this message translates to:
  /// **'فحص 🔄'**
  String get checkAction;

  /// No description provided for @settingsUpdateHistoryTitle.
  ///
  /// In ar, this message translates to:
  /// **'سجل التحديثات ومزايا الإصدارات'**
  String get settingsUpdateHistoryTitle;

  /// No description provided for @settingsUpdateHistorySubtitle.
  ///
  /// In ar, this message translates to:
  /// **'استعرض كل ما أُضيف في كل إصدار وشاهد جولة المزايا'**
  String get settingsUpdateHistorySubtitle;

  /// No description provided for @settingsReplayTourTitle.
  ///
  /// In ar, this message translates to:
  /// **'إعادة الجولة التعريفية الأساسية'**
  String get settingsReplayTourTitle;

  /// No description provided for @settingsReplayTourSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'استعرض جولة سريعة لأهم أقسام ومزايا ميقاف الأساسية'**
  String get settingsReplayTourSubtitle;

  /// No description provided for @settingsAutoWhatsNewTitle.
  ///
  /// In ar, this message translates to:
  /// **'إظهار مزايا التحديث تلقائياً'**
  String get settingsAutoWhatsNewTitle;

  /// No description provided for @settingsAutoWhatsNewSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'عرض نافذة ما الجديد تلقائياً بعد كل تحديث للتطبيق'**
  String get settingsAutoWhatsNewSubtitle;

  /// No description provided for @settingsResetTitle.
  ///
  /// In ar, this message translates to:
  /// **'إعادة ضبط الإعدادات'**
  String get settingsResetTitle;

  /// No description provided for @settingsResetSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'مسح التفضيلات واستعادة الوضع الافتراضي للتطبيق'**
  String get settingsResetSubtitle;

  /// No description provided for @resetButtonLabel.
  ///
  /// In ar, this message translates to:
  /// **'إعادة ضبط'**
  String get resetButtonLabel;

  /// No description provided for @resetConfirmMessage.
  ///
  /// In ar, this message translates to:
  /// **'هل أنت متأكد من رغبتك في إعادة ضبط جميع الإعدادات للوضع الافتراضي؟'**
  String get resetConfirmMessage;

  /// No description provided for @resetSuccessToast.
  ///
  /// In ar, this message translates to:
  /// **'تمت استعادة الإعدادات الافتراضية بنجاح! 🔄'**
  String get resetSuccessToast;

  /// No description provided for @aboutAppName.
  ///
  /// In ar, this message translates to:
  /// **'تطبيق ميقاف (Meeqaf)'**
  String get aboutAppName;

  /// No description provided for @aboutAppVersion.
  ///
  /// In ar, this message translates to:
  /// **'الإصدار {version} • النسخة الفخمة'**
  String aboutAppVersion(String version);

  /// No description provided for @aboutAppCopyright.
  ///
  /// In ar, this message translates to:
  /// **'صُنع بكل حب بواسطة EHABOOO © جميع الحقوق محفوظة'**
  String get aboutAppCopyright;

  /// No description provided for @dayMonday.
  ///
  /// In ar, this message translates to:
  /// **'الاثنين'**
  String get dayMonday;

  /// No description provided for @dayTuesday.
  ///
  /// In ar, this message translates to:
  /// **'الثلاثاء'**
  String get dayTuesday;

  /// No description provided for @dayWednesday.
  ///
  /// In ar, this message translates to:
  /// **'الأربعاء'**
  String get dayWednesday;

  /// No description provided for @dayThursday.
  ///
  /// In ar, this message translates to:
  /// **'الخميس'**
  String get dayThursday;

  /// No description provided for @dayFriday.
  ///
  /// In ar, this message translates to:
  /// **'الجمعة'**
  String get dayFriday;

  /// No description provided for @daySaturday.
  ///
  /// In ar, this message translates to:
  /// **'السبت'**
  String get daySaturday;

  /// No description provided for @daySunday.
  ///
  /// In ar, this message translates to:
  /// **'الأحد'**
  String get daySunday;

  /// No description provided for @taskSheetAddTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مهمة في ميقاف'**
  String get taskSheetAddTitle;

  /// No description provided for @taskSheetEditTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعديل المهمة'**
  String get taskSheetEditTitle;

  /// No description provided for @taskSheetRepeatDay.
  ///
  /// In ar, this message translates to:
  /// **'يوم التكرار'**
  String get taskSheetRepeatDay;

  /// No description provided for @taskSheetTitleLabel.
  ///
  /// In ar, this message translates to:
  /// **'عنوان المهمة'**
  String get taskSheetTitleLabel;

  /// No description provided for @taskSheetDescLabel.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل إضافية (اختياري)'**
  String get taskSheetDescLabel;

  /// No description provided for @taskSheetTimingTitle.
  ///
  /// In ar, this message translates to:
  /// **'توقيت المهمة والمدة'**
  String get taskSheetTimingTitle;

  /// No description provided for @taskSheetDuration.
  ///
  /// In ar, this message translates to:
  /// **'المدة: {duration}'**
  String taskSheetDuration(String duration);

  /// No description provided for @taskSheetStartTime.
  ///
  /// In ar, this message translates to:
  /// **'وقت البدء'**
  String get taskSheetStartTime;

  /// No description provided for @taskSheetEndTime.
  ///
  /// In ar, this message translates to:
  /// **'وقت الانتهاء'**
  String get taskSheetEndTime;

  /// No description provided for @taskSheetSleepTitle.
  ///
  /// In ar, this message translates to:
  /// **'هذه المهمة تمثل وقت النوم'**
  String get taskSheetSleepTitle;

  /// No description provided for @taskSheetSleepSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'سيقوم التطبيق بكتم الإشعارات وتلوينها بلون نوم مخصص'**
  String get taskSheetSleepSubtitle;

  /// No description provided for @taskSheetSleepWarning.
  ///
  /// In ar, this message translates to:
  /// **'⚠️ تنبيه حرج: يرجى التأكد من عدم النوم عن أداء الصلاة المكتوبة في وقتها!'**
  String get taskSheetSleepWarning;

  /// No description provided for @taskSheetPrayerReactionTitle.
  ///
  /// In ar, this message translates to:
  /// **'التفاعل مع أوقات الصلاة المتقاطعة'**
  String get taskSheetPrayerReactionTitle;

  /// No description provided for @reactionShiftTitle.
  ///
  /// In ar, this message translates to:
  /// **'⏩ إزاحة المهمة بعد الصلاة'**
  String get reactionShiftTitle;

  /// No description provided for @reactionShiftSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تبدأ المهمة فور انتهاء وقت الصلاة المحدد'**
  String get reactionShiftSubtitle;

  /// No description provided for @reactionShiftBeforeTitle.
  ///
  /// In ar, this message translates to:
  /// **'⏪ إزاحة المهمة قبل الصلاة'**
  String get reactionShiftBeforeTitle;

  /// No description provided for @reactionShiftBeforeSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'يتم تقديم المهمة لتنتهي قبل دخول وقت الصلاة'**
  String get reactionShiftBeforeSubtitle;

  /// No description provided for @reactionPauseTitle.
  ///
  /// In ar, this message translates to:
  /// **'⏸️ تقطيع المهمة (إيقاف مؤقت)'**
  String get reactionPauseTitle;

  /// No description provided for @reactionPauseSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'أداء جزء قبل الصلاة وتكملة الباقي بعدها'**
  String get reactionPauseSubtitle;

  /// No description provided for @reactionCancelTitle.
  ///
  /// In ar, this message translates to:
  /// **'✂️ إلغاء الجزء المتعارض فقط'**
  String get reactionCancelTitle;

  /// No description provided for @reactionCancelSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تقليص المهمة بما يغطي وقت الصلاة فقط'**
  String get reactionCancelSubtitle;

  /// No description provided for @reactionNoneTitle.
  ///
  /// In ar, this message translates to:
  /// **'⏺️ إبقاء كما هي (بدون تغيير)'**
  String get reactionNoneTitle;

  /// No description provided for @reactionNoneSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'المحافظة على موعد المهمة الأصلي بدون تعديل'**
  String get reactionNoneSubtitle;

  /// No description provided for @taskSheetApplyWeeklyTitle.
  ///
  /// In ar, this message translates to:
  /// **'اعتماد التعديل على الروتين الأسبوعي'**
  String get taskSheetApplyWeeklyTitle;

  /// No description provided for @taskSheetApplyWeeklyOn.
  ///
  /// In ar, this message translates to:
  /// **'سيتم تطبيق التعديل على هذا اليوم وكافة الأسابيع القادمة في الروتين الأسبوعي 🔄'**
  String get taskSheetApplyWeeklyOn;

  /// No description provided for @taskSheetApplyWeeklyOff.
  ///
  /// In ar, this message translates to:
  /// **'سيتم تطبيق التعديل على جدول هذا اليوم فقط دون التأثير على باقي الأسابيع 📅'**
  String get taskSheetApplyWeeklyOff;

  /// No description provided for @taskSheetSaveEdits.
  ///
  /// In ar, this message translates to:
  /// **'حفظ التعديلات'**
  String get taskSheetSaveEdits;

  /// No description provided for @taskSheetSaveNew.
  ///
  /// In ar, this message translates to:
  /// **'حفظ المهمة في ميقاف'**
  String get taskSheetSaveNew;

  /// No description provided for @taskTitleRequiredToast.
  ///
  /// In ar, this message translates to:
  /// **'الرجاء إدخال عنوان المهمة'**
  String get taskTitleRequiredToast;

  /// No description provided for @taskZeroDurationToast.
  ///
  /// In ar, this message translates to:
  /// **'وقت البدء والانتهاء متطابقان (المدة 0 دقيقة)، يرجى تحديد فترة زمنية للمهمة'**
  String get taskZeroDurationToast;

  /// No description provided for @taskUpdatedWeeklyToast.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ التعديل وتطبيقه على الروتين الأسبوعي بنجاح! 🔄'**
  String get taskUpdatedWeeklyToast;

  /// No description provided for @taskUpdatedSingleToast.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ التعديل لهذا اليوم المحدد فقط بنجاح! 📅'**
  String get taskUpdatedSingleToast;

  /// No description provided for @taskAddedToast.
  ///
  /// In ar, this message translates to:
  /// **'تمت إضافة المهمة بنجاح في ميقاف ✨'**
  String get taskAddedToast;

  /// No description provided for @taskConflictTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعارض في المواعيد!'**
  String get taskConflictTitle;

  /// No description provided for @taskConflictTrim.
  ///
  /// In ar, this message translates to:
  /// **'قص واقتطاع أوقات المهام المتعارضة'**
  String get taskConflictTrim;

  /// No description provided for @taskConflictDelete.
  ///
  /// In ar, this message translates to:
  /// **'حذف واستبدال المهام المتعارضة تماماً'**
  String get taskConflictDelete;

  /// No description provided for @taskConflictCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الإضافة'**
  String get taskConflictCancel;

  /// No description provided for @apiPrivacyBannerTitle.
  ///
  /// In ar, this message translates to:
  /// **'خصوصية مفاتيحك أولوية قصوى'**
  String get apiPrivacyBannerTitle;

  /// No description provided for @apiPrivacyBannerBody.
  ///
  /// In ar, this message translates to:
  /// **'تُحفظ جميع مفاتيح الذكاء الاصطناعي والروابط المخصصة محلياً على هذا الجهاز فقط، ولا تُرفع أو تُزامن مع السحابة إطلاقاً حتى عند تسجيل الدخول.'**
  String get apiPrivacyBannerBody;

  /// No description provided for @apiScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'مزودي الذكاء الاصطناعي و الـ API'**
  String get apiScreenTitle;

  /// No description provided for @apiActiveProviderBadge.
  ///
  /// In ar, this message translates to:
  /// **'المزود النشط حالياً'**
  String get apiActiveProviderBadge;

  /// No description provided for @apiEndpointLabel.
  ///
  /// In ar, this message translates to:
  /// **'رابط السيرفر المخصص (Endpoint URL):'**
  String get apiEndpointLabel;

  /// No description provided for @apiKeyLabel.
  ///
  /// In ar, this message translates to:
  /// **'مفتاح الـ API Key:'**
  String get apiKeyLabel;

  /// No description provided for @apiModelLabel.
  ///
  /// In ar, this message translates to:
  /// **'النموذج:'**
  String get apiModelLabel;

  /// No description provided for @apiCustomModelTooltip.
  ///
  /// In ar, this message translates to:
  /// **'كتابة اسم نموذج مخصص يدوياً'**
  String get apiCustomModelTooltip;

  /// No description provided for @apiSaveBtn.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get apiSaveBtn;

  /// No description provided for @apiWebsiteLabel.
  ///
  /// In ar, this message translates to:
  /// **'الموقع: {url}'**
  String apiWebsiteLabel(String url);

  /// No description provided for @prayerSettingsTitle.
  ///
  /// In ar, this message translates to:
  /// **'إعدادات أوقات الصلاة'**
  String get prayerSettingsTitle;

  /// No description provided for @prayerCalcMethodTitle.
  ///
  /// In ar, this message translates to:
  /// **'طريقة حساب أوقات الصلاة'**
  String get prayerCalcMethodTitle;

  /// No description provided for @prayerCalcMethodSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'الجهة المعتمدة لحساب درجات الشفق وزوايا الصلاة في منطقتك'**
  String get prayerCalcMethodSubtitle;

  /// No description provided for @prayerCalcUpdatedToast.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث طريقة حساب أوقات الصلاة! 🕌'**
  String get prayerCalcUpdatedToast;

  /// No description provided for @prayerCustomizePeriodsTitle.
  ///
  /// In ar, this message translates to:
  /// **'تخصيص فترات وبداية/نهاية كل صلاة:'**
  String get prayerCustomizePeriodsTitle;

  /// No description provided for @weeklyTitle.
  ///
  /// In ar, this message translates to:
  /// **'الجدول الأسبوعي الثابت'**
  String get weeklyTitle;

  /// No description provided for @weeklyImportBtn.
  ///
  /// In ar, this message translates to:
  /// **'استيراد يوم آخر'**
  String get weeklyImportBtn;

  /// No description provided for @weeklyCopyDialogTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخ جدول من يوم آخر'**
  String get weeklyCopyDialogTitle;

  /// No description provided for @weeklyCopyDialogDesc.
  ///
  /// In ar, this message translates to:
  /// **'اختر اليوم الذي تريد استيراد ونسخ مهامه إلى هذا اليوم:'**
  String get weeklyCopyDialogDesc;

  /// No description provided for @weeklyImportConfirm.
  ///
  /// In ar, this message translates to:
  /// **'استيراد ونسخ'**
  String get weeklyImportConfirm;

  /// No description provided for @weeklyEmptyMsg.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مهام روتينية مضافة لهذا اليوم.\nالأوقات غير المحددة تعتبر تلقائياً \"وقت فراغ\".'**
  String get weeklyEmptyMsg;

  /// No description provided for @weeklyAddRoutineBtn.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مهمة روتينية'**
  String get weeklyAddRoutineBtn;

  /// No description provided for @ramadanTitle.
  ///
  /// In ar, this message translates to:
  /// **'جدول شهر رمضان المبارك'**
  String get ramadanTitle;

  /// No description provided for @ramadanAutoTitle.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل وضع جدول رمضان تلقائياً'**
  String get ramadanAutoTitle;

  /// No description provided for @ramadanAutoSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'استبدال الروتين العادي بجدول رمضان وإرسال تنبيهات العبادة'**
  String get ramadanAutoSubtitle;

  /// No description provided for @ramadanCopyTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخ جدول يوم رمضاني'**
  String get ramadanCopyTitle;

  /// No description provided for @ramadanCopyDesc.
  ///
  /// In ar, this message translates to:
  /// **'اختر اليوم الرمضاني المصدر لنسخ مهامه إلى هذا اليوم:'**
  String get ramadanCopyDesc;

  /// No description provided for @templatesTitle.
  ///
  /// In ar, this message translates to:
  /// **'قوالب الأيام المميزة'**
  String get templatesTitle;

  /// No description provided for @templatesApplyCardTitle.
  ///
  /// In ar, this message translates to:
  /// **'تطبيق قالب روتين على يوم مميز'**
  String get templatesApplyCardTitle;

  /// No description provided for @templatesApplyCardDesc.
  ///
  /// In ar, this message translates to:
  /// **'يمكنك اختيار تاريخ يوم مميز مستقبلي (مثل يوم إجازة، سفر، أو مناسبة) ونسخ روتين أحد أيام الأسبوع إليه للتعديل عليه مباشرة دون الحاجة للبدء من الصفر.'**
  String get templatesApplyCardDesc;

  /// No description provided for @templatesSelectSourceDay.
  ///
  /// In ar, this message translates to:
  /// **'اختر يوم الأسبوع (المصدر/القالب):'**
  String get templatesSelectSourceDay;

  /// No description provided for @templatesSelectTargetDate.
  ///
  /// In ar, this message translates to:
  /// **'اختر التاريخ المستهدف (اليوم المميز):'**
  String get templatesSelectTargetDate;

  /// No description provided for @templatesSelectedDate.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ المختار: {date}'**
  String templatesSelectedDate(String date);

  /// No description provided for @templatesApplyBtn.
  ///
  /// In ar, this message translates to:
  /// **'تطبيق كقالب لليوم المميز'**
  String get templatesApplyBtn;

  /// No description provided for @profileTitle.
  ///
  /// In ar, this message translates to:
  /// **'الملف الشخصي والحساب'**
  String get profileTitle;

  /// No description provided for @profileDisplayNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم المعروض'**
  String get profileDisplayNameLabel;

  /// No description provided for @profileSaveNameBtn.
  ///
  /// In ar, this message translates to:
  /// **'حفظ الاسم'**
  String get profileSaveNameBtn;

  /// No description provided for @profileNameSavedToast.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث اسمك بنجاح ✨'**
  String get profileNameSavedToast;

  /// No description provided for @profileGuestMode.
  ///
  /// In ar, this message translates to:
  /// **'وضع الضيف (محلي)'**
  String get profileGuestMode;

  /// No description provided for @profileSyncConnected.
  ///
  /// In ar, this message translates to:
  /// **'متصل بالمزامنة السحابية'**
  String get profileSyncConnected;

  /// No description provided for @profileSyncSyncing.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ المزامنة...'**
  String get profileSyncSyncing;

  /// No description provided for @profileSyncOffline.
  ///
  /// In ar, this message translates to:
  /// **'غير متصل — التغييرات محفوظة محلياً'**
  String get profileSyncOffline;

  /// No description provided for @profileSyncNowBtn.
  ///
  /// In ar, this message translates to:
  /// **'مزامنة الآن'**
  String get profileSyncNowBtn;

  /// No description provided for @profileStatsTitle.
  ///
  /// In ar, this message translates to:
  /// **'إحصائياتك السريعة'**
  String get profileStatsTitle;

  /// No description provided for @profileStatTodayTasks.
  ///
  /// In ar, this message translates to:
  /// **'مهام اليوم'**
  String get profileStatTodayTasks;

  /// No description provided for @profileStatRoutines.
  ///
  /// In ar, this message translates to:
  /// **'مهام روتينية'**
  String get profileStatRoutines;

  /// No description provided for @profileStatTemplates.
  ///
  /// In ar, this message translates to:
  /// **'أيام مخصصة'**
  String get profileStatTemplates;

  /// No description provided for @profileCommitmentTitle.
  ///
  /// In ar, this message translates to:
  /// **'نقاط الالتزام والإنجاز'**
  String get profileCommitmentTitle;

  /// No description provided for @profileCommitmentSoon.
  ///
  /// In ar, this message translates to:
  /// **'قريباً في تحديث قادم'**
  String get profileCommitmentSoon;

  /// No description provided for @profileCommitmentDesc.
  ///
  /// In ar, this message translates to:
  /// **'تتبّع سلسلة التزامك بالصلوات وإنجاز مهامك اليومية بنقاط ومكافآت تحفيزية.'**
  String get profileCommitmentDesc;

  /// No description provided for @profileAvatarSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'استوديو الأفاتارات (50 تصميماً فنياً)'**
  String get profileAvatarSectionTitle;

  /// No description provided for @profileUploadPhotoBtn.
  ///
  /// In ar, this message translates to:
  /// **'رفع صورة من الجهاز'**
  String get profileUploadPhotoBtn;

  /// No description provided for @profileRemovePhotoBtn.
  ///
  /// In ar, this message translates to:
  /// **'استخدام أفاتار فني'**
  String get profileRemovePhotoBtn;

  /// No description provided for @profilePhotoUpdatedToast.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث صورتك الشخصية بنجاح ✨'**
  String get profilePhotoUpdatedToast;

  /// No description provided for @profileEditTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الاسم والنبذة'**
  String get profileEditTitle;

  /// No description provided for @profileBioLabel.
  ///
  /// In ar, this message translates to:
  /// **'نبذة أو هدفك اليومي (اختياري)'**
  String get profileBioLabel;

  /// No description provided for @profileBioHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: طالب هندسة • أسعى لترتيب مهامي حول الصلوات'**
  String get profileBioHint;

  /// No description provided for @profileSavedToast.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ بيانات ملفك الشخصي'**
  String get profileSavedToast;

  /// No description provided for @profileSignInHeroBtn.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول والمزامنة'**
  String get profileSignInHeroBtn;

  /// No description provided for @profileMoreMenuTooltip.
  ///
  /// In ar, this message translates to:
  /// **'خيارات الحساب'**
  String get profileMoreMenuTooltip;

  /// No description provided for @avatarCatCelestial.
  ///
  /// In ar, this message translates to:
  /// **'سماوي'**
  String get avatarCatCelestial;

  /// No description provided for @avatarCatGeometry.
  ///
  /// In ar, this message translates to:
  /// **'زخارف'**
  String get avatarCatGeometry;

  /// No description provided for @avatarCatNature.
  ///
  /// In ar, this message translates to:
  /// **'طبيعة'**
  String get avatarCatNature;

  /// No description provided for @avatarCatNeon.
  ///
  /// In ar, this message translates to:
  /// **'نيون'**
  String get avatarCatNeon;

  /// No description provided for @avatarCatEmblems.
  ///
  /// In ar, this message translates to:
  /// **'رموز'**
  String get avatarCatEmblems;

  /// No description provided for @authScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get authScreenTitle;

  /// No description provided for @authWelcomeHeadline.
  ///
  /// In ar, this message translates to:
  /// **'أهلاً بك في حساب ميقاف'**
  String get authWelcomeHeadline;

  /// No description provided for @authCardSignInTitle.
  ///
  /// In ar, this message translates to:
  /// **'سجّل دخولك للمزامنة السحابية الفورية'**
  String get authCardSignInTitle;

  /// No description provided for @authCardSignInSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'احفظ جداولك وروتينك وإعداداتك بأمان لتعمل معك على جميع أجهزتك تلقائياً.'**
  String get authCardSignInSubtitle;

  /// No description provided for @authContinueGoogle.
  ///
  /// In ar, this message translates to:
  /// **'المتابعة بحساب Google'**
  String get authContinueGoogle;

  /// No description provided for @authSignInWithEmailOption.
  ///
  /// In ar, this message translates to:
  /// **'الدخول بالبريد الإلكتروني'**
  String get authSignInWithEmailOption;

  /// No description provided for @authOrDivider.
  ///
  /// In ar, this message translates to:
  /// **'أو'**
  String get authOrDivider;

  /// No description provided for @authCreateAccountTitle.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل حساب جديد'**
  String get authCreateAccountTitle;

  /// No description provided for @authCreateAccountSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'أنشئ حسابك السحابي لحفظ جداولك ومزامنتها فوراً.'**
  String get authCreateAccountSubtitle;

  /// No description provided for @authQuickGoogleSignUp.
  ///
  /// In ar, this message translates to:
  /// **'التسجيل السريع عبر Google'**
  String get authQuickGoogleSignUp;

  /// No description provided for @authOrEmailSignUp.
  ///
  /// In ar, this message translates to:
  /// **'أو أنشئ حساباً بالبريد الإلكتروني'**
  String get authOrEmailSignUp;

  /// No description provided for @authEmailLabel.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get authEmailLabel;

  /// No description provided for @authPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get authPasswordLabel;

  /// No description provided for @authConfirmPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد كلمة المرور'**
  String get authConfirmPasswordLabel;

  /// No description provided for @authPasswordMismatchToast.
  ///
  /// In ar, this message translates to:
  /// **'كلمتا المرور غير متطابقتين'**
  String get authPasswordMismatchToast;

  /// No description provided for @authPasswordTooShortToast.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور يجب أن لا تقل عن 6 أحرف'**
  String get authPasswordTooShortToast;

  /// No description provided for @authNameRequiredToast.
  ///
  /// In ar, this message translates to:
  /// **'يرجى كتابة الاسم المعروض'**
  String get authNameRequiredToast;

  /// No description provided for @authOptionalSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'بيانات إضافية (اختيارية)'**
  String get authOptionalSectionTitle;

  /// No description provided for @authChooseAvatarLabel.
  ///
  /// In ar, this message translates to:
  /// **'اختر أفاتاراً سريعاً أو ارفع صورتك'**
  String get authChooseAvatarLabel;

  /// No description provided for @authBrowseAllAvatarsBtn.
  ///
  /// In ar, this message translates to:
  /// **'عرض الـ 50 أفاتاراً'**
  String get authBrowseAllAvatarsBtn;

  /// No description provided for @authCreateAndStartBtn.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء الحساب والانطلاق'**
  String get authCreateAndStartBtn;

  /// No description provided for @authSignInBtn.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get authSignInBtn;

  /// No description provided for @authSignUpBtn.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء حساب جديد'**
  String get authSignUpBtn;

  /// No description provided for @authToggleToSignUp.
  ///
  /// In ar, this message translates to:
  /// **'ليس لديك حساب؟ أنشئ حساباً جديداً'**
  String get authToggleToSignUp;

  /// No description provided for @authToggleToSignIn.
  ///
  /// In ar, this message translates to:
  /// **'لديك حساب بالفعل؟ سجّل الدخول'**
  String get authToggleToSignIn;

  /// No description provided for @authForgotPassword.
  ///
  /// In ar, this message translates to:
  /// **'نسيت كلمة المرور؟'**
  String get authForgotPassword;

  /// No description provided for @authResetSentToast.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال رابط استعادة كلمة المرور إلى بريدك الإلكتروني ✉️'**
  String get authResetSentToast;

  /// No description provided for @authSignOutBtn.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get authSignOutBtn;

  /// No description provided for @authDeleteAccountBtn.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب نهائياً'**
  String get authDeleteAccountBtn;

  /// No description provided for @authDeleteConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب نهائياً'**
  String get authDeleteConfirmTitle;

  /// No description provided for @authDeleteConfirmDesc.
  ///
  /// In ar, this message translates to:
  /// **'سيتم حذف حسابك وجميع بياناتك السحابية نهائياً ولا يمكن التراجع عن هذا الإجراء. هل أنت متأكد؟'**
  String get authDeleteConfirmDesc;

  /// No description provided for @authSignedOutToast.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل الخروج بنجاح'**
  String get authSignedOutToast;

  /// No description provided for @syncConflictTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعارض بين بيانات الجهاز والحساب'**
  String get syncConflictTitle;

  /// No description provided for @syncConflictDesc.
  ///
  /// In ar, this message translates to:
  /// **'وجدنا جداول ومهام محفوظة على هذا الجهاز وأيضاً في حسابك السحابي. كيف تفضّل المتابعة؟'**
  String get syncConflictDesc;

  /// No description provided for @syncConflictMergeTitle.
  ///
  /// In ar, this message translates to:
  /// **'دمج البيانات معاً (موصى به)'**
  String get syncConflictMergeTitle;

  /// No description provided for @syncConflictMergeDesc.
  ///
  /// In ar, this message translates to:
  /// **'الاحتفاظ بجميع مهامك المحلية وإضافتها إلى مهام الحساب بدون فقدان أي شيء.'**
  String get syncConflictMergeDesc;

  /// No description provided for @syncConflictCloudTitle.
  ///
  /// In ar, this message translates to:
  /// **'اعتماد بيانات الحساب السحابي'**
  String get syncConflictCloudTitle;

  /// No description provided for @syncConflictCloudDesc.
  ///
  /// In ar, this message translates to:
  /// **'استبدال البيانات المحلية الموجودة على هذا الجهاز بنسخة حسابك السحابية.'**
  String get syncConflictCloudDesc;

  /// No description provided for @syncConflictLocalTitle.
  ///
  /// In ar, this message translates to:
  /// **'اعتماد بيانات هذا الجهاز'**
  String get syncConflictLocalTitle;

  /// No description provided for @syncConflictLocalDesc.
  ///
  /// In ar, this message translates to:
  /// **'رفع بيانات هذا الجهاز لتصبح النسخة الأساسية في حسابك السحابي.'**
  String get syncConflictLocalDesc;

  /// No description provided for @welcomeModalTitle.
  ///
  /// In ar, this message translates to:
  /// **'مرحباً بك في ميقاف 🌙'**
  String get welcomeModalTitle;

  /// No description provided for @welcomeModalBody.
  ///
  /// In ar, this message translates to:
  /// **'تطبيقك الذكي لترتيب يومك حول مواقيت الصلاة بمرونة وأناقة.\nهل ترغب في جولة سريعة وممتعة على أهم المزايا؟'**
  String get welcomeModalBody;

  /// No description provided for @welcomeStartTourBtn.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ الجولة السريعة ✨'**
  String get welcomeStartTourBtn;

  /// No description provided for @welcomeSkipBtn.
  ///
  /// In ar, this message translates to:
  /// **'تخطي الآن'**
  String get welcomeSkipBtn;

  /// No description provided for @whatsNewTitle.
  ///
  /// In ar, this message translates to:
  /// **'ما الجديد في ميقاف ✨'**
  String get whatsNewTitle;

  /// No description provided for @whatsNewVersionRange.
  ///
  /// In ar, this message translates to:
  /// **'ملخص المزايا الجديدة حتى الإصدار {version}'**
  String whatsNewVersionRange(String version);

  /// No description provided for @whatsNewTakeTourBtn.
  ///
  /// In ar, this message translates to:
  /// **'أرني في جولة'**
  String get whatsNewTakeTourBtn;

  /// No description provided for @whatsNewGotItBtn.
  ///
  /// In ar, this message translates to:
  /// **'رائع، حسناً!'**
  String get whatsNewGotItBtn;

  /// No description provided for @tourStepBadge.
  ///
  /// In ar, this message translates to:
  /// **'{label} • {current}/{total}'**
  String tourStepBadge(String label, int current, int total);

  /// No description provided for @tourOnboardingLabel.
  ///
  /// In ar, this message translates to:
  /// **'الجولة الأساسية'**
  String get tourOnboardingLabel;

  /// No description provided for @tourPrevBtn.
  ///
  /// In ar, this message translates to:
  /// **'السابق'**
  String get tourPrevBtn;

  /// No description provided for @tourNextBtn.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get tourNextBtn;

  /// No description provided for @tourFinishBtn.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء الجولة'**
  String get tourFinishBtn;

  /// No description provided for @tourSkipBtn.
  ///
  /// In ar, this message translates to:
  /// **'تخطي'**
  String get tourSkipBtn;

  /// No description provided for @updateHistoryTitle.
  ///
  /// In ar, this message translates to:
  /// **'سجل التحديثات'**
  String get updateHistoryTitle;

  /// No description provided for @updateHistorySubtitle.
  ///
  /// In ar, this message translates to:
  /// **'كل ما أُضيف وحُسّن في مسيرة ميقاف'**
  String get updateHistorySubtitle;

  /// No description provided for @updateHistoryCurrentBadge.
  ///
  /// In ar, this message translates to:
  /// **'الإصدار الحالي'**
  String get updateHistoryCurrentBadge;

  /// No description provided for @updateHistoryShowTourBtn.
  ///
  /// In ar, this message translates to:
  /// **'عرض جولة لهذا التحديث'**
  String get updateHistoryShowTourBtn;

  /// No description provided for @updateHistoryTextOnlyNote.
  ///
  /// In ar, this message translates to:
  /// **'تحسينات داخلية وسرعة استجابة (لا تتطلب جولة مرئية)'**
  String get updateHistoryTextOnlyNote;

  /// No description provided for @updateDialogTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحديث جديد متوفر لميقاف ✨'**
  String get updateDialogTitle;

  /// No description provided for @updateDialogMissedMulti.
  ///
  /// In ar, this message translates to:
  /// **'ما الجديد عبر {count} تحديثات فائتة:'**
  String updateDialogMissedMulti(int count);

  /// No description provided for @updateDialogMissedSingle.
  ///
  /// In ar, this message translates to:
  /// **'ما الجديد في هذا الإصدار:'**
  String get updateDialogMissedSingle;

  /// No description provided for @updateDialogLaterBtn.
  ///
  /// In ar, this message translates to:
  /// **'لاحقاً'**
  String get updateDialogLaterBtn;

  /// No description provided for @updateDialogInstallBtn.
  ///
  /// In ar, this message translates to:
  /// **'تحديث وتثبيت الآن 🚀'**
  String get updateDialogInstallBtn;

  /// No description provided for @updateDialogDownloadingBtn.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحميل...'**
  String get updateDialogDownloadingBtn;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
