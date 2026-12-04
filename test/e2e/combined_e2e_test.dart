import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siyaq/features/tours/app_release_registry.dart';
import 'package:siyaq/core/widgets/floating_app_bar.dart';
import 'package:siyaq/core/widgets/liquid_orb_fab.dart';
import 'package:siyaq/core/widgets/solarium_glass_container.dart';
import 'package:siyaq/features/calendar/screens/calendar_screen.dart';
import 'package:siyaq/features/dashboard/providers/schedule_provider.dart';
import 'package:siyaq/features/home/screens/home_screen.dart';
import 'package:siyaq/features/settings/screens/prayer_settings_screen.dart';
import 'package:siyaq/main.dart';
import 'helpers/test_helper.dart';

void main() {
  setUpAll(() async {
    await initTestLocale();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'tour_onboarding_seen': true,
      'last_seen_app_version': AppReleaseRegistry.currentVersion,
    });
  });

  Widget buildTestApp() {
    return ProviderScope(
      overrides: [
        prayerServiceProvider.overrideWith((ref) => MockPrayerService()),
      ],
      child: const SiyaqApp(),
    );
  }

  group('Combined E2E Tests (Tiers 3 & 4)', () {
    // ==========================================
    // Tier 3 - Cross-Feature Combinations
    // ==========================================

    testWidgets('T3.1 (Locale + Theme): Navigate to Calendar (ar locale formatted) and toggle theme mode', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('التقويم'));
      await tester.pumpAndSettle();

      final todayStr = DateFormat('EEEE', 'ar').format(DateTime.now());
      expect(find.text(todayStr), findsOneWidget);

      final toggleButton = find.byKey(const Key('theme_toggle_button'));
      expect(toggleButton, findsOneWidget);
      await tester.tap(toggleButton);
      await tester.pumpAndSettle();

      expect(find.text(todayStr), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('T3.2 (Theme + Blur): Toggle dark mode, scroll Settings Screen, and verify FloatingAppBar blur and dark theme', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Switch to Dark Mode
      final toggleButton = find.byKey(const Key('theme_toggle_button'));
      await tester.tap(toggleButton);
      await tester.pumpAndSettle();

      await tester.tap(find.text('الإعدادات'));
      await tester.pumpAndSettle();

      final settingsList = find.byType(ListView);
      expect(settingsList, findsOneWidget);
      await tester.drag(settingsList, const Offset(0, -300));
      await tester.pumpAndSettle();

      final glassContainerFinder = find.descendant(
        of: find.byType(FloatingAppBar),
        matching: find.byType(SolariumGlassContainer),
      );
      final glassContainer = tester.widget<SolariumGlassContainer>(glassContainerFinder);
      expect(glassContainer.blur, equals(24.0));

      final BuildContext context = tester.element(find.byType(HomeScreen));
      expect(Theme.of(context).brightness, equals(Brightness.dark));
    });

    testWidgets('T3.3 (Locale + Scroll + Dialog): Scroll Calendar Screen, open DatePicker dialog, verify Arabic localization, and close it cleanly', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('التقويم'));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(CalendarScreen), const Offset(0, -30));
      await tester.pumpAndSettle();

      final todayStr = DateFormat('EEEE', 'ar').format(DateTime.now());
      await tester.tap(find.text(todayStr));
      await tester.pumpAndSettle();

      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(find.text('حسنًا'), findsOneWidget);
      await tester.tap(find.text('الإلغاء'));
      await tester.pumpAndSettle();

      final glassContainerFinder = find.descendant(
        of: find.byType(FloatingAppBar),
        matching: find.byType(SolariumGlassContainer),
      );
      expect(tester.widget<SolariumGlassContainer>(glassContainerFinder).blur, equals(24.0));
    });

    testWidgets('T3.4 (Prayer settings + Theme): Switch to Dark theme, navigate to PrayerSettingsScreen, verify Arabic prayer titles', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final toggleButton = find.byKey(const Key('theme_toggle_button'));
      await tester.tap(toggleButton); // Dark
      await tester.pumpAndSettle();

      await tester.tap(find.text('الإعدادات'));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -180));
      await tester.pumpAndSettle();

      await tester.tap(find.text('الذكاء الاصطناعي وأوقات الصلاة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إعدادات أوقات وتنبيهات الصلاة'));
      await tester.pumpAndSettle();

      expect(find.byType(PrayerSettingsScreen), findsOneWidget);
      expect(find.text('صلاة الفجر'), findsOneWidget);

      final BuildContext context = tester.element(find.byType(PrayerSettingsScreen));
      expect(Theme.of(context).brightness, equals(Brightness.dark));
    });

    // ==========================================
    // Tier 4 - Real-World Application Scenarios
    // ==========================================

    testWidgets('T4.1 (User Onboarding Flow): Fresh launch shows Welcome modal -> skip -> navigate to Calendar -> open & confirm DatePicker', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Welcome Modal appears on first launch
      expect(find.text('تخطي الآن'), findsOneWidget);
      await tester.tap(find.text('تخطي الآن'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('التقويم'));
      await tester.pumpAndSettle();

      final todayStr = DateFormat('EEEE', 'ar').format(DateTime.now());
      expect(find.text(todayStr), findsOneWidget);

      await tester.tap(find.text(todayStr));
      await tester.pumpAndSettle();

      expect(find.byType(DatePickerDialog), findsOneWidget);
      final okButton = find.byWidgetPredicate((w) => w is Text && (w.data == 'حسنًا' || w.data == 'موافق' || w.data == 'OK'));
      await tester.tap(okButton);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('T4.2 (Theme & Prayer Settings): Toggle Dark mode, open PrayerSettingsScreen, adjust Fajr start offset slider to +10', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final toggleButton = find.byKey(const Key('theme_toggle_button'));
      await tester.tap(toggleButton); // Dark
      await tester.pumpAndSettle();

      await tester.tap(find.text('الإعدادات'));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -180));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الذكاء الاصطناعي وأوقات الصلاة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إعدادات أوقات وتنبيهات الصلاة'));
      await tester.pumpAndSettle();

      final sliders = find.byType(Slider);
      expect(sliders, findsAtLeastNWidgets(2));
      tester.widget<Slider>(sliders.at(0)).onChanged!(10.0);
      await tester.pumpAndSettle();

      expect(find.text('10 دقيقة بعد الأذان'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('T4.3 (Calendar Interaction & Scrolling): Navigate to Calendar, tap LiquidDraggableFab, add a custom task, verify list updates', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('التقويم'));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(CalendarScreen), const Offset(0, -30));
      await tester.pumpAndSettle();

      final glassContainerFinder = find.descendant(
        of: find.byType(FloatingAppBar),
        matching: find.byType(SolariumGlassContainer),
      );
      expect(tester.widget<SolariumGlassContainer>(glassContainerFinder).blur, equals(24.0));

      final fab = find.byType(LiquidDraggableFab);
      expect(fab, findsOneWidget);
      await tester.tap(fab);
      await tester.pumpAndSettle();

      final titleField = find.byType(TextField).first;
      await tester.enterText(titleField, 'مهمة تجريبية E2E');
      await tester.pumpAndSettle();

      final saveButton = find.text('حفظ المهمة في ميقاف');
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(find.text('مهمة تجريبية E2E'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('T4.4 (Continuous Theme & Blur performance): Cycle theme modes while repeatedly scrolling page up and down', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final toggleButton = find.byKey(const Key('theme_toggle_button'));

      for (int i = 0; i < 5; i++) {
        await tester.tap(toggleButton);
        await tester.pump();

        await tester.drag(find.byType(HomeScreen), const Offset(0, -150));
        await tester.pump();

        await tester.drag(find.byType(HomeScreen), const Offset(0, 150));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('T4.5 (Complete Settings Navigation & About Card): Toggle theme, scroll to Settings About card, verify Meeqaf v2.0.0 card, return to Dashboard', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('الإعدادات'));
      await tester.pumpAndSettle();

      final toggleButton = find.byKey(const Key('theme_toggle_button'));
      await tester.tap(toggleButton);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('تطبيق ميقاف (Meeqaf)'),
        300.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('تطبيق ميقاف (Meeqaf)'), findsOneWidget);
      expect(find.textContaining('الإصدار ${AppReleaseRegistry.currentVersion}'), findsOneWidget);

      await tester.tap(find.text('الرئيسية'));
      await tester.pumpAndSettle();

      expect(find.text('ميقاف • اليومي'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
