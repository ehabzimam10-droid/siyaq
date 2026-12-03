import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:siyaq/features/settings/providers/settings_provider.dart';
import 'package:siyaq/features/settings/screens/prayer_settings_screen.dart';
import 'helpers/test_helper.dart';

void main() {
  setUpAll(() async {
    await initTestLocale();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  group('Arabic Prayer Names E2E Tests', () {
    // ==========================================
    // Tier 1 - Feature Coverage
    // ==========================================

    testWidgets('T1.F4.1: Verify Prayer Settings Screen renders the prayer customization header', (WidgetTester tester) async {
      await tester.pumpWidget(createTestableWidget(const PrayerSettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('تخصيص فترات وبداية/نهاية كل صلاة:'), findsOneWidget);
    });

    testWidgets('T1.F4.2: Verify the Fajr prayer displays Arabic label "صلاة الفجر"', (WidgetTester tester) async {
      await tester.pumpWidget(createTestableWidget(const PrayerSettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('صلاة الفجر'), findsOneWidget);
    });

    testWidgets('T1.F4.3: Verify the Dhuhr prayer displays Arabic label "صلاة الظهر"', (WidgetTester tester) async {
      await tester.pumpWidget(createTestableWidget(const PrayerSettingsScreen()));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('صلاة الظهر'),
        200.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('صلاة الظهر'), findsOneWidget);
    });

    testWidgets('T1.F4.4: Verify the Asr prayer displays Arabic label "صلاة العصر"', (WidgetTester tester) async {
      await tester.pumpWidget(createTestableWidget(const PrayerSettingsScreen()));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('صلاة العصر'),
        200.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('صلاة العصر'), findsOneWidget);
    });

    testWidgets('T1.F4.5: Verify Maghrib and Isha prayers display Arabic labels "صلاة المغرب" and "صلاة العشاء"', (WidgetTester tester) async {
      await tester.pumpWidget(createTestableWidget(const PrayerSettingsScreen()));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('صلاة العشاء'),
        300.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('صلاة المغرب'), findsOneWidget);
      expect(find.text('صلاة العشاء'), findsOneWidget);
    });

    // ==========================================
    // Tier 2 - Boundary & Corner Cases
    // ==========================================

    testWidgets('T2.F4.1: Settings reset keeps prayer names displayed in Arabic', (WidgetTester tester) async {
      await tester.pumpWidget(createTestableWidget(const PrayerSettingsScreen()));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(PrayerSettingsScreen)),
      );
      await container.read(settingsProvider.notifier).resetSettings();
      await tester.pumpAndSettle();

      expect(find.text('صلاة الفجر'), findsOneWidget);
      expect(find.text('صلاة الظهر'), findsOneWidget);
    });

    testWidgets('T2.F4.2: Prayer start offset slider handles min (-20) and max (+40) limits correctly', (WidgetTester tester) async {
      await tester.pumpWidget(createTestableWidget(const PrayerSettingsScreen()));
      await tester.pumpAndSettle();

      final sliders = find.byType(Slider);
      expect(sliders, findsAtLeastNWidgets(2));

      final startSlider = tester.widget<Slider>(sliders.at(0));
      expect(startSlider.min, equals(-20));
      expect(startSlider.max, equals(40));

      startSlider.onChanged!(-20.0);
      await tester.pumpAndSettle();

      tester.widget<Slider>(sliders.at(0)).onChanged!(40.0);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('T2.F4.3: Prayer end offset slider clamps window duration safely across limits', (WidgetTester tester) async {
      await tester.pumpWidget(createTestableWidget(const PrayerSettingsScreen()));
      await tester.pumpAndSettle();

      final sliders = find.byType(Slider);
      expect(sliders, findsAtLeastNWidgets(2));

      final endSlider = tester.widget<Slider>(sliders.at(1));
      expect(endSlider.max, equals(60));

      endSlider.onChanged!(10.0);
      await tester.pumpAndSettle();

      tester.widget<Slider>(sliders.at(1)).onChanged!(60.0);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('T2.F4.4: Slider adjustments for all prayers update their state concurrently without layout constraints', (WidgetTester tester) async {
      await tester.pumpWidget(createTestableWidget(const PrayerSettingsScreen()));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('صلاة العشاء'),
        300.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      final sliders = find.byType(Slider);
      expect(sliders, findsNWidgets(10)); // 5 prayers * 2 sliders each

      for (int i = 0; i < 10; i++) {
        final slider = tester.widget<Slider>(sliders.at(i));
        final value = i % 2 == 0 ? 5.0 : 30.0;
        slider.onChanged!(value);
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('T2.F4.5: Scroll Prayer Settings Screen to ensure all 5 prayer configuration cards are reachable', (WidgetTester tester) async {
      await tester.pumpWidget(createTestableWidget(const PrayerSettingsScreen()));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('صلاة العشاء'),
        300.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('صلاة العشاء'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
