import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/game_state.dart';

/// The words in braces that change with the player: names, pronouns, places.
///
/// `{she}` is the love interest, and `{She}` the same at the start of a
/// sentence.
final class Words {
  /// Creates the words.
  const Words({required this.forms, required this.roles});

  /// Reads `words.json`.
  factory Words.fromJson(JsonReader json) {
    Map<String, WordForms> read(String key) =>
        json.mapOf(key, (_, word) => WordForms.fromJson(word));
    return Words(forms: read('words'), roles: read('roles'));
  }

  /// The words, by name.
  final Map<String, WordForms> forms;

  /// Roles that somebody plays, such as `li` for the love interest.
  final Map<String, WordForms> roles;

  static final RegExp _braces = RegExp(r'\{([a-zA-Z_]+)\}');

  /// Puts the right words into [text].
  String fill(String text, GameState state) {
    if (!text.contains('{')) return text;
    return text.replaceAllMapped(_braces, (match) {
      final name = match[1]!;
      final key = name.toLowerCase();
      final word = forms[key]?.of(state);
      if (word == null) return match[0]!;
      final isCapital = name != key;
      final filled = word.contains('{') ? fill(word, state) : word;
      return isCapital && filled.isNotEmpty
          ? filled[0].toUpperCase() + filled.substring(1)
          : filled;
    });
  }

  /// The person behind [id], which can be a role.
  String personOf(String id, GameState state) => roles[id]?.of(state) ?? id;
}

/// What a word becomes, by one of the player's values.
final class WordForms {
  /// Creates the forms.
  const WordForms(this.by, this.forms);

  /// Reads one word.
  factory WordForms.fromJson(JsonReader json) =>
      WordForms(json.required<String>('by'), {
        for (final key in json.keys)
          if (key != 'by') key: json.required<String>(key),
      });

  /// The value it depends on.
  final String by;

  /// The word for each value. Empty when the value itself is the word.
  final Map<String, String> forms;

  /// The word in [state]. Before the player has said anything about it, the
  /// first form counts.
  String? of(GameState state) {
    final value = state.values[by];
    if (forms.isEmpty) return value;
    return forms[value] ?? forms.values.first;
  }
}
