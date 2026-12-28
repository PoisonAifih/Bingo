import 'package:bingo_caller/settings/settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Settings', () {
    test('returns defaults when empty', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final Settings settings = await Settings.load();

      expect(settings.seconds, 0);
      expect(settings.languageCode, 'id');
    });

    test('round-trips seconds and languageCode', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final Settings settings = await Settings.load();

      await settings.setSeconds(12);
      await settings.setLanguageCode('en');

      final Settings reloaded = await Settings.load();
      expect(reloaded.seconds, 12);
      expect(reloaded.languageCode, 'en');
    });

    test('clamps seconds to 0..60 on write and read', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'timer_seconds': 120,
      });
      final Settings high = await Settings.load();
      expect(high.seconds, 60);

      await high.setSeconds(-5);
      expect(high.seconds, 0);

      await high.setSeconds(99);
      expect(high.seconds, 60);

      SharedPreferences.setMockInitialValues(<String, Object>{
        'timer_seconds': -10,
      });
      final Settings low = await Settings.load();
      expect(low.seconds, 0);
    });
  });
}
