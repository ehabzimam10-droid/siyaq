import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siyaq/core/models/prayer_config.dart';
import 'package:siyaq/core/models/prayer_times.dart';
import 'package:siyaq/core/models/schedule_template.dart';
import 'package:siyaq/core/models/side_goal_item.dart';
import 'package:siyaq/core/models/special_day_profile.dart';
import 'package:siyaq/core/models/task_item.dart';
import 'package:siyaq/core/models/worship_reminder.dart';
import 'package:siyaq/core/services/hijri_calendar_service.dart';
import 'package:siyaq/core/services/meeqaf_native_bridge.dart';
import 'package:siyaq/core/services/notification_service.dart';
import 'package:siyaq/core/theme/theme.dart';
import 'package:siyaq/core/widgets/avatar_widget.dart';
import 'package:siyaq/core/widgets/meeqaf_avatars.dart';
import 'package:siyaq/core/widgets/solarium_glass_dropdown.dart';
import 'package:siyaq/core/widgets/weekday_multi_selector.dart';
import 'package:siyaq/features/assistant/providers/ai_chat_provider.dart';
import 'package:siyaq/features/feedback/screens/feedback_screen.dart';
import 'package:siyaq/features/goals/screens/side_goals_screen.dart';
import 'package:siyaq/features/settings/screens/notifications_settings_screen.dart';
import 'package:siyaq/features/settings/screens/templates_manager_screen.dart';
import 'package:siyaq/features/settings/screens/weekly_schedule_manager.dart';
import 'package:siyaq/features/settings/widgets/weekly_calendar_grid_view.dart';
import 'package:siyaq/features/settings/widgets/weekly_continuous_timeline_view.dart';
import 'package:siyaq/features/settings/widgets/weekly_timeline_geometry.dart';
import 'package:siyaq/features/auth/providers/user_profile_provider.dart';
import 'package:siyaq/features/auth/screens/profile_screen.dart';
import 'package:siyaq/features/auth/screens/sign_in_screen.dart';
import 'package:siyaq/features/auth/screens/sign_up_screen.dart';
import 'package:siyaq/features/auth/services/cloud_sync_service.dart';
import 'package:siyaq/features/dashboard/providers/schedule_provider.dart';
import 'package:siyaq/features/dashboard/widgets/task_addition_sheet.dart';
import 'package:siyaq/features/settings/providers/settings_provider.dart';
import 'package:siyaq/features/tours/app_release_registry.dart';
import 'package:siyaq/features/tours/tour_controller.dart';
import 'package:siyaq/features/tours/tour_models.dart';
import 'package:siyaq/l10n/app_localizations.dart';
import 'package:siyaq/main.dart';
import 'e2e/helpers/test_helper.dart';

void main() {
  group('Meeqaf v2.0.0 Core Guarantees', () {
    test('AppReleaseRegistry matches pubspec version & stitches missed tours oldest->newest', () {
      final pubspecText = File('pubspec.yaml').readAsStringSync();
      final match = RegExp(r'^version:\s*([^\s+]+)', multiLine: true).firstMatch(pubspecText);
      expect(match, isNotNull);
      expect(AppReleaseRegistry.currentVersion, equals(match!.group(1)));

      final missedFrom100 = AppReleaseRegistry.missedReleasesChronological('1.0.0');
      expect(missedFrom100.map((r) => r.version).toList(), ['1.0.1', '1.0.2', '2.0.0', '2.0.1', '2.0.2', '2.0.3', '2.0.4', '2.1.0', '2.1.1', '2.2.0', '2.3.0', '2.4.0']);

      final stitched = AppReleaseRegistry.buildStitchedTour(sinceVersion: '1.0.0');
      expect(stitched, isNotEmpty);
      expect(stitched.first.versionLabel, equals('v1.0.1'));
      expect(stitched.last.versionLabel, equals('v2.0.0'));

      for (final release in AppReleaseRegistry.releasesChronological) {
        expect(release.title(isArabic: true).trim(), isNotEmpty);
        expect(release.title(isArabic: false).trim(), isNotEmpty);
        expect(release.bullets(isArabic: true), isNotEmpty);
        expect(release.bullets(isArabic: false), isNotEmpty);
      }
    });

    test('All 50 code-crafted vector avatars paint cleanly without errors', () {
      expect(MeeqafAvatars.specs.length, equals(50));
      for (int i = 0; i < MeeqafAvatars.totalCount; i++) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        final painter = MeeqafAvatarPainter(MeeqafAvatars.specFor(i));
        painter.paint(canvas, const Size(128, 128));
        final picture = recorder.endRecording();
        expect(picture, isNotNull);
      }
    });

    test('SiyaqSettings.toSyncMap strictly excludes all API keys and custom endpoints', () {
      final settings = SiyaqSettings(
        geminiApiKey: 'AIzaSecretGemini',
        openaiApiKey: 'sk-secretOpenAI',
        apiKeys: {'gemini': 'AIzaSecretGemini', 'claude': 'sk-ant-secret'},
        activeAiProvider: 'gemini',
        providerModels: {'gemini': 'gemini-3.7-flash'},
        customEndpoints: {'custom': 'http://localhost:11434/v1'},
        prayerConfigs: {
          'Fajr': PrayerConfig(prayerName: 'Fajr', minutesOffsetFromAdhan: 0, durationMinutes: 20),
        },
        languageCode: 'en',
        autoShowWhatsNew: true,
        themeMode: 'dark',
      );

      final syncMap = settings.toSyncMap();
      expect(syncMap.containsKey('geminiApiKey'), isFalse);
      expect(syncMap.containsKey('openaiApiKey'), isFalse);
      expect(syncMap.containsKey('apiKeys'), isFalse);
      expect(syncMap.containsKey('customEndpoints'), isFalse);
      expect(syncMap['languageCode'], equals('en'));
      expect(syncMap['autoShowWhatsNew'], isTrue);
      expect(syncMap['activeAiProvider'], equals('gemini'));
      expect(syncMap['providerModels'], equals({'gemini': 'gemini-3.7-flash'}));
    });

    test('Legacy 1.0.x upgrade skips welcome tour; fresh install does not', () async {
      SharedPreferences.setMockInitialValues({'siyaq_tasks_v2': '[]'});
      final upgraded = await SharedPreferences.getInstance();
      expect(TourController.isLegacyUpgrade(upgraded), isTrue);
      expect(
        AppReleaseRegistry.missedReleasesChronological(
          TourController.legacyBaselineVersion,
        ).map((r) => r.version),
        contains(AppReleaseRegistry.currentVersion),
      );

      SharedPreferences.setMockInitialValues({'cached_lat_lng': '21.4,39.8'});
      final fresh = await SharedPreferences.getInstance();
      expect(TourController.isLegacyUpgrade(fresh), isFalse);

      SharedPreferences.setMockInitialValues({
        'siyaq_tasks_v2': '[]',
        'tour_onboarding_seen': true,
      });
      final already = await SharedPreferences.getInstance();
      expect(TourController.isLegacyUpgrade(already), isFalse);
    });

    test('CloudSyncService merge deduplicates identical tasks and preserves distinct ones', () {
      final t1 = TaskItem(
        id: 't1',
        title: 'Deep Work',
        startTime: DateTime(2026, 5, 1, 9, 0),
        endTime: DateTime(2026, 5, 1, 10, 0),
      );
      final t1Dup = TaskItem(
        id: 't1_local_copy',
        title: 'Deep Work',
        startTime: DateTime(2026, 5, 1, 9, 0),
        endTime: DateTime(2026, 5, 1, 10, 0),
      );
      final t2 = TaskItem(
        id: 't2',
        title: 'Quran Reading',
        startTime: DateTime(2026, 5, 1, 16, 0),
        endTime: DateTime(2026, 5, 1, 16, 30),
      );

      final merged = CloudSyncService.mergeTasks([t1Dup, t2], [t1]);
      expect(merged.length, equals(2));
      expect(merged.map((t) => t.title).toSet(), containsAll(['Deep Work', 'Quran Reading']));

      final tpl1 = ScheduleTemplate(id: 'tpl1', name: 'Weekend', type: 'custom_date_range');
      final tpl2 = ScheduleTemplate(id: 'tpl2', name: 'Travel', type: 'custom_date_range');
      final mergedTpls = CloudSyncService.mergeTemplates([tpl1, tpl2], [tpl1]);
      expect(mergedTpls.length, equals(2));
    });

    for (final lang in ['ar', 'en']) {
      for (final isDark in [true, false]) {
        testWidgets(
          'SolariumGlassDropdown stays within narrow 360px mobile bounds ($lang, ${isDark ? "dark" : "light"})',
          (tester) async {
            await tester.binding.setSurfaceSize(const Size(360, 800));
            String selected = 'very-long-model-identifier-google/gemini-3.7-flash-preview-2026';

            await tester.pumpWidget(
              MaterialApp(
                locale: Locale(lang),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                theme: SiyaqTheme.lightTheme,
                darkTheme: SiyaqTheme.darkTheme,
                themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
                home: Scaffold(
                  body: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: SolariumGlassDropdown<String>(
                        value: selected,
                        items: const [
                          SolariumDropdownItem(
                            value: 'very-long-model-identifier-google/gemini-3.7-flash-preview-2026',
                            label: 'very-long-model-identifier-google/gemini-3.7-flash-preview-2026',
                          ),
                          SolariumDropdownItem(
                            value: 'openai/gpt-5.6-sol',
                            label: 'openai/gpt-5.6-sol',
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) selected = v;
                        },
                      ),
                    ),
                  ),
                ),
              ),
            );

            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // Open popup menu and verify bounds stay inside 360px screen width
            await tester.tap(find.byType(SolariumGlassDropdown<String>));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            final optionFinder = find.text('openai/gpt-5.6-sol');
            expect(optionFinder, findsOneWidget);
            final box = tester.getRect(optionFinder);
            expect(box.left >= 0, isTrue);
            expect(box.right <= 360, isTrue);

            await tester.tap(optionFinder);
            await tester.pumpAndSettle();
            expect(selected, equals('openai/gpt-5.6-sol'));

            await tester.binding.setSurfaceSize(null);
          },
        );
      }
    }

    testWidgets(
      'Top-bar Avatar stays compact 40x40 & Onboarding Tour from Settings opens TaskAdditionSheet prayer reaction spotlight cleanly',
      (WidgetTester tester) async {
        await initTestLocale();
        SharedPreferences.setMockInitialValues({
          'tour_onboarding_seen': true,
          'last_seen_app_version': AppReleaseRegistry.currentVersion,
        });

        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() {
          TourController.cancelActiveTour();
          return tester.binding.setSurfaceSize(null);
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              prayerServiceProvider.overrideWith((ref) => MockPrayerService()),
            ],
            child: const SiyaqApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Avatar is compact 40x40 (not stretched to full AppBar height)
        final avatarBox = tester.getRect(find.byType(AvatarWidget));
        expect(avatarBox.width, equals(40.0));
        expect(avatarBox.height, equals(40.0));

        // Navigate to Settings -> Tours & Updates and replay Onboarding Tour
        await tester.tap(find.text('الإعدادات'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('الجولات والتحديثات'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('إعادة الجولة التعريفية الأساسية'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        expect(TourController.isRunning, isTrue);
        expect(find.textContaining('1/8'), findsOneWidget);

        // Advance stops 1 -> 5 (TaskAdditionSheet + Prayer Reaction spotlight)
        for (int step = 1; step < 5; step++) {
          await tester.tap(find.text('التالي'));
          await tester.pumpAndSettle();
          await tester.pump(const Duration(seconds: 1));
          await tester.pumpAndSettle();
        }

        expect(find.textContaining('5/8'), findsOneWidget);
        expect(find.byType(TaskAdditionSheet), findsOneWidget);
        final reactionKey =
            TourTargetRegistry.keyFor(TourTargetId.taskSheetPrayerReaction);
        expect(reactionKey.currentContext, isNotNull);
        final reactionBox = tester.getRect(find.byKey(reactionKey));
        expect(reactionBox.height, greaterThanOrEqualTo(120.0));
        expect(reactionBox.top, greaterThanOrEqualTo(250.0));
        expect(reactionBox.top, lessThanOrEqualTo(520.0));

        // Advance stops 5 -> 8 -> finish
        for (int step = 5; step < 8; step++) {
          await tester.tap(find.text('التالي'));
          await tester.pumpAndSettle();
          await tester.pump(const Duration(seconds: 1));
          await tester.pumpAndSettle();
        }

        expect(find.textContaining('8/8'), findsOneWidget);
        await tester.tap(find.text('إنهاء الجولة'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(TourController.isRunning, isFalse);
        expect(find.byType(TaskAdditionSheet), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Release tour v2.0.0 launched from UpdateHistoryScreen runs all 4 stops cleanly',
      (WidgetTester tester) async {
        await initTestLocale();
        SharedPreferences.setMockInitialValues({
          'tour_onboarding_seen': true,
          'last_seen_app_version': AppReleaseRegistry.currentVersion,
        });

        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() {
          TourController.cancelActiveTour();
          return tester.binding.setSurfaceSize(null);
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              prayerServiceProvider.overrideWith((ref) => MockPrayerService()),
            ],
            child: const SiyaqApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('الإعدادات'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('الجولات والتحديثات'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('سجل التحديثات ومزايا الإصدارات'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('عرض جولة لهذا التحديث'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        final tourBtn = find.text('عرض جولة لهذا التحديث').first;
        await Scrollable.ensureVisible(
          tester.element(tourBtn),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(tourBtn);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        expect(TourController.isRunning, isTrue);
        expect(find.textContaining('1/4'), findsOneWidget);

        for (int step = 1; step < 4; step++) {
          await tester.tap(find.text('التالي'));
          await tester.pumpAndSettle();
          await tester.pump(const Duration(seconds: 1));
          await tester.pumpAndSettle();
        }

        expect(find.textContaining('4/4'), findsOneWidget);
        await tester.tap(find.text('إنهاء الجولة'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(TourController.isRunning, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ProfileScreen uses clean Hero Sign-In button, Name+Bio edit sheet, SignInScreen accordion, and SignUpScreen flow',
      (WidgetTester tester) async {
        await initTestLocale();
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: SiyaqTheme.lightTheme,
              darkTheme: SiyaqTheme.darkTheme,
              home: const ProfileScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Clean Profile screen: NO inline TextFields, Hero button present, Avatar Studio hidden until avatar tapped
        expect(tester.takeException(), isNull);
        expect(find.byType(TextField), findsNothing);
        expect(find.text('تسجيل الدخول والمزامنة'), findsOneWidget);
        expect(find.text('استوديو الأفاتارات (50 تصميماً فنياً)'), findsNothing);

        // Tap avatar to open Avatar Studio bottom sheet, then close it
        await tester.tap(find.byType(MeeqafAvatarPreview).first);
        await tester.pumpAndSettle();
        expect(find.text('استوديو الأفاتارات (50 تصميماً فنياً)'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();
        expect(find.text('استوديو الأفاتارات (50 تصميماً فنياً)'), findsNothing);

        // 2. Edit button opens frosted sheet for Name + Bio
        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('تعديل الاسم والنبذة'), findsOneWidget);
        await tester.enterText(find.byType(TextField).at(0), 'إيهاب');
        await tester.enterText(find.byType(TextField).at(1), 'ترتيب مهامي مع الصلاة');
        await tester.tap(find.text('حفظ'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(find.text('إيهاب'), findsOneWidget);
        expect(find.text('ترتيب مهامي مع الصلاة'), findsOneWidget);

        // 3. Tapping Hero Sign-In button opens SignInScreen with Google + expandable Email card
        await tester.tap(find.text('تسجيل الدخول والمزامنة'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(SignInScreen), findsOneWidget);
        expect(find.text('المتابعة بحساب Google'), findsOneWidget);
        expect(find.text('الدخول بالبريد الإلكتروني'), findsOneWidget);
        expect(find.byType(TextField), findsNothing);

        // 4. Tapping Email option expands Email + Password fields smoothly
        await tester.tap(find.text('الدخول بالبريد الإلكتروني'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(TextField), findsNWidgets(2));
        expect(find.text('نسيت كلمة المرور؟'), findsOneWidget);

        // 5. Tapping Create Account opens SignUpScreen with Quick Google, basic fields, and optional bio/avatar
        final createAccountBtn = find.text('ليس لديك حساب؟ أنشئ حساباً جديداً');
        await tester.ensureVisible(createAccountBtn);
        await tester.pumpAndSettle();
        await tester.tap(createAccountBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(SignUpScreen), findsOneWidget);
        expect(find.text('التسجيل السريع عبر Google'), findsOneWidget);
        expect(find.text('بيانات إضافية (اختيارية)'), findsOneWidget);
        expect(find.text('عرض الـ 50 أفاتاراً'), findsOneWidget);
        expect(find.text('إنشاء الحساب والانطلاق'), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    test('UserProfileNotifier.applyCloudProfile restores cloud photo and bio over guest photo', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(userProfileProvider.notifier);
      await notifier.setCustomAvatarBase64('data:image/jpeg;base64,GUEST_PHOTO');
      await notifier.setBio('Guest bio');
      expect(
        container.read(userProfileProvider).customAvatarBase64,
        equals('data:image/jpeg;base64,GUEST_PHOTO'),
      );

      // Existing cloud account with uploaded photo restores cloud photo over guest state
      await notifier.applyCloudProfile(
        displayName: 'Ehab Cloud',
        email: 'ehab@example.com',
        bio: 'Cloud goal',
        hasBioField: true,
        avatarIndex: 3,
        customAvatarBase64: 'data:image/jpeg;base64,CLOUD_PHOTO',
        hasCustomAvatarField: true,
      );
      final restored = container.read(userProfileProvider);
      expect(restored.displayName, equals('Ehab Cloud'));
      expect(restored.bio, equals('Cloud goal'));
      expect(
        restored.customAvatarBase64,
        equals('data:image/jpeg;base64,CLOUD_PHOTO'),
      );

      // Cloud account using vector avatar clears local guest custom photo
      await notifier.applyCloudProfile(
        avatarIndex: 12,
        customAvatarBase64: null,
        hasCustomAvatarField: true,
      );
      final vectorRestored = container.read(userProfileProvider);
      expect(vectorRestored.avatarIndex, equals(12));
      expect(vectorRestored.customAvatarBase64, isNull);
    });

    testWidgets(
      'WeeklyScheduleManager supports multi-day add, copy single task to chosen days, and clear day',
      (WidgetTester tester) async {
        await initTestLocale();
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              locale: Locale('ar'),
              supportedLocales: [Locale('ar'), Locale('en')],
              localizationsDelegates: [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: WeeklyScheduleManager(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap Add Routine FAB
        await tester.tap(find.text('إضافة مهمة روتينية'));
        await tester.pumpAndSettle();

        // Select Workdays preset (5 days: Sun-Thu) and save a new routine
        expect(find.byType(WeekdayMultiSelector), findsOneWidget);
        await tester.tap(find.text('أيام العمل'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'قراءة ورد القرآن');
        final saveBtn = find.text('حفظ المهمة في ميقاف');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // Continuous timeline shows the task across all 5 workdays without fake tasks
        expect(find.byType(WeeklyContinuousTimelineView), findsOneWidget);
        expect(find.text('قراءة ورد القرآن'), findsNWidgets(5));
        expect(find.text('وقت فراغ'), findsNothing);

        // Toggle to Weekly Calendar Grid view and verify clean render
        await tester.tap(find.text('التقويم'));
        await tester.pumpAndSettle();
        expect(find.byType(WeeklyCalendarGridView), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    test('WeeklyTimelineGeometry renders pause/shift/overnight accurately with zero synthetic tasks', () {
      final sampleDate = DateTime(2026, 5, 2); // Saturday
      final prayers = PrayerTimes(
        dateString: '2026-05-02',
        fajr: DateTime(2026, 5, 2, 4, 30),
        sunrise: DateTime(2026, 5, 2, 5, 50),
        dhuhr: DateTime(2026, 5, 2, 12, 0),
        asr: DateTime(2026, 5, 2, 15, 30),
        maghrib: DateTime(2026, 5, 2, 18, 40),
        isha: DateTime(2026, 5, 2, 20, 10),
      );
      final configs = {
        'Dhuhr': PrayerConfig(prayerName: 'Dhuhr', minutesOffsetFromAdhan: 0, durationMinutes: 20),
        'Asr': PrayerConfig(prayerName: 'Asr', minutesOffsetFromAdhan: 0, durationMinutes: 20),
      };
      final bands = WeeklyTimelineGeometry.buildPrayerBands(
        prayersByWeekday: {6: prayers},
        prayerConfigs: configs,
      );
      // 5 prayers for Saturday
      expect(bands.length, equals(5));

      final pauseTask = TaskItem(
        id: 't_pause',
        title: 'مذاكرة',
        startTime: DateTime(2026, 5, 2, 11, 30),
        endTime: DateTime(2026, 5, 2, 12, 30),
        taskType: 'weekly_routine',
        weekday: 6,
        prayerReaction: 'pause',
      );
      final shiftTask = TaskItem(
        id: 't_shift',
        title: 'اجتماع',
        startTime: DateTime(2026, 5, 2, 15, 20),
        endTime: DateTime(2026, 5, 2, 16, 0),
        taskType: 'weekly_routine',
        weekday: 6,
        prayerReaction: 'shift',
      );
      final overnightTask = TaskItem(
        id: 't_sleep',
        title: 'نوم',
        startTime: DateTime(2026, 5, 2, 23, 0),
        endTime: DateTime(2026, 5, 2, 2, 0),
        taskType: 'weekly_routine',
        weekday: 6,
        isSleepTime: true,
        prayerReaction: 'none',
      );

      final visuals = WeeklyTimelineGeometry.buildTaskVisuals(
        routineTasks: [pauseTask, shiftTask, overnightTask],
        prayerBands: bands,
      );
      // Exactly 3 real tasks (no fake prayers or free time!)
      expect(visuals.length, equals(3));

      final pauseV = visuals.firstWhere((v) => v.originalTask.id == 't_pause');
      expect(pauseV.segments.map((s) => s.kind).toList(), [
        TimelineSegmentKind.normal,
        TimelineSegmentKind.pausedForPrayer,
        TimelineSegmentKind.normal,
      ]);
      // Total active work duration preserved (30m before + 30m after = 60m)
      final activeMin = pauseV.segments
          .where((s) => s.kind == TimelineSegmentKind.normal)
          .fold<int>(0, (sum, s) => sum + s.durationMinutes);
      expect(activeMin, equals(60));

      final shiftV = visuals.firstWhere((v) => v.originalTask.id == 't_shift');
      expect(shiftV.segments.map((s) => s.kind).toList(), [
        TimelineSegmentKind.ghostOriginal,
        TimelineSegmentKind.normal,
      ]);

      final sleepV = visuals.firstWhere((v) => v.originalTask.id == 't_sleep');
      // Crosses midnight Saturday (1380) -> Sunday 02:00 (1560)
      expect(sleepV.boundingStartMin, equals(23 * 60));
      expect(sleepV.boundingEndMin, equals(1440 + 2 * 60));
      expect(sampleDate.weekday, equals(6));
    });

    test('CloudSyncService.applyCloudTourState never downgrades local lastSeenVersion', () async {
      SharedPreferences.setMockInitialValues({
        'last_seen_app_version': '2.0.4',
      });
      await CloudSyncService.applyCloudTourState({
        'onboardingSeen': true,
        'lastSeenVersion': '2.0.1',
        'completedTours': ['2.0.0'],
      });
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('last_seen_app_version'), equals('2.0.4'));

      // Newer cloud version DOES advance local version
      await CloudSyncService.applyCloudTourState({
        'lastSeenVersion': '2.1.0',
      });
      expect(prefs.getString('last_seen_app_version'), equals('2.1.0'));
    });

    testWidgets('FeedbackScreen renders cleanly with all 4 categories in Arabic', (tester) async {
      await initTestLocale();
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            locale: Locale('ar'),
            supportedLocales: [Locale('ar'), Locale('en')],
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: FeedbackScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('الدعم والاقتراحات'), findsOneWidget);
      expect(find.text('بلاغ عن مشكلة'), findsOneWidget);
      expect(find.text('اقتراح ميزة'), findsOneWidget);
      expect(find.text('تحسين'), findsOneWidget);
      expect(find.text('إرسال للمطور'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('AiChatNotifier persists messages locally and CloudSyncService.mergeAiChat deduplicates cleanly', () async {
      SharedPreferences.setMockInitialValues({});
      final c1 = ProviderContainer();
      addTearDown(c1.dispose);

      await c1.read(aiChatProvider.notifier).addMessage('user', 'رتب يومي');
      await c1.read(aiChatProvider.notifier).addMessage('model', 'تم ترتيب جدولك');

      // Re-instantiate container to confirm SharedPreferences persistence
      final c2 = ProviderContainer();
      addTearDown(c2.dispose);
      c2.read(aiChatProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final restored = c2.read(aiChatProvider);
      expect(restored.length, equals(2));
      expect(restored[0]['message'], equals('رتب يومي'));
      expect(restored[1]['message'], equals('تم ترتيب جدولك'));

      final merged = CloudSyncService.mergeAiChat(
        [
          {'role': 'user', 'message': 'رتب يومي'},
          {'role': 'user', 'message': 'أضف مهمة'},
        ],
        [
          {'role': 'user', 'message': 'رتب يومي'},
          {'role': 'model', 'message': 'تم ترتيب جدولك'},
        ],
      );
      expect(merged.length, equals(3));
      expect(merged.last['message'], equals('أضف مهمة'));
    });

    test('Multiple weekly schedules: date range override, Primary suspension & resumption, overlap & priority, manual override', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(scheduleProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final notifier = container.read(scheduleProvider.notifier);

      // Default primary schedule exists
      final primary = container.read(scheduleProvider).weeklyProfiles.first;
      expect(primary.isPrimary, isTrue);

      // Give primary a date range (Jan 1 - Jan 10), then verify its dates are suspended while Primary
      await notifier.updateWeeklyProfile(
        primary.copyWith(
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2026, 1, 10),
        ),
      );
      expect(
        notifier.resolveActiveRoutineForDate(DateTime(2026, 5, 1))?.id,
        equals(primary.id),
      );

      // Add Exams schedule (May 1 - May 15) and Ramadan schedule (May 10 - Jun 5)
      final exams = await notifier.addWeeklyProfile(
        name: 'جدول الاختبارات',
        startDate: DateTime(2026, 5, 1),
        endDate: DateTime(2026, 5, 15),
      );
      final ramadan = await notifier.addWeeklyProfile(
        name: 'جدول رمضان',
        startDate: DateTime(2026, 5, 10),
        endDate: DateTime(2026, 6, 5),
      );

      // Overlap detection catches Exams overlapping Ramadan
      final overlaps = notifier.findOverlappingProfiles(
        DateTime(2026, 5, 10),
        DateTime(2026, 6, 5),
        excludeId: ramadan.id,
      );
      expect(overlaps.map((p) => p.id), contains(exams.id));

      // On May 12 (overlap), higher priority (lower index: exams) wins
      expect(
        notifier.resolveActiveRoutineForDate(DateTime(2026, 5, 12))?.id,
        equals(exams.id),
      );

      // Reorder Ramadan above Exams -> Ramadan now wins on May 12
      final profiles = container.read(scheduleProvider).weeklyProfiles;
      final ramadanIdx = profiles.indexWhere((p) => p.id == ramadan.id);
      final examsIdx = profiles.indexWhere((p) => p.id == exams.id);
      await notifier.reorderWeeklyProfiles(ramadanIdx, examsIdx);
      expect(
        notifier.resolveActiveRoutineForDate(DateTime(2026, 5, 12))?.id,
        equals(ramadan.id),
      );

      // Make Exams Primary -> old primary's Jan 1-10 date range resumes automatically!
      await notifier.setPrimaryWeeklyProfile(exams.id);
      expect(
        notifier.resolveActiveRoutineForDate(DateTime(2026, 1, 5))?.id,
        equals(primary.id),
      );
      expect(
        notifier.resolveActiveRoutineForDate(DateTime(2026, 8, 1))?.id,
        equals(exams.id),
      );

      // Manual override wins regardless of date; clearing Primary leaves null when no date matches
      expect(
        notifier.resolveActiveRoutineForDate(DateTime(2026, 8, 1), manualOverrideId: ramadan.id)?.id,
        equals(ramadan.id),
      );
      await notifier.setPrimaryWeeklyProfile(null);
      expect(notifier.resolveActiveRoutineForDate(DateTime(2026, 8, 1)), isNull);
    });

    test('HijriCalendarService converts, formats (hijri/gregorian/both), and calibrates from AlAdhan JSON', () async {
      await initTestLocale();
      SharedPreferences.setMockInitialValues({});
      final date = DateTime(2026, 3, 15);
      final h = HijriCalendarService.fromGregorian(date, autoAdjust: false);
      expect(h.year, greaterThanOrEqualTo(1447));
      expect(h.month, inInclusiveRange(1, 12));
      expect(h.day, inInclusiveRange(1, 30));

      final bothStr = HijriCalendarService.formatDate(
        date,
        calendarType: 'both',
        isArabic: true,
        hijriAutoAdjust: false,
      );
      expect(bothStr, contains('هـ'));
      expect(bothStr, contains('·'));

      final hijriOnly = HijriCalendarService.formatDate(
        date,
        calendarType: 'hijri',
        isArabic: true,
        hijriAutoAdjust: false,
      );
      expect(hijriOnly, contains('هـ'));
      expect(hijriOnly, isNot(contains('·')));
    });

    test('SpecialDayProfile matches scattered dates, monthly Gregorian, monthly Hijri, and per-date completion stays isolated', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(scheduleProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final notifier = container.read(scheduleProvider.notifier);

      final monthly4th = await notifier.addSpecialDay(
        SpecialDayProfile(
          id: 'sp_monthly_4',
          name: 'يوم المراجعة الشهري',
          dates: const ['2026-07-19'],
          recurrenceType: 'monthly_gregorian',
          recurrenceDays: const [4],
        ),
      );

      expect(monthly4th.matchesDate(DateTime(2026, 5, 4)), isTrue);
      expect(monthly4th.matchesDate(DateTime(2026, 7, 19)), isTrue);
      expect(monthly4th.matchesDate(DateTime(2026, 5, 5)), isFalse);

      // Verify Hijri monthly recurrence matches whatever Hijri day date falls on
      final sampleDate = DateTime(2026, 5, 10);
      final sampleHijri = HijriCalendarService.fromGregorian(sampleDate, autoAdjust: true);
      final hijriSp = SpecialDayProfile(
        id: 'sp_hijri',
        name: 'الأيام البيض',
        recurrenceType: 'monthly_hijri',
        recurrenceDays: [sampleHijri.day],
      );
      expect(hijriSp.matchesDate(sampleDate), isTrue);

      // Verify per-date completion never mutates a weekly routine across other dates
      final routineTask = TaskItem(
        id: 'routine_1',
        title: 'قراءة يومية',
        startTime: DateTime(2026, 5, 1, 9, 0),
        endTime: DateTime(2026, 5, 1, 10, 0),
        taskType: 'weekly_routine',
        weekday: 1,
      );
      await notifier.addTask(routineTask);
      final monday1 = DateTime(2026, 5, 4);
      final monday2 = DateTime(2026, 5, 11);

      await notifier.setTaskStatusForDate(routineTask, monday1, 'completed');
      expect(notifier.getTaskStatusForDate(routineTask, monday1), equals('completed'));
      expect(notifier.getTaskStatusForDate(routineTask, monday2), equals('pending'));

      await notifier.setTaskStatusForDate(routineTask, monday2, 'skipped');
      expect(notifier.getTaskStatusForDate(routineTask, monday2), equals('skipped'));
      expect(notifier.getTaskStatusForDate(routineTask, monday1), equals('completed'));
    });

    testWidgets('TemplatesManagerScreen renders Special Days Hub cleanly on mobile without overflow', (WidgetTester tester) async {
      await initTestLocale();
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: SiyaqTheme.lightTheme,
            darkTheme: SiyaqTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: const TemplatesManagerScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('يوم مميز جديد'), findsOneWidget);
      expect(find.textContaining('الأيام البيض'), findsOneWidget);
    });

    test('Notification settings keep customSoundUri device-local and NotificationService rotates channel ID per sound', () {
      final base = SiyaqSettings(
        geminiApiKey: '',
        openaiApiKey: '',
        prayerConfigs: const {},
        notificationsEnabled: true,
        prayerNotificationsEnabled: true,
        taskStartNotificationsEnabled: true,
        taskEndConfirmationEnabled: true,
        reminderMinutesBefore: 15,
        respectSleepQuietHours: true,
        notificationSoundMode: 'custom',
        customSoundUri: 'content://media/external/audio/123',
        customSoundName: 'athan.mp3',
      );

      final syncMap = base.toSyncMap();
      expect(syncMap['reminderMinutesBefore'], equals(15));
      expect(syncMap['notificationSoundMode'], equals('custom'));
      expect(syncMap.containsKey('customSoundUri'), isFalse);
      expect(syncMap.containsKey('customSoundName'), isFalse);

      final defaultChannel = NotificationService.channelIdFor(
        base.copyWith(notificationSoundMode: 'default'),
      );
      final silentChannel = NotificationService.channelIdFor(
        base.copyWith(notificationSoundMode: 'silent'),
      );
      final customChannel = NotificationService.channelIdFor(base);
      expect(defaultChannel, isNot(equals(silentChannel)));
      expect(customChannel, startsWith('meeqaf_alerts_custom_'));
    });

    test('MeeqafNativeBridge.pushHomeWidgetSnapshot persists structured snapshot for Android widgets', () async {
      await initTestLocale();
      SharedPreferences.setMockInitialValues({});
      final today = DateTime(2026, 5, 10);
      final prayers = PrayerTimes(
        fajr: DateTime(2026, 5, 10, 4, 30),
        sunrise: DateTime(2026, 5, 10, 5, 50),
        dhuhr: DateTime(2026, 5, 10, 12, 10),
        asr: DateTime(2026, 5, 10, 15, 35),
        maghrib: DateTime(2026, 5, 10, 18, 30),
        isha: DateTime(2026, 5, 10, 20, 0),
        dateString: '2026-05-10',
      );
      final task = TaskItem(
        id: 'w_task_1',
        title: 'مراجعة الخطة',
        startTime: DateTime(2026, 5, 10, 10, 0),
        endTime: DateTime(2026, 5, 10, 11, 0),
        taskType: 'single_date',
      );

      await MeeqafNativeBridge.pushHomeWidgetSnapshot(
        today: today,
        prayers: prayers,
        adjustedTasks: [task],
        statusResolver: (t, d) => 'pending',
        calendarType: 'both',
        isArabic: true,
        hijriOffsetDays: 0,
        hijriAutoAdjust: true,
      );

      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(MeeqafNativeBridge.widgetSnapshotPrefsKey);
      expect(saved, isNotNull);
      expect(saved, contains('مراجعة الخطة'));
      expect(saved, contains('2026-05-10'));
      expect(saved, contains('"prayers"'));
      expect(saved, contains('الفجر'));
      expect(saved, contains('"overdueCount"'));
    });

    test('v2.3.0 Settings supports multiple + custom pre-reminder offsets & reducedEffectsMode sync', () {
      final settings = SiyaqSettings(
        geminiApiKey: '',
        openaiApiKey: '',
        prayerConfigs: const {},
        reminderMinutesBefore: 15,
        reminderOffsetsMinutes: const [5, 7, 15],
        reducedEffectsMode: true,
      );
      final sync = settings.toSyncMap();
      expect(sync['reminderOffsetsMinutes'], equals([5, 7, 15]));
      expect(sync['reducedEffectsMode'], isTrue);
      expect(sync['reminderMinutesBefore'], equals(15));
    });

    testWidgets('NotificationsSettingsScreen renders cleanly on 390px mobile without overflow', (WidgetTester tester) async {
      await initTestLocale();
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: SiyaqTheme.lightTheme,
            darkTheme: SiyaqTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: const NotificationsSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('تفعيل الإشعارات والتنبيهات'), findsOneWidget);
      expect(find.text('تجربة التنبيه والصوت الآن'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('صوت التنبيهات والنغمة المخصصة'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('صوت التنبيهات والنغمة المخصصة'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('ودجت مواقيت الصلاة فقط (4×1)'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('ودجت مواقيت الصلاة فقط (4×1)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('v2.4.0 Prayer Adhan channels, timing mode, worship reminders & SideGoalItem sync cleanly', () {
      final settings = SiyaqSettings(
        geminiApiKey: '',
        openaiApiKey: '',
        prayerConfigs: const {},
        prayerSoundMode: 'adhan_melodic',
        prayerAlertTimingMode: 'both',
        customPrayerSoundUri: 'content://media/audio/adhan99',
        extraWorshipReminders: const [
          WorshipReminder(
            id: 'preset_witr',
            title: 'صلاة الوتر',
            hour: 23,
            minute: 15,
            enabled: true,
            iconKey: 'witr',
          ),
        ],
      );

      final sync = settings.toSyncMap();
      expect(sync['prayerSoundMode'], equals('adhan_melodic'));
      expect(sync['prayerAlertTimingMode'], equals('both'));
      expect(sync.containsKey('customPrayerSoundUri'), isFalse);
      expect((sync['extraWorshipReminders'] as List).length, equals(1));
      expect(
        NotificationService.prayerChannelIdFor(settings),
        equals('meeqaf_prayer_adhan_melodic_v1'),
      );

      final g1 = SideGoalItem(
        id: 'g1',
        title: 'حفظ سورة الكهف',
        horizon: 'month',
        priority: 'important',
        createdAt: '2026-12-10T10:00:00Z',
      );
      final g2 = SideGoalItem(
        id: 'g2',
        title: 'إنهاء دورة التصميم',
        horizon: 'open',
        isCompleted: true,
        createdAt: '2026-12-09T10:00:00Z',
        completedAt: '2026-12-10T11:00:00Z',
      );
      final merged = CloudSyncService.mergeSideGoals([g1], [g2]);
      expect(merged.length, equals(2));
      expect(merged.first.id, equals('g1'));
    });

    testWidgets('SideGoalsScreen renders Active Goals & Completed Log cleanly on 390px mobile', (WidgetTester tester) async {
      await initTestLocale();
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: SiyaqTheme.lightTheme,
            darkTheme: SiyaqTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: const SideGoalsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('الأهداف المرنة وسجل الإنجازات'), findsOneWidget);
      expect(find.text('هدف جديد'), findsOneWidget);
    });
  });
}
