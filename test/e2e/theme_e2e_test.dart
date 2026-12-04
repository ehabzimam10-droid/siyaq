import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siyaq/features/tours/app_release_registry.dart';
import 'package:siyaq/core/theme/colors.dart';
import 'package:siyaq/features/dashboard/providers/schedule_provider.dart';
import 'package:siyaq/features/home/screens/home_screen.dart';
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

  group('Theme Mode Toggle E2E Tests', () {
    // ==========================================
    // Tier 1 - Feature Coverage
    // ==========================================

    testWidgets('T1.F2.1: Verify default system theme starts correctly in MaterialApp', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final materialAppFinder = find.byType(MaterialApp);
      expect(materialAppFinder, findsOneWidget);

      final materialApp = tester.widget<MaterialApp>(materialAppFinder);
      expect(materialApp.themeMode, equals(ThemeMode.system));
      expect(tester.takeException(), isNull);
    });

    testWidgets('T1.F2.2: Changing theme from Light platform to Dark applies dark brightness theme colors', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Default platform brightness in flutter_test is light -> first tap switches to dark.
      final toggleButton = find.byKey(const Key('theme_toggle_button'));
      expect(toggleButton, findsOneWidget);
      await tester.tap(toggleButton);
      await tester.pumpAndSettle();

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, equals(ThemeMode.dark));

      final BuildContext context = tester.element(find.byType(HomeScreen));
      expect(Theme.of(context).brightness, equals(Brightness.dark));
      expect(tester.takeException(), isNull);
    });

    testWidgets('T1.F2.3: Toggling back from Dark applies Light brightness cleanly without errors', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final toggleButton = find.byKey(const Key('theme_toggle_button'));
      expect(toggleButton, findsOneWidget);

      // System(light) -> Dark -> Light
      await tester.tap(toggleButton);
      await tester.pumpAndSettle();
      await tester.tap(toggleButton);
      await tester.pumpAndSettle();

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, equals(ThemeMode.light));

      final BuildContext context = tester.element(find.byType(HomeScreen));
      expect(Theme.of(context).brightness, equals(Brightness.light));
      expect(tester.takeException(), isNull);
    });

    testWidgets('T1.F2.4: Verify the presence of a theme toggle button in the appBar/actions', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final toggleButton = find.byKey(const Key('theme_toggle_button'));
      expect(toggleButton, findsOneWidget);
    });

    testWidgets('T1.F2.5: Tapping the theme toggle button switches cleanly between Light and Dark modes', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final toggleButton = find.byKey(const Key('theme_toggle_button'));

      // System(light) -> Dark
      await tester.tap(toggleButton);
      await tester.pumpAndSettle();
      expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, equals(ThemeMode.dark));

      // Dark -> Light
      await tester.tap(toggleButton);
      await tester.pumpAndSettle();
      expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, equals(ThemeMode.light));

      // Light -> Dark
      await tester.tap(toggleButton);
      await tester.pumpAndSettle();
      expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, equals(ThemeMode.dark));
    });

    // ==========================================
    // Tier 2 - Boundary & Corner Cases
    // ==========================================

    testWidgets('T2.F2.1: Theme state is persisted in SharedPreferences and loaded correctly on subsequent app boots', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({
        'tour_onboarding_seen': true,
        'last_seen_app_version': AppReleaseRegistry.currentVersion,
        'setting_theme_mode': 'dark',
      });

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, equals(ThemeMode.dark));
    });

    testWidgets('T2.F2.2: Fast consecutive taps on the theme toggle button do not cause race conditions or state desyncs', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final toggleButton = find.byKey(const Key('theme_toggle_button'));

      // 5 taps starting from System(light):
      // 1: Dark, 2: Light, 3: Dark, 4: Light, 5: Dark
      for (int i = 0; i < 5; i++) {
        await tester.tap(toggleButton);
        await tester.pump();
      }
      await tester.pumpAndSettle();

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, equals(ThemeMode.dark));
      expect(tester.takeException(), isNull);
    });

    testWidgets('T2.F2.3: React to system brightness changes in real-time when ThemeMode is set to system', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, equals(ThemeMode.system));

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();

      final BuildContext context = tester.element(find.byType(HomeScreen));
      expect(Theme.of(context).brightness, equals(Brightness.dark));

      tester.platformDispatcher.clearPlatformBrightnessTestValue();
    });

    testWidgets('T2.F2.4: Ensure theme colors retain Light and Dark palette styling without frame exceptions', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final toggleButton = find.byKey(const Key('theme_toggle_button'));

      // Switch to Dark and check background color
      await tester.tap(toggleButton);
      await tester.pumpAndSettle();

      final BuildContext darkContext = tester.element(find.byType(HomeScreen));
      expect(Theme.of(darkContext).scaffoldBackgroundColor, equals(SiyaqColors.darkBg));

      // Switch to Light and check background color
      await tester.tap(toggleButton);
      await tester.pumpAndSettle();

      final BuildContext lightContext = tester.element(find.byType(HomeScreen));
      expect(Theme.of(lightContext).scaffoldBackgroundColor, equals(SiyaqColors.lightBg));
      expect(tester.takeException(), isNull);
    });

    testWidgets('T2.F2.5: Reset settings command restores ThemeMode back to default (system)', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      final toggleButton = find.byKey(const Key('theme_toggle_button'));
      await tester.tap(toggleButton); // Dark
      await tester.pumpAndSettle();
      expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, equals(ThemeMode.dark));

      // Navigate to Settings
      await tester.tap(find.text('الإعدادات'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('إدارة الإعدادات العامة'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('إعادة ضبط الإعدادات'),
        300.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('إعادة ضبط الإعدادات'));
      await tester.pumpAndSettle();

      // Confirm reset dialog
      await tester.tap(find.widgetWithText(ElevatedButton, 'إعادة ضبط'));
      await tester.pumpAndSettle();
      // Let SiyaqToast auto-dismiss timer finish cleanly
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, equals(ThemeMode.system));
      expect(tester.takeException(), isNull);
    });
  });
}
