import 'dart:convert';

import 'package:last_seen_207/data/key_value_store.dart';
import 'package:last_seen_207/data/save_game.dart';
import 'package:last_seen_207/engine/json_reader.dart';

/// Loads and writes the save game.
class SaveStore {
  /// Creates a store on top of [_store].
  SaveStore(this._store);

  /// The key the save is kept under.
  static const String key = 'save';

  final KeyValueStore _store;

  SaveGame? _next;
  Future<void>? _writing;

  /// The save, or null when there is none.
  ///
  /// Throws a [DataFormatException] when there is one that cannot be read. It
  /// stays where it is, so nothing is lost unless the player decides so.
  Future<SaveGame?> load() async {
    final text = await _store.read(key);
    if (text == null) return null;
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      throw const DataFormatException('the save is not valid JSON');
    }
    return SaveGame.fromJson(json);
  }

  /// Writes [save]. Writes never overtake each other, and when several wait in
  /// line only the newest is written.
  Future<void> write(SaveGame save) {
    _next = save;
    return _writing ??= _writeAll();
  }

  /// Deletes the save, after any write that is still running.
  Future<void> clear() async {
    _next = null;
    await _writing;
    await _store.remove(key);
  }

  Future<void> _writeAll() async {
    // Never finish before the caller has stored this future in [_writing], or
    // a write that fails at once would block every later one.
    await null;
    try {
      while (_next != null) {
        final save = _next!;
        _next = null;
        await _store.write(key, jsonEncode(save.toJson()));
      }
    } finally {
      _writing = null;
    }
  }
}
