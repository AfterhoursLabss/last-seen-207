import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/json_reader.dart';

/// A test on the game state, used by branches and by locked options.
sealed class Condition {
  const Condition();

  /// Reads a condition. It must have exactly one of the known keys.
  factory Condition.fromJson(JsonReader json) {
    const kinds = ['flag', 'evidence', 'trust', 'all', 'any', 'not'];
    final present = kinds.where(json.has).toList();
    if (present.length != 1) {
      throw DataFormatException(
        '${json.where} must have exactly one of ${kinds.join(', ')}',
      );
    }
    switch (present.single) {
      case 'flag':
        return FlagCondition(
          json.required<String>('flag'),
          equals: json.optional<Object>('equals') ?? true,
        );
      case 'evidence':
        return EvidenceCondition(json.required<String>('evidence'));
      case 'trust':
        final trust = json.object('trust');
        return TrustCondition(
          trust.required<String>('char'),
          min: trust.required<int>('min'),
        );
      case 'all':
        return AllCondition(json.objects('all', Condition.fromJson));
      case 'any':
        return AnyCondition(json.objects('any', Condition.fromJson));
      default:
        return NotCondition(Condition.fromJson(json.object('not')));
    }
  }

  /// Whether the condition is true in [state].
  bool isMet(GameState state);
}

/// True when a flag has a value. A flag that was never set counts as false.
final class FlagCondition extends Condition {
  /// Creates the condition.
  const FlagCondition(this.flag, {this.equals = true});

  /// The flag's name.
  final String flag;

  /// The value it must have.
  final Object equals;

  @override
  bool isMet(GameState state) => (state.flags[flag] ?? false) == equals;
}

/// True when the player has collected a piece of evidence.
final class EvidenceCondition extends Condition {
  /// Creates the condition.
  const EvidenceCondition(this.evidenceId);

  /// The evidence id.
  final String evidenceId;

  @override
  bool isMet(GameState state) => state.evidence.contains(evidenceId);
}

/// True when a character trusts the player at least this much.
final class TrustCondition extends Condition {
  /// Creates the condition.
  const TrustCondition(this.characterId, {required this.min});

  /// The character's id.
  final String characterId;

  /// The least trust needed. Trust starts at 0.
  final int min;

  @override
  bool isMet(GameState state) => state.trustOf(characterId) >= min;
}

/// True when every part is true.
final class AllCondition extends Condition {
  /// Creates the condition.
  const AllCondition(this.parts);

  /// The conditions that must all be true.
  final List<Condition> parts;

  @override
  bool isMet(GameState state) => parts.every((part) => part.isMet(state));
}

/// True when at least one part is true.
final class AnyCondition extends Condition {
  /// Creates the condition.
  const AnyCondition(this.parts);

  /// The conditions of which one must be true.
  final List<Condition> parts;

  @override
  bool isMet(GameState state) => parts.any((part) => part.isMet(state));
}

/// True when its part is false.
final class NotCondition extends Condition {
  /// Creates the condition.
  const NotCondition(this.part);

  /// The condition to turn around.
  final Condition part;

  @override
  bool isMet(GameState state) => !part.isMet(state);
}
