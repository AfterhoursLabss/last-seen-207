import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:last_seen_207/data/key_value_store.dart';
import 'package:last_seen_207/data/quiet_hours.dart';
import 'package:last_seen_207/engine/json_reader.dart';

/// What the player chose in the settings. It survives a reset of the story.
@immutable
final class AppSettings {
  /// Creates the settings. The defaults are those of a new player.
  const AppSettings({
    this.notifications = true,
    this.hasAnsweredPrompt = false,
    this.quietHours = const QuietHours(),
    this.nightCharacters = const {},
  });

  /// Reads settings from saved JSON.
  factory AppSettings.fromJson(Object? json) {
    final reader = JsonReader(json, 'settings');
    final start = reader.required<int>('quietStart');
    final end = reader.required<int>('quietEnd');
    if (start < 0 || start > 23 || end < 0 || end > 23) {
      throw const DataFormatException('settings: an hour is not on the clock');
    }
    return AppSettings(
      notifications: reader.required<bool>('notifications'),
      hasAnsweredPrompt: reader.required<bool>('hasAnsweredPrompt'),
      quietHours: QuietHours(
        isOn: reader.required<bool>('quietHours'),
        start: start,
        end: end,
      ),
      nightCharacters: reader.list<String>('nightCharacters').toSet(),
    );
  }

  /// Whether the player wants notifications at all.
  final bool notifications;

  /// Whether the player said yes or no when the app offered notifications.
  final bool hasAnsweredPrompt;

  /// When the phone stays silent.
  final QuietHours quietHours;

  /// Characters who may write during quiet hours. Nobody, unless the player
  /// picks them.
  final Set<String> nightCharacters;

  /// The same settings with some values changed.
  AppSettings copyWith({
    bool? notifications,
    bool? hasAnsweredPrompt,
    QuietHours? quietHours,
    Set<String>? nightCharacters,
  }) => AppSettings(
    notifications: notifications ?? this.notifications,
    hasAnsweredPrompt: hasAnsweredPrompt ?? this.hasAnsweredPrompt,
    quietHours: quietHours ?? this.quietHours,
    nightCharacters: nightCharacters ?? this.nightCharacters,
  );

  /// The settings as JSON.
  Map<String, Object?> toJson() => {
    'notifications': notifications,
    'hasAnsweredPrompt': hasAnsweredPrompt,
    'quietHours': quietHours.isOn,
    'quietStart': quietHours.start,
    'quietEnd': quietHours.end,
    'nightCharacters': nightCharacters.toList()..sort(),
  };
}

/// Holds the settings, and saves every change.
class SettingsController extends ValueNotifier<AppSettings> {
  /// Creates a controller that saves in [_store].
  SettingsController(this._store) : super(const AppSettings());

  static const String _key = 'settings';

  final KeyValueStore _store;

  /// Reads what was saved. Damaged settings are replaced by the defaults,
  /// which are the careful choice: silent at night.
  Future<void> load() async {
    final text = await _store.read(_key);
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
          .write(_key, jsonEncode(settings.toJson()))
          // The choice still counts until the app is closed.
          .catchError((Object _) {}),
    );
  }
}
