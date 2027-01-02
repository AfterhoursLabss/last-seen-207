import 'package:last_seen_207/engine/json_reader.dart';

/// What a line or a reply changes.
final class Effects {
  /// Creates the effects.
  const Effects({
    this.flags = const {},
    this.values = const {},
    this.trust = const {},
    this.clues = const [],
    this.gems = 0,
  });

  /// Reads the `effects` of a node or an option.
  factory Effects.fromJson(JsonReader json) => Effects(
    flags: {
      if (json.has('flags'))
        for (final name in json.object('flags').keys)
          name: json.object('flags').required<bool>(name),
    },
    values: {
      if (json.has('vars'))
        for (final name in json.object('vars').keys)
          name: json.object('vars').required<String>(name),
    },
    trust: {
      if (json.has('trust'))
        for (final name in json.object('trust').keys)
          name: json.object('trust').required<int>(name),
    },
    clues: json.list<String>('clues'),
    gems: json.optional<int>('gems') ?? 0,
  );

  /// Nothing changes.
  static const Effects none = Effects();

  /// Things that are now true, or no longer true.
  final Map<String, bool> flags;

  /// Values that are set, such as the city.
  final Map<String, String> values;

  /// By how much somebody comes closer, or moves away.
  final Map<String, int> trust;

  /// Clues that go on the board.
  final List<String> clues;

  /// Gems the player gets.
  final int gems;
}
