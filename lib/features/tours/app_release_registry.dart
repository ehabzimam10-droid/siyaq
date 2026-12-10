import 'tour_models.dart';

/// Single source of truth for user-facing release notes, update history,
/// and interactive feature tours. Strictly plain end-user language only.
class AppReleaseRegistry {
  static const String currentVersion = '2.4.0';

  /// Stored oldest -> newest internally for chronological stitching.
  static const List<AppReleaseEntry> releasesChronological = [
    AppReleaseEntry(
      version: '1.0.0',
      buildNumber: 1,
      titleAr: 'الانطلاقة الأولى لتطبيق ميقاف',
      titleEn: 'Meeqaf Initial Launch',
      bulletsAr: [
        'تنظيم مهامك اليومية وروتينك الأسبوعي وتكييفها تلقائياً حول مواقيت الصلاة.',
        'مساعد ذكي متكامل لبناء جدولك اليومي بمرونة مع أوقات الصلاة والنوم.',
        'جدول خاص لشهر رمضان وقوالب للأيام المميزة والوضعين الليلي والنهاري.',
      ],
      bulletsEn: [
        'Organize daily tasks and weekly routines automatically around prayer times.',
        'Smart AI planner assistant to build flexible schedules around prayer and sleep.',
        'Dedicated Ramadan schedule mode, special-day templates, and Dark/Light themes.',
      ],
    ),
    AppReleaseEntry(
      version: '1.0.1',
      buildNumber: 2,
      titleAr: 'سلاسة تحريك زر الإضافة على الجوال',
      titleEn: 'Fluid Floating Add Button Motion',
      bulletsAr: [
        'إصلاح بطء سحب وتحريك الزر العائم (+) على الجوال ليصبح سريعاً وفورياً.',
        'تحسين تجربة الضغط أو السحب بسلاسة عالية دون تعليق.',
      ],
      bulletsEn: [
        'Fixed sluggish dragging on the floating (+) button so mobile positioning feels instant.',
        'Smoother separation between tapping to add and dragging to reposition.',
      ],
      tourSteps: [
        TourStep(
          id: 'v1_0_1_fab',
          targetId: TourTargetId.calendarFab,
          tabIndex: 1,
          versionLabel: 'v1.0.1',
          borderRadius: 33,
          titleAr: 'تحريك الزر العائم بمرونة تامة',
          titleEn: 'Ultra-Smooth Floating Button',
          descAr:
              'أصبح بإمكانك سحب زر الإضافة (+) ووضعه في أي مكان يناسبك داخل التقويم بسلاسة فائقة.',
          descEn:
              'You can now drag and reposition the floating (+) button anywhere inside the Calendar with zero lag.',
        ),
      ],
    ),
    AppReleaseEntry(
      version: '1.0.2',
      buildNumber: 3,
      titleAr: 'ترتيب واجهة اليوم وسجل التحديثات المتراكم',
      titleEn: 'Cleaner Home & Cumulative Update Notes',
      bulletsAr: [
        'تخصيص ظهور زر الإضافة (+) داخل صفحة التقويم فقط لإبقاء الواجهة الرئيسية مرتبة.',
        'عرض مزايا جميع التحديثات الفائتة بالترتيب وتنظيف ملفات التحديث السابقة تلقائياً.',
      ],
      bulletsEn: [
        'Kept the floating (+) button focused inside the Calendar tab so Home stays clutter-free.',
        'Added stacked What’s New notes for missed releases plus automatic old-installer cleanup.',
      ],
      tourSteps: [
        TourStep(
          id: 'v1_0_2_cal_fab',
          targetId: TourTargetId.calendarFab,
          tabIndex: 1,
          versionLabel: 'v1.0.2',
          borderRadius: 33,
          titleAr: 'زر الإضافة في مكانه المناسب',
          titleEn: 'Focused (+) Add Button',
          descAr:
              'يظهر زر الإضافة (+) الآن هنا في صفحة التقويم فقط لتتمكن من التركيز على يومك في الرئيسية.',
          descEn:
              'The (+) button now appears exclusively in the Calendar tab so your Home screen stays clean.',
        ),
      ],
    ),
    AppReleaseEntry(
      version: '2.0.0',
      buildNumber: 4,
      titleAr: 'الحسابات والمزامنة، الإنجليزية، الجولات، والأفاتارات',
      titleEn: 'Cloud Accounts, English UI, Tours & 50 Avatars',
      bulletsAr: [
        'نظام حسابات مجاني ومزامنة سحابية تلقائية بين أجهزتك مع حفظ مفاتيح الذكاء محلياً لخصوصيتك.',
        'صفحة ملف شخصي متكاملة مع 50 أفاتار فني مرسوم وإمكانية رفع صورتك الخاصة، وبطاقة نقاط الالتزام قريباً.',
        'دعم كامل للغتين العربية والإنجليزية في كافة شاشات التطبيق.',
        'قوائم منسدلة زجاجية فخمة متجاوبة على شاشات الجوال دون خروج النص.',
        'جولات تفاعلية ذكية للمزايا الجديدة وللمستخدمين الجدد مع سجل كامل للتحديثات.',
      ],
      bulletsEn: [
        'Free cloud accounts with automatic multi-device sync while keeping AI API keys strictly on-device.',
        'Full Profile page with 50 artistic vector avatars, custom photo upload, and Commitment Points preview.',
        'Full bilingual support in Arabic (RTL) and English (LTR) across the entire app.',
        'Upgraded frosted-glass dropdown menus that stay cleanly within mobile screens.',
        'Interactive spotlight tours for new users and feature updates plus a full Update History.',
      ],
      tourSteps: [
        TourStep(
          id: 'v2_0_0_avatar',
          targetId: TourTargetId.topAvatar,
          tabIndex: 0,
          versionLabel: 'v2.0.0',
          borderRadius: 24,
          titleAr: 'ملفك الشخصي والأفاتارات والمزامنة',
          titleEn: 'Your Profile, Avatars & Sync',
          descAr:
              'اضغط على صورتك هنا لفتح الملف الشخصي، اختيار من بين 50 أفاتار فني أو رفع صورتك، وتسجيل الدخول للمزامنة بين أجهزتك.',
          descEn:
              'Tap your avatar anytime to open your Profile, pick from 50 vector avatars or upload a photo, and sign in for cloud sync.',
        ),
        TourStep(
          id: 'v2_0_0_profile_card',
          targetId: TourTargetId.settingsProfileCard,
          tabIndex: 3,
          versionLabel: 'v2.0.0',
          borderRadius: 24,
          titleAr: 'وصول سريع للحساب ونقاط الالتزام',
          titleEn: 'Quick Account & Sync Access',
          descAr:
              'من هنا أيضاً تتابع حالة المزامنة، إحصائيات جدولك، وبطاقة نقاط الالتزام القادمة قريباً.',
          descEn:
              'Here you can also jump straight to sync status, quick schedule stats, and upcoming Commitment Points.',
        ),
        TourStep(
          id: 'v2_0_0_language',
          targetId: TourTargetId.settingsLanguageTile,
          tabIndex: 3,
          versionLabel: 'v2.0.0',
          borderRadius: 18,
          titleAr: 'دعم العربية والإنجليزية بالكامل',
          titleEn: 'Full Arabic & English Switching',
          descAr:
              'بدّل لغة ميقاف بين العربية والإنجليزية فوراً من هذا الخيار مع تزامن اختيارك مع حسابك.',
          descEn:
              'Switch Meeqaf seamlessly between Arabic and English here—and keep your preference synced.',
        ),
        TourStep(
          id: 'v2_0_0_tours_updates',
          targetId: TourTargetId.settingsToursUpdatesSection,
          tabIndex: 3,
          versionLabel: 'v2.0.0',
          borderRadius: 24,
          titleAr: 'سجل التحديثات وإعادة الجولات',
          titleEn: 'Update History & Feature Tours',
          descAr:
              'استعرض سجل جميع الإصدارات، أعد مشاهدة أي جولة لأي تحديث سابق، أو أعد الجولة التعريفية الأساسية متى شئت.',
          descEn:
              'Browse every past release, replay feature tours for specific updates, or restart the welcome walkthrough anytime.',
        ),
      ],
    ),
    AppReleaseEntry(
      version: '2.0.1',
      buildNumber: 5,
      titleAr: 'حفظ إعداداتك في حسابك وتحسين جولة التحديث',
      titleEn: 'Settings Saved to Your Account & Better Update Tour',
      bulletsAr: [
        'حفظ جميع إعداداتك في حسابك بما فيها مزود الذكاء الاصطناعي والنموذج المختار، لتجدها كما هي على أي جهاز تسجل منه.',
        'تبقى مفاتيح الذكاء الاصطناعي وروابط الخوادم الخاصة محفوظة على جهازك فقط لخصوصيتك.',
        'عند التحديث من إصدار قديم تظهر لك مزايا التحديث الجديد بدلاً من جولة البداية.',
      ],
      bulletsEn: [
        'All your settings, including your AI provider and chosen model, are now saved to your account on every device.',
        'AI keys and private server links still stay only on your device for privacy.',
        'Updating from an older version now shows what is new instead of the first-time welcome tour.',
      ],
    ),
    AppReleaseEntry(
      version: '2.0.2',
      buildNumber: 6,
      titleAr: 'تحسينات الجدول الأسبوعي، حفظ محادثة المساعد، ومظهر الملف الشخصي',
      titleEn: 'Weekly Schedule Shortcuts, Saved AI Chat & Cleaner Profile',
      bulletsAr: [
        'إضافة مهمة لأكثر من يوم دفعة واحدة ونسخ مهمة أو جدول يوم كامل لأيام تختارها مع عداد مهام كل يوم.',
        'حفظ محادثات المساعد الذكي على جهازك ومزامنتها تلقائياً مع حسابك عبر أجهزتك.',
        'إصلاح اختفاء مربع الكتابة خلف لوحة المفاتيح في شاشة المساعد الذكي.',
        'إخفاء معرض الأفاتارات في الملف الشخصي ليظهر فقط عند الضغط على صورتك أو أفاتارك.',
      ],
      bulletsEn: [
        'Add a weekly routine to multiple days at once, copy single tasks or full days to chosen days, and see per-day counts.',
        'AI Assistant conversations are now saved on-device and synced automatically with your account.',
        'Fixed the AI Assistant text box getting hidden behind the on-screen keyboard.',
        'Avatar Studio in Profile is now tucked away cleanly until you tap your avatar.',
      ],
    ),
    AppReleaseEntry(
      version: '2.0.3',
      buildNumber: 7,
      titleAr: 'جداول أسبوعية متعددة، عرض الصلوات في الروتين، وإعدادات أنظف',
      titleEn: 'Multiple Weekly Schedules, Inline Prayers & Cleaner Settings',
      bulletsAr: [
        'إنشاء عدة جداول أسبوعية وتحديد فترات تفعيل تلقائية بالتاريخ مع ترتيب الأولوية أو تفعيل أي جدول يدوياً.',
        'دمج جدول رمضان ضمن الجداول الأسبوعية المتعددة مع إبقاء الأيام المميزة لتعديل يوم محدد.',
        'عرض مواعيد الصلوات الخمس بشكل مصغر ومرتب وسط المهام داخل الجدول الأسبوعي لمعرفة شكل يومك.',
        'تنظيم الإعدادات في 4 أقسام واضحة وأنظف مع الإبقاء على بطاقة الحساب والمزامنة في الأعلى.',
      ],
      bulletsEn: [
        'Create multiple weekly schedules with optional auto-activating date ranges, priority ordering, or manual activation.',
        'Ramadan routines seamlessly live inside Weekly Schedules while Special Days remain for single-date overrides.',
        'Compact prayer time strips appear directly inside the weekly schedule timeline alongside adapted tasks.',
        'Reorganized Settings into 4 clean categories while keeping the Account & Sync card up front.',
      ],
    ),
    AppReleaseEntry(
      version: '2.0.4',
      buildNumber: 8,
      titleAr: 'الخط الزمني المتصل للأسبوع، تقويم الأسبوع، وصندوق الاقتراحات والدعم',
      titleEn: 'Continuous Weekly Timeline, Week Calendar & Feedback Box',
      bulletsAr: [
        'إصلاح المزامنة السحابية على الموقع والجوال وإيقاف تكرار نافذة مزايا آخر تحديث عند كل دخول.',
        'تصميم جديد كلياً للجدول الأسبوعي بخط زمني متصل لـ 7 أيام بفواصل كل نصف ساعة وانتقال سلس للمهام الليلية عبر الأيام.',
        'عرض مواقيت الصلوات بلون مميز وهادئ على الخط الزمني مع تمثيل بصري واضح لتوقف المهمة أو تأجيلها عند الصلاة دون إضافة مهام وهمية.',
        'إضافة عرض تقويم الأسبوع الشامل لاستعراض جميع أيامك ومهامك في شبكة واحدة بوضوح وسرعة.',
        'إضافة صندوق الاقتراحات والإبلاغ عن المشاكل للتواصل المباشر مع مطور التطبيق.',
      ],
      bulletsEn: [
        'Fixed cloud sync on both Web and Android and stopped the What’s New dialog from repeating on launch.',
        'Redesigned Weekly Schedule into a continuous 7-day timeline with 30-minute ticks and seamless overnight tasks.',
        'Subtle color-coded prayer windows on the timeline with clear visual pause/shift/cancel indicators on overlapping tasks and zero fake entries.',
        'Added a 7-day Week Calendar Grid view to scan your entire week at a glance.',
        'Added a built-in Feedback & Bug Report box to reach the developer directly.',
      ],
    ),
    AppReleaseEntry(
      version: '2.1.0',
      buildNumber: 9,
      titleAr: 'الأيام المميزة المتقدمة، التقويم الهجري والميلادي، ومنطق إنجاز أدق',
      titleEn: 'Advanced Special Days, Hijri & Gregorian Calendar, Smarter Completion',
      bulletsAr: [
        'إعادة تصميم قسم الأيام المميزة لإنشاء عدة أيام بأسماء مخصصة وتطبيقها على تواريخ متفرقة أو تكرار شهري وسنوي (هجري وميلادي) مع محرر خط زمني وميزة استيراد المهام.',
        'دعم كامل للتاريخ الهجري والميلادي (أو الاثنين معاً) في أرجاء التطبيق مع ضبط تلقائي لأشهر أم القرى القمرية وإمكانية التعديل اليدوي.',
        'تطوير منطق إنجاز المهام في الصفحة الرئيسية والتقويم: لا تُحتسب أي مهمة منجزة تلقائياً عند انتهاء وقتها، بل تظهر بحالة «فات وقتها» مع أزرار سريعة لتأكيد إنجازها أو تخطيها لكل يوم على حدة.',
      ],
      bulletsEn: [
        'Redesigned Special Days to support multiple named schedules, scattered dates, monthly/yearly Hijri or Gregorian recurrences, timeline editing, and weekday import.',
        'Full Hijri, Gregorian, or dual calendar display across the app with automatic Umm al-Qura lunar calibration and optional manual offset.',
        'Smarter per-date task completion in Home & Calendar: overdue tasks never auto-complete and now offer quick Done or Skip actions without altering your weekly routine.',
      ],
    ),
    AppReleaseEntry(
      version: '2.1.1',
      buildNumber: 10,
      titleAr: 'تحسين وصول البلاغات والاقتراحات',
      titleEn: 'Faster & More Reliable Feedback Delivery',
      bulletsAr: [
        'تحسين سرعة وموثوقية وصول البلاغات والاقتراحات لضمان متابعتها والرد عليها بشكل أسرع.',
      ],
      bulletsEn: [
        'Improved reliability and delivery speed for user feedback and suggestions.',
      ],
    ),
    AppReleaseEntry(
      version: '2.2.0',
      buildNumber: 11,
      titleAr: 'نظام الإشعارات الذكية، الصوت المخصص، وودجت الشاشة الرئيسية التفاعلي',
      titleEn: 'Smart Interactive Notifications, Custom Sounds & Home Screen Widgets',
      bulletsAr: [
        'قسم جديد بالكامل في الإعدادات لإدارة الإشعارات والتنبيهات والودجت بمرونة تامة.',
        'تنبيهات ذكية لمواقيت الصلاة وبداية المهام مع خيار التذكير المسبق وكتم التنبيهات تلقائياً أثناء وقت النوم.',
        'إشعار تأكيد الإنجاز التفاعلي عند انتهاء المهمة بزرّي «تم الإنجاز ✓» و«لم تُنجز ✕» مباشرة من شريط الإشعارات دون فتح التطبيق.',
        'إمكانية اختيار صوت التنبيه المخصص من ملفات جهازك أو نغمات النظام مع زر استماع فوري وتجربة التنبيه.',
        'إضافة ودجت تفاعلي للشاشة الرئيسية (مقاس مهام اليوم والصلاة 4×2 والمقاس المصغّر 2×2) لمتابعة صلاتك وإنجاز مهامك بضغطة واحدة من خارج التطبيق.',
      ],
      bulletsEn: [
        'New dedicated Notifications & Home Widgets settings section.',
        'Smart alerts for prayer times and task starts with configurable pre-reminders and automatic sleep quiet hours.',
        'Interactive end-of-task confirmation alerts with Done ✓ and Not done ✕ buttons directly from the notification shade.',
        'Pick any custom notification tone from your device audio files or system sounds with instant preview & test notification.',
        'Interactive Android Home Screen Widgets (Today Tasks 4x2 & Compact 2x2) to view next prayer and check off tasks in 1 tap.',
      ],
    ),
    AppReleaseEntry(
      version: '2.3.0',
      buildNumber: 12,
      titleAr: 'ودجتات زجاجية نهارية وليلية، 3 أشكال جديدة، تنبيهات مسبقة متعددة، وتسريع الأداء',
      titleEn: 'Glassy Day/Night Widgets, 3 New Styles, Multi Pre-Reminders & Performance Boost',
      bulletsAr: [
        'تطوير تصميم ودجت الشاشة الرئيسية بطابع زجاجي أنيق يتكيف تلقائياً مع الوضع الفاتح والداكن لنظام هاتفك.',
        'إضافة 3 خيارات ودجت جديدة: ودجت مواقيت الصلاة الخمس فقط، ودجت إنجاز اليوم والإحصاءات، وودجت الأجندة اليومية الكاملة (ليصبح المجموع 5 ودجتات).',
        'إمكانية اختيار أكثر من موعد تنبيه مسبق قبل الصلاة أو المهمة في آنٍ واحد (مثل 5 دقائق و10 دقائق)، مع إضافة أي وقت مخصص تختاره (مثل 7 دقائق).',
        'تحسين كبير وسلاسة أعلى في سرعة التطبيق وتقليل استهلاك الذاكرة خصوصاً على الأجهزة المتوسطة والأجهزة اللوحية، مع إضافة «الوضع الخفيف» في الإعدادات العامة.',
      ],
      bulletsEn: [
        'Redesigned Android Home Screen Widgets with a frosted glass look that automatically adapts to your system Light & Dark Mode.',
        'Added 3 new Home Screen Widget styles: Prayer Times Only (all 5 prayers), Today Progress & Stats, and Full Daily Agenda (5 widgets total).',
        'Select multiple pre-reminder lead times simultaneously (e.g. 5 min and 10 min) plus add any custom duration (e.g. 7 min).',
        'Major performance & smoothness improvements for tablets and older devices, plus a new Light Performance Mode toggle in General Settings.',
      ],
    ),
    AppReleaseEntry(
      version: '2.4.0',
      buildNumber: 13,
      titleAr: 'الأهداف المرنة وسجل الإنجازات، أصوات الأذان وتنبيهات العبادات، وإرفاق الصور بالبلاغات',
      titleEn: 'Flexible Goals & Completed Log, Adhan Sounds & Worship Alerts, Feedback Attachments',
      bulletsAr: [
        'قسم جديد للأهداف والمهام المرنة (بمدد يومية أو أسبوعية أو شهرية أو سنوية أو مفتوحة بدون وقت) تبقى أمامك حتى تنجزها، مع «سجل الإنجازات» الشامل لكل ما أنجزته سابقاً ومزامنته مع حسابك.',
        'تطوير إعدادات تنبيهات الصلاة: إضافة أصوات أذان مدمجة مع معاينة فورية أو اختيار أذان خاص من جهازك، وتخييرك بين التنبيه عند وقت الأذان الفعلي أو الوقت الذي حدّدته يدوياً أو الاثنين معاً.',
        'إضافة تنبيهات للعبادات الإضافية (صلاة الوتر، قيام الليل، الضحى، أذكار الصباح والمساء) مع إمكانية إضافة أي عبادة مخصصة وتعديل وقتها.',
        'دعم إرفاق الصور (حتى 3 صور) ورابط فيديو توضيحي داخل نموذج البلاغات والاقتراحات.',
        'توحيد مظهر «الوضع العادي» و«الوضع الخفيف» بين تطبيق الأندرويد والمتصفح بالتطابق، مع تحسين سلاسة الشريط العلوي وتأثيرات الضغط على البطاقات.',
      ],
      bulletsEn: [
        'New Flexible Goals & Unscheduled Tasks hub (open-ended, daily, weekly, monthly, yearly, or custom target date) plus a unified Completed Achievements Log synced across devices.',
        'Upgraded Prayer Notifications: built-in Adhan sounds with instant preview or pick your own Adhan audio, plus choice of alerting at actual Adhan, your manual offset time, or both.',
        'Added customizable Extra Worship Reminders (Witr, Qiyam al-Layl, Duha, Morning/Evening Adhkar) plus ability to add any custom worship reminder.',
        'Support attaching screenshots (up to 3) and optional video links inside the Feedback & Bug Report form.',
        'Unified Normal Mode and Light Mode visuals identically across Android and Web, with smoother rounded touch ripples and floating header transitions.',
      ],
    ),
  ];

  static List<AppReleaseEntry> get releasesNewestFirst =>
      releasesChronological.reversed.toList();

  /// Comprehensive 8-stop onboarding walkthrough shown to first-time users
  /// and replayable from Settings.
  static const List<TourStep> onboardingSteps = [
    TourStep(
      id: 'onboard_prayer',
      targetId: TourTargetId.prayerBanner,
      tabIndex: 0,
      borderRadius: 24,
      titleAr: 'بوصلة صلاتك القادمة',
      titleEn: 'Your Next Prayer Compass',
      descAr:
          'يعرض لك الوقت المتبقي للصلاة القادمة ويزامن بقية مهام يومك تلقائياً مع الأذان.',
      descEn:
          'Shows the live countdown to the next prayer while your daily tasks align automatically around it.',
    ),
    TourStep(
      id: 'onboard_filters',
      targetId: TourTargetId.dashboardFilters,
      tabIndex: 0,
      borderRadius: 14,
      titleAr: 'فلاتر سريعة لجدول اليوم',
      titleEn: 'Quick Schedule Filters',
      descAr:
          'صفِّ جدول يومك بضغطة واحدة لعرض الكل أو المتبقية أو المكتملة أو الصلوات والنوم.',
      descEn:
          'Filter your daily timeline in one tap between All, Remaining, Completed, Prayers, and Sleep.',
    ),
    TourStep(
      id: 'onboard_calendar_tab',
      targetId: TourTargetId.bottomNavCalendar,
      tabIndex: 1,
      borderRadius: 20,
      titleAr: 'تقويم ميقاف المرن',
      titleEn: 'Flexible Meeqaf Calendar',
      descAr:
          'تصفّح أي يوم قادم أو سابق لمراجعة مواقيت صلاته وتعديل أو حذف مهامه بحرية.',
      descEn:
          'Browse any past or upcoming date to inspect its prayer windows and manage tasks freely.',
    ),
    TourStep(
      id: 'onboard_fab',
      targetId: TourTargetId.calendarFab,
      tabIndex: 1,
      borderRadius: 33,
      titleAr: 'إضافة المهام (واسحبني!)',
      titleEn: 'Quick Add Button',
      descAr:
          'اضغط لإضافة مهمة جديدة لليوم، أو اسحب الزر إلى أي مكان يناسبك في التقويم.',
      descEn:
          'Tap to add a new task for this date, or drag the orb wherever you prefer.',
    ),
    TourStep(
      id: 'onboard_task_sheet',
      targetId: TourTargetId.taskSheetPrayerReaction,
      tabIndex: 1,
      borderRadius: 18,
      previewKind: TourPreviewKind.taskAdditionSheet,
      titleAr: 'ذكاء التفاعل مع الصلاة',
      titleEn: 'Smart Prayer Adaptation',
      descAr:
          'من خيارات التفاعل مع الصلاة تحدد كيف تتصرف المهمة إذا تقاطعت مع الصلاة: إزاحة، تقسيم، أو ثبات.',
      descEn:
          'Inside Prayer Adaptation options you choose how tasks react to prayers: shift, split around prayer, or keep fixed.',
    ),
    TourStep(
      id: 'onboard_assistant',
      targetId: TourTargetId.assistantInput,
      tabIndex: 2,
      borderRadius: 24,
      titleAr: 'مساعد ميقاف الذكي',
      titleEn: 'Meeqaf AI Assistant',
      descAr:
          'تحدث مع المساعد واكتب أهداف يومك ليقوم بترتيب جدولك وإضافته فوراً حول صلواتك.',
      descEn:
          'Chat with the AI planner to organize your goals and automatically insert prayer-aware tasks.',
    ),
    TourStep(
      id: 'onboard_weekly',
      targetId: TourTargetId.settingsWeeklyTile,
      tabIndex: 3,
      borderRadius: 18,
      titleAr: 'روتينك الأسبوعي الثابت',
      titleEn: 'Recurring Weekly Routine',
      descAr:
          'ابنِ جدولك الأسبوعي أو جدول رمضان مرة واحدة وسينعكس تلقائياً على كل أسابيعك.',
      descEn:
          'Build your recurring weekday or Ramadan routine once and let every week follow it automatically.',
    ),
    TourStep(
      id: 'onboard_avatar',
      targetId: TourTargetId.topAvatar,
      tabIndex: 0,
      borderRadius: 24,
      titleAr: 'حسابك، أفاتارك، والمزامنة',
      titleEn: 'Profile, Avatars & Cloud Sync',
      descAr:
          'اضغط على صورتك أعلى الشاشة لتخصيص أفاتارك من 50 تصميماً أو تسجيل الدخول للمزامنة عبر أجهزتك.',
      descEn:
          'Tap your avatar anytime to customize your look across 50 vector icons or sign in to sync across devices.',
    ),
  ];

  static AppReleaseEntry? findByVersion(String version) {
    final clean = _normalizeVersion(version);
    for (final entry in releasesChronological) {
      if (_normalizeVersion(entry.version) == clean) {
        return entry;
      }
    }
    return null;
  }

  /// Returns all missed releases newer than [lastSeenVersion] ordered
  /// strictly from oldest missed -> newest release.
  static List<AppReleaseEntry> missedReleasesChronological(
    String? lastSeenVersion,
  ) {
    if (lastSeenVersion == null || lastSeenVersion.trim().isEmpty) {
      return const [];
    }
    final lastNorm = _normalizeVersion(lastSeenVersion);
    final idx = releasesChronological.indexWhere(
      (r) => _normalizeVersion(r.version) == lastNorm,
    );
    if (idx == -1) {
      // Unknown older version string -> show releases with major version comparison
      return releasesChronological
          .where((r) => _compareSemVer(r.version, lastNorm) > 0)
          .toList();
    }
    if (idx >= releasesChronological.length - 1) {
      return const [];
    }
    return releasesChronological.sublist(idx + 1);
  }

  /// Builds a chronological multi-version tour stitching every interactive
  /// highlight from oldest missed release -> newest release.
  static List<TourStep> buildStitchedTour({String? sinceVersion}) {
    final releases = sinceVersion == null
        ? releasesChronological
        : missedReleasesChronological(sinceVersion);
    return [
      for (final r in releases) ...r.tourSteps,
    ];
  }

  static String _normalizeVersion(String v) =>
      v.trim().replaceFirst(RegExp(r'^v', caseSensitive: false), '').split('+').first;

  static int compareSemVer(String a, String b) => _compareSemVer(a, b);

  static int _compareSemVer(String a, String b) {
    final pa = _normalizeVersion(a).split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final pb = _normalizeVersion(b).split('.').map((s) => int.tryParse(s) ?? 0).toList();
    for (int i = 0; i < 3; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }
}
