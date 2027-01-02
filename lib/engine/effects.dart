import 'package:last_seen_207/engine/json_reader.dart';

/// Changes to the game state, made by a `set` node or a chosen option.
final class Effects {
  /// Creates a set of changes.
  const Effects({
    this.flags = const {},
    this.trust = const {},
    this.gems = 0,
    this.evidence = const [],
  });

  /// Reads the effects from a story file.
  factory Effects.fromJson(JsonReader json) {
    final gems = json.optional<int>('gems') ?? 0;
    if (gems < 0) {
      throw DataFormatException('${json.where}.gems must not be negative');
    }
    final flags = json.has('flags') ? json.object('flags') : null;
    final trust = json.has('trust') ? json.object('trust') : null;
    return Effects(
      flags: Map.unmodifiable({
        for (final key in flags?.keys ?? const <String>[])
          key: flags!.required<Object>(key),
      }),
      trust: Map.unmodifiable({
        for (final key in trust?.keys ?? const <String>[])
          key: trust!.required<int>(key),
      }),
      gems: gems,
      evidence: json.list<String>('evidence'),
    );
  }

  /// No change at all.
  static const Effects none = Effects();

  /// Flags to set, by name.
  final Map<String, Object> flags;

  /// Trust to add, by character id. Can be negative.
  final Map<String, int> trust;

  /// Gems given to the player. Never negative: costs use `gemCost`.
  final int gems;

  /// Evidence to collect.
  final List<String> evidence;
}
