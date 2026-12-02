import 'package:flutter_test/flutter_test.dart';
import 'package:siyaq/core/services/app_update_service.dart';

void main() {
  group('AppUpdateInfo cumulative changelog', () {
    final fullJson = <String, dynamic>{
      'version': '1.0.3',
      'build_number': 4,
      'apk_url': 'https://example.com/app.apk',
      'release_notes': 'Latest fallback note',
      'force_update': false,
      'changelog': [
        {'version': '1.0.1', 'build_number': 2, 'notes': 'Note v1.0.1'},
        {'version': '1.0.3', 'build_number': 4, 'notes': 'Note v1.0.3'},
        {'version': '1.0.0', 'build_number': 1, 'notes': 'Note v1.0.0'},
        {'version': '1.0.2', 'build_number': 3, 'notes': 'Note v1.0.2'},
      ],
    };

    test('returns empty list when user is already on latest build', () {
      final info = AppUpdateInfo.fromJson(fullJson);
      expect(info.missedReleases(4), isEmpty);
    });

    test('returns only 1 release when user missed 1 build', () {
      final info = AppUpdateInfo.fromJson(fullJson);
      final missed = info.missedReleases(3);
      expect(missed.length, 1);
      expect(missed.first.version, '1.0.3');
      expect(missed.first.buildNumber, 4);
    });

    test('returns all missed releases sorted newest first', () {
      final info = AppUpdateInfo.fromJson(fullJson);
      final missed = info.missedReleases(1);
      expect(missed.map((e) => e.version).toList(), ['1.0.3', '1.0.2', '1.0.1']);
      expect(missed.map((e) => e.buildNumber).toList(), [4, 3, 2]);
    });

    test('handles legacy version.json without changelog key', () {
      final legacy = AppUpdateInfo.fromJson({
        'version': '1.0.1',
        'build_number': 2,
        'apk_url': 'https://example.com/app.apk',
        'release_notes': 'Legacy note',
        'force_update': false,
      });
      expect(legacy.changelog, isEmpty);
      expect(legacy.missedReleases(1), isEmpty);
      expect(legacy.releaseNotes, 'Legacy note');
    });
  });
}
