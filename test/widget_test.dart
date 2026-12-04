import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:siyaq/features/tours/app_release_registry.dart';
import 'package:siyaq/features/dashboard/providers/schedule_provider.dart';
import 'package:siyaq/main.dart';
import 'e2e/helpers/test_helper.dart';

void main() {
  setUpAll(() async {
    await initTestLocale();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'tour_onboarding_seen': true,
      'last_seen_app_version': AppReleaseRegistry.currentVersion,
    });
  });

  testWidgets('App smoke test - renders HomeScreen with title and bottom bar', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prayerServiceProvider.overrideWith((ref) => MockPrayerService()),
        ],
        child: const SiyaqApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ميقاف • اليومي'), findsOneWidget);
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
