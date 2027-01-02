import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/morse.dart';

/// Whether an attempt was right, and what to say about it.
final class Verdict {
  /// Creates a verdict.
  const Verdict({required this.isRight, this.text});

  /// The attempt solves the puzzle.
  static const Verdict right = Verdict(isRight: true);

  /// The attempt does not solve the puzzle, and there is nothing to add.
  static const Verdict wrong = Verdict(isRight: false);

  /// Whether the puzzle is solved.
  final bool isRight;

  /// What the story says about this attempt, if it says something.
  final String? text;
}

/// One thing to choose, mark or put in order.
final class PuzzleItem {
  /// Creates an item.
  const PuzzleItem({required this.text, this.isRight = false, this.why});

  /// Reads an item.
  factory PuzzleItem.fromJson(JsonReader json) => PuzzleItem(
    text: json.required<String>('text'),
    isRight: json.optional<bool>('right') ?? false,
    why: json.optional<String>('why'),
  );

  /// What stands on it.
  final String text;

  /// Whether it is one of the right ones.
  final bool isRight;

  /// Why it is right or wrong.
  final String? why;
}

/// Two cards that belong together.
final class CardLink {
  /// Creates a link.
  const CardLink({required this.a, required this.b, required this.text});

  /// Reads a link.
  factory CardLink.fromJson(JsonReader json) => CardLink(
    a: json.required<String>('a'),
    b: json.required<String>('b'),
    text: json.required<String>('text'),
  );

  /// One clue.
  final String a;

  /// The other clue.
  final String b;

  /// What one understands when both are tied together.
  final String text;

  /// Whether this link ties [one] and [other], in any order.
  bool ties(String one, String other) =>
      (a == one && b == other) || (a == other && b == one);
}

/// A place in a picture.
final class Spot {
  /// Creates a spot.
  const Spot({
    required this.x,
    required this.y,
    required this.radius,
    required this.name,
    required this.text,
  });

  /// Reads a spot.
  factory Spot.fromJson(JsonReader json) => Spot(
    x: json.required<num>('x').toDouble(),
    y: json.required<num>('y').toDouble(),
    radius: json.required<num>('r').toDouble(),
    name: json.required<String>('name'),
    text: json.required<String>('text'),
  );

  /// How far from the left, from 0 to 1.
  final double x;

  /// How far from the top, from 0 to 1.
  final double y;

  /// How far a finger may be away, as a part of the picture's width.
  final double radius;

  /// What is there.
  final String name;

  /// What one sees there.
  final String text;
}

/// An answer that is wrong in an interesting way.
final class NearMiss {
  /// Creates a near miss.
  const NearMiss(this.answer, this.text);

  /// Reads a near miss.
  factory NearMiss.fromJson(JsonReader json) =>
      NearMiss(json.required<String>('answer'), json.required<String>('text'));

  /// The wrong answer.
  final String answer;

  /// What the story says about it.
  final String text;
}

/// What every puzzle has.
final class PuzzleText {
  /// Creates the texts.
  const PuzzleText({
    required this.title,
    required this.ask,
    required this.done,
    this.hints = const [],
    this.reward = 1,
    this.tries = 3,
    this.show,
    this.sound,
    this.picture,
  });

  /// Reads the texts of a puzzle.
  factory PuzzleText.fromJson(JsonReader json) => PuzzleText(
    title: json.required<String>('title'),
    ask: json.required<String>('ask'),
    done: json.required<String>('done'),
    hints: json.list<String>('hints'),
    reward: json.optional<int>('reward') ?? 1,
    tries: json.optional<int>('tries') ?? 3,
    show: json.optional<String>('show'),
    sound: json.optional<String>('sound'),
    picture: json.optional<String>('picture'),
  );

  /// The name of the puzzle.
  final String title;

  /// The question.
  final String ask;

  /// What one knows afterwards.
  final String done;

  /// Help, one step at a time.
  final List<String> hints;

  /// Gems for solving it.
  final int reward;

  /// After how many wrong attempts the answer can be shown.
  final int tries;

  /// Something to read: a message in Morse, a description of a sound.
  final String? show;

  /// A sound to listen to.
  final String? sound;

  /// A picture to look at.
  final String? picture;
}

/// Something the player has to work out before the story goes on.
sealed class Puzzle {
  const Puzzle(this.text);

  /// Reads the `puzzle` of a node.
  factory Puzzle.fromJson(JsonReader json) {
    final text = PuzzleText.fromJson(json);
    final items = json.objects('items', PuzzleItem.fromJson);
    return switch (json.required<String>('kind')) {
      'code' => CodePuzzle(
        text,
        answer: json.required<String>('answer'),
        nearMisses: json.objects('wrong', NearMiss.fromJson),
      ),
      'word' => WordPuzzle(
        text,
        answer: json.required<String>('answer'),
        letters: json.required<String>('letters'),
      ),
      'morse' => MorsePuzzle(
        text,
        answer: json.required<String>('answer'),
        letters: json.required<String>('letters'),
      ),
      'order' => OrderPuzzle(text, items: items),
      'choose' => ChoosePuzzle(text, items: items),
      'mark' => MarkPuzzle(text, items: items),
      'connect' => ConnectPuzzle(
        text,
        cards: json.list<String>('cards'),
        links: json.objects('links', CardLink.fromJson),
      ),
      'spot' => SpotPuzzle(text, spots: json.objects('spots', Spot.fromJson)),
      'tiles' => TilesPuzzle(text, size: json.required<int>('size')),
      'tune' => TunePuzzle(
        text,
        answer: num.parse(json.required<String>('answer')).toDouble(),
        min: json.required<num>('min').toDouble(),
        max: json.required<num>('max').toDouble(),
        near: json.required<num>('near').toDouble(),
        unit: json.required<String>('unit'),
      ),
      'pattern' => PatternPuzzle(
        text,
        answer: [
          for (final field in json.required<String>('answer').split('-'))
            int.parse(field),
        ],
      ),
      final kind => throw DataFormatException(
        '${json.where}.kind: "$kind" is not known',
      ),
    };
  }

  /// The texts and the rules that every puzzle has.
  final PuzzleText text;
}

/// A number lock.
final class CodePuzzle extends Puzzle {
  /// Creates the puzzle.
  const CodePuzzle(
    super.text, {
    required this.answer,
    this.nearMisses = const [],
  });

  /// The digits that open it.
  final String answer;

  /// Wrong answers that the story has something to say about.
  final List<NearMiss> nearMisses;

  /// Tries [digits].
  Verdict check(String digits) {
    if (digits == answer) return Verdict.right;
    for (final miss in nearMisses) {
      if (miss.answer == digits) {
        return Verdict(isRight: false, text: miss.text);
      }
    }
    return Verdict.wrong;
  }
}

/// A word that has to be put together from letters.
final class WordPuzzle extends Puzzle {
  /// Creates the puzzle.
  const WordPuzzle(super.text, {required this.answer, required this.letters});

  /// The word or words, in capitals.
  final String answer;

  /// The letters to choose from.
  final String letters;

  /// Tries [word]. Spaces do not count.
  Verdict check(String word) =>
      _bare(word) == _bare(answer) ? Verdict.right : Verdict.wrong;
}

/// A message in Morse.
final class MorsePuzzle extends Puzzle {
  /// Creates the puzzle.
  const MorsePuzzle(super.text, {required this.answer, required this.letters});

  /// What was sent, in capitals.
  final String answer;

  /// The letters to choose from.
  final String letters;

  /// The signs of each letter that was sent.
  List<String> get signs => morseOf(answer);

  /// Tries [word].
  Verdict check(String word) =>
      _bare(word) == _bare(answer) ? Verdict.right : Verdict.wrong;
}

String _bare(String word) => word.toUpperCase().replaceAll(' ', '');

/// Things that happened one after the other.
final class OrderPuzzle extends Puzzle {
  /// Creates the puzzle.
  const OrderPuzzle(super.text, {required this.items});

  /// The items, in the right order.
  final List<PuzzleItem> items;

  /// How many of [order] stand in the right place. [order] holds the numbers of
  /// the items, as the player has put them.
  int rightPlaces(List<int> order) {
    var count = 0;
    for (final (place, item) in order.indexed) {
      if (place == item) count++;
    }
    return count;
  }

  /// Tries [order].
  Verdict check(List<int> order) =>
      order.length == items.length && rightPlaces(order) == items.length
      ? Verdict.right
      : Verdict.wrong;
}

/// A question with one right answer.
final class ChoosePuzzle extends Puzzle {
  /// Creates the puzzle.
  const ChoosePuzzle(super.text, {required this.items});

  /// The answers.
  final List<PuzzleItem> items;

  /// Tries the answer at [index].
  Verdict check(int index) =>
      Verdict(isRight: items[index].isRight, text: items[index].why);
}

/// A list in which some things are right and the others are not.
final class MarkPuzzle extends Puzzle {
  /// Creates the puzzle.
  const MarkPuzzle(super.text, {required this.items});

  /// The things to mark or to leave.
  final List<PuzzleItem> items;

  /// How many are right.
  int get rightCount => items.where((item) => item.isRight).length;

  /// Tries the marks.
  Verdict check(Set<int> marked) {
    final right = {
      for (final (index, item) in items.indexed)
        if (item.isRight) index,
    };
    return marked.length == right.length && marked.containsAll(right)
        ? Verdict.right
        : Verdict.wrong;
  }
}

/// Clues on the board that have to be tied together.
final class ConnectPuzzle extends Puzzle {
  /// Creates the puzzle.
  const ConnectPuzzle(super.text, {required this.cards, required this.links});

  /// The clues on the board.
  final List<String> cards;

  /// The pairs that belong together.
  final List<CardLink> links;

  /// The link between two cards, or null when they have nothing to do with each
  /// other.
  CardLink? linkOf(String one, String other) {
    for (final link in links) {
      if (link.ties(one, other)) return link;
    }
    return null;
  }
}

/// Places that have to be found in a picture.
final class SpotPuzzle extends Puzzle {
  /// Creates the puzzle.
  const SpotPuzzle(super.text, {required this.spots});

  /// The places.
  final List<Spot> spots;

  /// The spot at a point, from 0 to 1. [height] is the picture's height as a
  /// part of its width, so that a circle stays round.
  int? spotAt(double x, double y, {required double height}) {
    for (final (index, spot) in spots.indexed) {
      final dx = x - spot.x;
      final dy = (y - spot.y) * height;
      if (dx * dx + dy * dy <= spot.radius * spot.radius) return index;
    }
    return null;
  }
}

/// A picture in pieces.
final class TilesPuzzle extends Puzzle {
  /// Creates the puzzle.
  const TilesPuzzle(super.text, {required this.size});

  /// How many pieces stand in one row.
  final int size;

  /// How many pieces there are.
  int get count => size * size;
}

/// A dial that has to be turned to one place.
final class TunePuzzle extends Puzzle {
  /// Creates the puzzle.
  const TunePuzzle(
    super.text, {
    required this.answer,
    required this.min,
    required this.max,
    required this.near,
    required this.unit,
  });

  /// The right place.
  final double answer;

  /// The left end of the dial.
  final double min;

  /// The right end of the dial.
  final double max;

  /// How far away still counts.
  final double near;

  /// What stands behind the number, such as kHz.
  final String unit;

  /// How clear the signal is at [value], from 0 to 1.
  double clarity(double value) {
    final away = (value - answer).abs();
    final reach = (max - min) / 6;
    return away >= reach ? 0 : 1 - away / reach;
  }

  /// Tries [value].
  Verdict check(double value) =>
      (value - answer).abs() <= near ? Verdict.right : Verdict.wrong;
}

/// A way over nine fields.
final class PatternPuzzle extends Puzzle {
  /// Creates the puzzle.
  const PatternPuzzle(super.text, {required this.answer});

  /// The fields of the way, from 1 to 9.
  final List<int> answer;

  /// Tries a [way].
  Verdict check(List<int> way) {
    if (way.length != answer.length) return Verdict.wrong;
    for (final (step, field) in way.indexed) {
      if (field != answer[step]) return Verdict.wrong;
    }
    return Verdict.right;
  }
}
