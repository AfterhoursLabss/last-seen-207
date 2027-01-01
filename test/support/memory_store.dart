import 'package:last_seen_207/data/key_value_store.dart';

/// Keeps text in memory. Writing can be made slow.
class MemoryStore implements KeyValueStore {
  /// What is stored.
  final Map<String, String> values = {};

  /// Every value written, in order.
  final List<String> writes = [];

  /// How long a write takes.
  Duration writeDelay = Duration.zero;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    if (writeDelay > Duration.zero) await Future<void>.delayed(writeDelay);
    values[key] = value;
    writes.add(value);
  }

  @override
  Future<void> remove(String key) async => values.remove(key);
}
