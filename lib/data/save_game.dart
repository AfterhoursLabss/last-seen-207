import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/json_reader.dart';

/// Everything that is saved about one player. Immutable.
final class SaveGame {
  /// Creates a save.
  const SaveGame({
    required this.state,
    this.readCounts = const {},
    this.evidenceSeen = 0,
  });

  /// Reads a save. Throws a [DataFormatException] when it is damaged, or when
  /// it was made by a newer version of the app.
  factory SaveGame.fromJson(Object? value) {
    final json = JsonReader(value, 'save');
    final version = json.required<int>('saveVersion');
    if (version > currentVersion) {
      throw DataFormatException(
        'save version $version is newer than this app knows',
      );
    }
    final read = json.object('read');
    return SaveGame(
      state: GameState.fromJson(json.object('game')),
      readCounts: Map.unmodifiable({
        for (final key in read.keys) key: read.required<int>(key),
      }),
      evidenceSeen: json.optional<int>('evidenceSeen') ?? 0,
    );
  }

  /// The version written by this app. Raise it when the format changes, and
  /// keep reading the older ones.
  static const int currentVersion = 1;

  /// The story's own state.
  final GameState state;

  /// How many events the player has read in each thread.
  final Map<String, int> readCounts;

  /// How many clues the player has looked at on the Evidence Board.
  final int evidenceSeen;

  /// A copy with some values replaced.
  SaveGame copyWith({
    GameState? state,
    Map<String, int>? readCounts,
    int? evidenceSeen,
  }) => SaveGame(
    state: state ?? this.state,
    readCounts: readCounts == null
        ? this.readCounts
        : Map.unmodifiable(readCounts),
    evidenceSeen: evidenceSeen ?? this.evidenceSeen,
  );

  /// The save as JSON.
  Map<String, Object?> toJson() => {
    'saveVersion': currentVersion,
    'game': state.toJson(),
    'read': readCounts,
    'evidenceSeen': evidenceSeen,
  };
}
