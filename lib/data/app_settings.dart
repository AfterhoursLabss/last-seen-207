import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:last_seen_207/data/key_value_store.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/tempo.dart';

/// Light or dark.
enum ThemeChoice {
  /// As the phone.
  phone,

  /// Always light.
  light,

  /// Always dark.
  dark,
}

/// When the phone may say that somebody is waiting.
enum Reminder {
  /// Never.
  off,

  /// In the evening.
  evening,

  /// At 2:07 in the night.
  night,
}

/// What the player chose in the settings. It survives a new game.
@immutable
final class AppSettings {
  /// Creates the settings. The defaults are those of a new player.
  const AppSettings({
    this.hasReadNote = false,
    this.theme = ThemeChoice.phone,
    this.darkAtNight = true,
    this.speed = TextSpeed.normal,
    this.showWords = false,
    this.sounds = true,
    this.vibration = true,
    this.reminder = Reminder.off,
  });

  /// Reads settings from saved JSON.
  factory AppSettings.fromJson(Object? json) {
    final reader = JsonReader(json, 'settings');
    T choice<T extends Enum>(String key, List<T> values) {
      final name = reader.required<String>(key);
      return values.firstWhere(
        (value) => value.name == name,
        orElse: () =>
            throw DataFormatException('settings: "$name" is not a $key'),
      );
    }

    return AppSettings(
      hasReadNote: reader.required<bool>('hasReadNote'),
      theme: choice('theme', ThemeChoice.values),
      darkAtNight: reader.required<bool>('darkAtNight'),
      speed: choice('speed', TextSpeed.values),
      showWords: reader.required<bool>('showWords'),
      sounds: reader.required<bool>('sounds'),
      vibration: reader.required<bool>('vibration'),
      reminder: choice('reminder', Reminder.values),
    );
  }

  /// Whether the player has seen the note about what the story is about.
  final bool hasReadNote;

  /// Light or dark.
  final ThemeChoice theme;

  /// Whether the app turns dark at 2:07, in the light theme too.
  final bool darkAtNight;

  /// How fast people type.
  final TextSpeed speed;

  /// Whether the words of a voice note are always written under it.
  final bool showWords;

  /// Whether messages make a sound. Calls and voice notes always do.
  final bool sounds;

  /// Whether the phone may vibrate.
  final bool vibration;

  /// When the phone may say that somebody is waiting.
  final Reminder reminder;

  /// The same settings with some values changed.
  AppSettings copyWith({
    bool? hasReadNote,
    ThemeChoice? theme,
    bool? darkAtNight,
    TextSpeed? speed,
    bool? showWords,
    bool? sounds,
    bool? vibration,
    Reminder? reminder,
  }) => AppSettings(
    hasReadNote: hasReadNote ?? this.hasReadNote,
    theme: theme ?? this.theme,
    darkAtNight: darkAtNight ?? this.darkAtNight,
    speed: speed ?? this.speed,
    showWords: showWords ?? this.showWords,
    sounds: sounds ?? this.sounds,
    vibration: vibration ?? this.vibration,
    reminder: reminder ?? this.reminder,
  );

  /// The settings as JSON.
  Map<String, Object?> toJson() => {
    'hasReadNote': hasReadNote,
    'theme': theme.name,
    'darkAtNight': darkAtNight,
    'speed': speed.name,
    'showWords': showWords,
    'sounds': sounds,
    'vibration': vibration,
    'reminder': reminder.name,
  };
}

/// Holds the settings, and saves every change.
class SettingsController extends ValueNotifier<AppSettings> {
  /// Creates a controller that saves in [_store].
  SettingsController(this._store) : super(const AppSettings());

  /// The key in the store.
  static const String key = 'choices';

  final KeyValueStore _store;

  /// Reads what was saved. Damaged settings are replaced by the defaults.
  Future<void> load() async {
    final text = await _store.read(key);
    if (text == null) return;
    try {
      value = AppSettings.fromJson(jsonDecode(text));
    } on Exception {
      value = const AppSettings();
    }
  }

  /// Changes the settings.
  void change(AppSettings settings) {
    value = settings;
    unawaited(
      _store
          .write(key, jsonEncode(settings.toJson()))
          // The choice still counts until the app is closed.
          .catchError((Object _) {}),
    );
  }
}
