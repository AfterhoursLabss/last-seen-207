import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/game_state.dart';

/// A test on the game: whether a line is shown, or a reply is open.
sealed class Rule {
  const Rule();

  /// Reads a rule. It must have exactly one of the known keys.
  factory Rule.fromJson(JsonReader json) {
    const kinds = ['flag', 'var', 'trust', 'clue', 'pass', 'all', 'any', 'not'];
    final present = kinds.where(json.has).toList();
    if (present.length != 1) {
      throw DataFormatException(
        '${json.where} must have exactly one of ${kinds.join(', ')}',
      );
    }
    return switch (present.single) {
      'flag' => FlagRule(json.required<String>('flag')),
      'var' => ValueRule(
        json.required<String>('var'),
        json.required<String>('is'),
      ),
      'trust' => TrustRule(
        json.required<String>('trust'),
        json.required<int>('min'),
      ),
      'clue' => ClueRule(json.required<String>('clue')),
      'pass' => const PassRule(),
      'all' => AllRule(json.objects('all', Rule.fromJson)),
      'any' => AnyRule(json.objects('any', Rule.fromJson)),
      _ => NotRule(Rule.fromJson(json.object('not'))),
    };
  }

  /// Whether the rule holds in [state].
  bool holds(GameState state);
}

/// Holds when something happened before.
final class FlagRule extends Rule {
  /// Creates the rule.
  const FlagRule(this.flag);

  /// The name of what happened.
  final String flag;

  @override
  bool holds(GameState state) => state.flags.contains(flag);
}

/// Holds when a value is the given one. Capitals do not matter.
final class ValueRule extends Rule {
  /// Creates the rule.
  const ValueRule(this.name, this.value);

  /// The name of the value.
  final String name;

  /// What it must be.
  final String value;

  @override
  bool holds(GameState state) =>
      (state.values[name] ?? '').toLowerCase() == value.toLowerCase();
}

/// Holds when somebody is at least this close to the player.
final class TrustRule extends Rule {
  /// Creates the rule.
  const TrustRule(this.person, this.min);

  /// The person or role.
  final String person;

  /// The least closeness needed. Everybody begins at 0.
  final int min;

  @override
  bool holds(GameState state) => (state.trust[person] ?? 0) >= min;
}

/// Holds when a clue hangs on the board.
final class ClueRule extends Rule {
  /// Creates the rule.
  const ClueRule(this.clue);

  /// The clue's id.
  final String clue;

  @override
  bool holds(GameState state) => state.clues.contains(clue);
}

/// Holds for players with the premium pass.
final class PassRule extends Rule {
  /// Creates the rule.
  const PassRule();

  @override
  bool holds(GameState state) => state.wallet.hasPass;
}

/// Holds when every part holds.
final class AllRule extends Rule {
  /// Creates the rule.
  const AllRule(this.parts);

  /// The parts.
  final List<Rule> parts;

  @override
  bool holds(GameState state) => parts.every((part) => part.holds(state));
}

/// Holds when at least one part holds.
final class AnyRule extends Rule {
  /// Creates the rule.
  const AnyRule(this.parts);

  /// The parts.
  final List<Rule> parts;

  @override
  bool holds(GameState state) => parts.any((part) => part.holds(state));
}

/// Holds when its part does not.
final class NotRule extends Rule {
  /// Creates the rule.
  const NotRule(this.part);

  /// The part that must not hold.
  final Rule part;

  @override
  bool holds(GameState state) => !part.holds(state);
}
