import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/data/app_settings.dart';
import 'package:last_seen_207/data/quiet_hours.dart';

import '../support/memory_store.dart';

void main() {
  test('a new player has quiet nights, and nobody may write then', () {
    const settings = AppSettings();
    expect(settings.quietHours, const QuietHours(start: 22, end: 8));
    expect(settings.quietHours.isOn, isTrue);
    expect(settings.nightCharacters, isEmpty);
    expect(settings.hasAnsweredPrompt, isFalse);
  });

  test('settings survive a restart', () async {
    final store = MemoryStore();
    final first = SettingsController(store);
    await first.load();
    first.change(
      const AppSettings(
        notifications: false,
        hasAnsweredPrompt: true,
        quietHours: QuietHours(isOn: false, start: 23, end: 6),
        nightCharacters: {'dev', 'anu'},
      ),
    );
    await Future<void>.delayed(Duration.zero);
    final second = SettingsController(store);
    await second.load();
    expect(second.value.toJson(), first.value.toJson());
    expect(second.value.nightCharacters, {'anu', 'dev'});
  });

  test('damaged settings fall back to the careful ones', () async {
    for (final text in [
      'not json',
      '{}',
      '{"notifications":true,"hasAnsweredPrompt":true,"quietHours":false,'
          '"quietStart":99,"quietEnd":8,"nightCharacters":["anu"]}',
    ]) {
      final store = MemoryStore();
      await store.write('settings', text);
      final controller = SettingsController(store);
      await controller.load();
      expect(controller.value.toJson(), const AppSettings().toJson());
    }
  });
}
