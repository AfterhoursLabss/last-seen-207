import 'package:last_seen_207/engine/json_reader.dart';

/// Something the player works out from the chat.
sealed class Puzzle {
  const Puzzle({
    required this.id,
    required this.title,
    required this.prompt,
    required this.hints,
    required this.hintCostGems,
    required this.skipAfterAttempts,
    required this.evidenceOnSolve,
  });

  /// Reads a puzzle from a story file.
  factory Puzzle.fromJson(String id, JsonReader json) {
    final title = json.required<String>('title');
    final prompt = json.required<String>('prompt');
    final hints = json.list<String>('hints');
    final hintCostGems = json.required<int>('hintCostGems');
    final skipAfterAttempts = json.required<int>('skipAfterAttempts');
    final evidenceOnSolve = json.list<String>('evidenceOnSolve');
    final type = json.required<String>('type');
    switch (type) {
      case 'code':
        return CodePuzzle(
          id: id,
          title: title,
          prompt: prompt,
          hints: hints,
          hintCostGems: hintCostGems,
          skipAfterAttempts: skipAfterAttempts,
          evidenceOnSolve: evidenceOnSolve,
          answers: json.list<String>('answers'),
          digits: json.optional<int>('digits'),
        );
      case 'order':
        return OrderPuzzle(
          id: id,
          title: title,
          prompt: prompt,
          hints: hints,
          hintCostGems: hintCostGems,
          skipAfterAttempts: skipAfterAttempts,
          evidenceOnSolve: evidenceOnSolve,
          items: json.objects('items', PuzzleItem.fromJson),
          correctOrder: json.list<String>('correctOrder'),
        );
      case 'choose':
        return ChoosePuzzle(
          id: id,
          title: title,
          prompt: prompt,
          hints: hints,
          hintCostGems: hintCostGems,
          skipAfterAttempts: skipAfterAttempts,
          evidenceOnSolve: evidenceOnSolve,
          options: json.objects('options', PuzzleItem.fromJson),
          correct: json.required<String>('correct'),
        );
      default:
        throw DataFormatException('${json.where}: unknown puzzle type "$type"');
    }
  }

  /// The puzzle's id, unique in its episode.
  final String id;

  /// Short name, shown as a heading.
  final String title;

  /// What the player has to do.
  final String prompt;

  /// Help, shown one at a time.
  final List<String> hints;

  /// What one hint costs. 0 means free.
  final int hintCostGems;

  /// Wrong tries before the player may skip.
  final int skipAfterAttempts;

  /// Clues the player gets for solving it.
  final List<String> evidenceOnSolve;

  /// Whether [answer] solves the puzzle.
  bool accepts(PuzzleAnswer answer);
}

/// The player types a code or a word.
final class CodePuzzle extends Puzzle {
  /// Creates the puzzle.
  const CodePuzzle({
    required super.id,
    required super.title,
    required super.prompt,
    required super.hints,
    required super.hintCostGems,
    required super.skipAfterAttempts,
    required super.evidenceOnSolve,
    required this.answers,
    this.digits,
  });

  /// Every answer that counts as right.
  final List<String> answers;

  /// How many characters the code has, when that is known to the player.
  final int? digits;

  /// Whether the code is made of digits only, so a number pad is enough.
  bool get isNumeric =>
      answers.every((answer) => RegExp(r'^[0-9\s]+$').hasMatch(answer));

  static String _normalise(String text) =>
      text.replaceAll(RegExp(r'\s+'), '').toLowerCase();

  @override
  bool accepts(PuzzleAnswer answer) =>
      answer is CodeAnswer &&
      answers.any((right) => _normalise(right) == _normalise(answer.text));
}

/// The player puts items in order.
final class OrderPuzzle extends Puzzle {
  /// Creates the puzzle.
  const OrderPuzzle({
    required super.id,
    required super.title,
    required super.prompt,
    required super.hints,
    required super.hintCostGems,
    required super.skipAfterAttempts,
    required super.evidenceOnSolve,
    required this.items,
    required this.correctOrder,
  });

  /// The items, in the order they are first shown.
  final List<PuzzleItem> items;

  /// The item ids in the right order.
  final List<String> correctOrder;

  @override
  bool accepts(PuzzleAnswer answer) {
    if (answer is! OrderAnswer) return false;
    if (answer.itemIds.length != correctOrder.length) return false;
    for (var i = 0; i < correctOrder.length; i++) {
      if (answer.itemIds[i] != correctOrder[i]) return false;
    }
    return true;
  }
}

/// The player picks the one right answer.
final class ChoosePuzzle extends Puzzle {
  /// Creates the puzzle.
  const ChoosePuzzle({
    required super.id,
    required super.title,
    required super.prompt,
    required super.hints,
    required super.hintCostGems,
    required super.skipAfterAttempts,
    required super.evidenceOnSolve,
    required this.options,
    required this.correct,
  });

  /// The answers to pick from.
  final List<PuzzleItem> options;

  /// The id of the right one.
  final String correct;

  @override
  bool accepts(PuzzleAnswer answer) =>
      answer is ChooseAnswer && answer.optionId == correct;
}

/// One thing to order or to pick.
final class PuzzleItem {
  /// Creates the item.
  const PuzzleItem({required this.id, required this.text});

  /// Reads an item from a story file.
  factory PuzzleItem.fromJson(JsonReader json) => PuzzleItem(
    id: json.required<String>('id'),
    text: json.required<String>('text'),
  );

  /// The item's id, unique in its puzzle.
  final String id;

  /// What the player reads.
  final String text;
}

/// What the player submitted.
sealed class PuzzleAnswer {
  const PuzzleAnswer();
}

/// An answer to a [CodePuzzle].
final class CodeAnswer extends PuzzleAnswer {
  /// Creates the answer.
  const CodeAnswer(this.text);

  /// The code as typed.
  final String text;
}

/// An answer to an [OrderPuzzle].
final class OrderAnswer extends PuzzleAnswer {
  /// Creates the answer.
  const OrderAnswer(this.itemIds);

  /// The item ids, first to last.
  final List<String> itemIds;
}

/// An answer to a [ChoosePuzzle].
final class ChooseAnswer extends PuzzleAnswer {
  /// Creates the answer.
  const ChooseAnswer(this.optionId);

  /// The picked option's id.
  final String optionId;
}
