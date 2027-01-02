import 'package:last_seen_207/data/key_value_store.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/game_state.dart';

/// Keeps the game on the phone: one text for the whole, and one for each day.
/// A new message only writes the day it belongs to.
final class GameStore {
  /// Creates a store on top of [_store].
  GameStore(this._store);

  /// The key of everything that is not about one day.
  static const String frameKey = 'game';

  /// The key of a day.
  static String dayKey(String day) => 'game_$day';

  final KeyValueStore _store;

  /// The days as they are on the disk.
  Map<String, DayLog> _written = const {};
  GameState? _next;
  Future<void>? _writing;

  /// The saved game. Null when there is none, or when it comes from a version
  /// whose story does not exist any more.
  ///
  /// Throws a [DataFormatException] when it cannot be read. It stays where it
  /// is, so nothing is lost unless the player decides so.
  Future<GameState?> load() async {
    final frame = await _store.read(frameKey);
    if (frame == null) return null;
    final days = <String, String?>{};
    for (final day in _daysIn(frame)) {
      days[day] = await _store.read(dayKey(day));
    }
    final state = SavedGame.decode(frame, (day) => days[day]);
    if (state != null) _written = state.logs;
    return state;
  }

  /// Keeps [state]. Writes never overtake each other, and when several wait in
  /// line only the newest is written.
  Future<void> save(GameState state) {
    _next = state;
    return _writing ??= _writeAll();
  }

  /// Deletes the game, after any write that is still running.
  Future<void> clear() async {
    _next = null;
    await _writing;
    final frame = await _store.read(frameKey);
    await _store.remove(frameKey);
    for (final day in {
      ..._written.keys,
      if (frame != null) ..._daysIn(frame),
    }) {
      await _store.remove(dayKey(day));
    }
    _written = const {};
  }

  Iterable<String> _daysIn(String frame) {
    try {
      return SavedGame.daysIn(frame);
    } on DataFormatException {
      return const [];
    }
  }

  Future<void> _writeAll() async {
    // Never finish before the caller has stored this future in [_writing], or
    // a write that fails at once would block every later one.
    await null;
    try {
      while (_next != null) {
        final state = _next!;
        _next = null;
        // The days first: a frame never names a day that is not there.
        for (final MapEntry(key: day, value: log) in state.logs.entries) {
          if (identical(_written[day], log)) continue;
          await _store.write(dayKey(day), SavedGame.encodeDay(log));
        }
        await _store.write(frameKey, SavedGame.encodeFrame(state));
        for (final day in _written.keys) {
          if (!state.logs.containsKey(day)) await _store.remove(dayKey(day));
        }
        _written = state.logs;
      }
    } finally {
      _writing = null;
    }
  }
}
