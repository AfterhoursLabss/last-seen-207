import 'package:shared_preferences/shared_preferences.dart';

/// Small pieces of text kept on the phone.
abstract interface class KeyValueStore {
  /// The text saved under [key], or null.
  Future<String?> read(String key);

  /// Saves [value] under [key]. Done when it is on the disk.
  Future<void> write(String key, String value);

  /// Forgets [key].
  Future<void> remove(String key);
}

/// Keeps text in the phone's preferences.
final class PreferencesStore implements KeyValueStore {
  /// Creates the store.
  PreferencesStore();

  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  @override
  Future<String?> read(String key) => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) =>
      _preferences.setString(key, value);

  @override
  Future<void> remove(String key) => _preferences.remove(key);
}
