import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/data/app_settings.dart';
import 'package:last_seen_207/data/media_library.dart';
import 'package:last_seen_207/engine/tempo.dart';

import '../support/memory_store.dart';

void main() {
  test('what the player chose is there after a restart', () async {
    final store = MemoryStore();
    final first = SettingsController(store);
    first.change(
      const AppSettings().copyWith(
        hasReadNote: true,
        theme: ThemeChoice.light,
        darkAtNight: false,
        speed: TextSpeed.calm,
        showWords: true,
        sounds: false,
        vibration: false,
        reminder: Reminder.night,
      ),
    );
    await Future<void>.delayed(Duration.zero);

    final second = SettingsController(store);
    await second.load();
    expect(second.value.toJson(), first.value.toJson());
    expect(second.value.theme, ThemeChoice.light);
    expect(second.value.reminder, Reminder.night);
  });

  test('damaged settings are replaced by the defaults', () async {
    final store = MemoryStore();
    store.values[SettingsController.key] = '{"theme": "pink"}';
    final settings = SettingsController(store);
    await settings.load();
    expect(settings.value.toJson(), const AppSettings().toJson());
    expect(settings.value.reminder, Reminder.off);
  });

  test('a recording knows how loud it is at any moment', () {
    const recording = Recording(
      asset: 'a.m4a',
      length: Duration(milliseconds: 300),
      wave: [0.1, 0.9, 0.4],
    );
    expect(recording.loudnessAt(const Duration(milliseconds: 150)), 0.9);
    expect(recording.loudnessAt(const Duration(seconds: 9)), 0);
    expect(const MediaLibrary().recording('x', null), isNull);
  });
}
