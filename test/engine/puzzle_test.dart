import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/morse.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/puzzle.dart';

import '../support/season_files.dart';

void main() {
  T read<T extends Puzzle>(String kind, Map<String, Object?> more) =>
      Puzzle.fromJson(
            JsonReader({
              'kind': kind,
              'title': 'Title',
              'ask': 'Ask',
              'done': 'Done',
              ...more,
            }, 'puzzle'),
          )
          as T;

  test('a lock opens with its code, and knows interesting mistakes', () {
    final lock = read<CodePuzzle>('code', {
      'answer': '1545',
      'wrong': [
        {'answer': '1518', 'text': 'That is one silence.'},
      ],
    });
    expect(lock.check('1545').isRight, isTrue);
    expect(lock.check('1518').isRight, isFalse);
    expect(lock.check('1518').text, 'That is one silence.');
    expect(lock.check('0000').text, isNull);
  });

  test('a word can be given without its spaces', () {
    final word = read<WordPuzzle>('word', {
      'answer': 'NOT ALONE',
      'letters': 'NOTALONEX',
    });
    expect(word.check('NOTALONE').isRight, isTrue);
    expect(word.check('not alone').isRight, isTrue);
    expect(word.check('ALONE').isRight, isFalse);
  });

  test('Morse is shown letter by letter', () {
    final morse = read<MorsePuzzle>('morse', {
      'answer': 'SAFE',
      'letters': 'SAFEXY',
    });
    expect(morse.signs, ['...', '.-', '..-.', '.']);
    expect(morse.check('safe').isRight, isTrue);
    expect(morseOf('88'), ['---..', '---..']);
    expect(morseOf('A B'), ['.-', '', '-...']);
  });

  test('an order counts the items in the right place', () {
    final order = read<OrderPuzzle>('order', {
      'items': [
        for (final text in ['a', 'b', 'c']) {'text': text},
      ],
    });
    expect(order.rightPlaces([0, 2, 1]), 1);
    expect(order.check([0, 2, 1]).isRight, isFalse);
    expect(order.check([0, 1, 2]).isRight, isTrue);
  });

  test('a question explains each answer', () {
    final choose = read<ChoosePuzzle>('choose', {
      'items': [
        {'text': 'a', 'why': 'No.'},
        {'text': 'b', 'right': true, 'why': 'Yes.'},
      ],
    });
    expect(choose.check(0).text, 'No.');
    expect(choose.check(0).isRight, isFalse);
    expect(choose.check(1).isRight, isTrue);
  });

  test('marks have to be complete and nothing else', () {
    final mark = read<MarkPuzzle>('mark', {
      'items': [
        {'text': 'a', 'right': true},
        {'text': 'b'},
        {'text': 'c', 'right': true},
      ],
    });
    expect(mark.rightCount, 2);
    expect(mark.check({0, 2}).isRight, isTrue);
    expect(mark.check({0}).isRight, isFalse);
    expect(mark.check({0, 1, 2}).isRight, isFalse);
  });

  test('cards can be tied in both directions', () {
    final connect = read<ConnectPuzzle>('connect', {
      'cards': ['a', 'b', 'c'],
      'links': [
        {'a': 'a', 'b': 'b', 'text': 'They belong together.'},
      ],
    });
    expect(connect.linkOf('b', 'a')!.text, 'They belong together.');
    expect(connect.linkOf('a', 'c'), isNull);
  });

  test('a spot is round in a tall picture too', () {
    final spot = read<SpotPuzzle>('spot', {
      'spots': [
        {'x': 0.5, 'y': 0.5, 'r': 0.1, 'name': 'Wall', 'text': 'High.'},
      ],
    });
    expect(spot.spotAt(0.59, 0.5, height: 1.5), 0);
    expect(spot.spotAt(0.5, 0.56, height: 1.5), 0);
    expect(spot.spotAt(0.5, 0.58, height: 1.5), isNull);
  });

  test('a dial gets clearer near its place', () {
    final tune = read<TunePuzzle>('tune', {
      'answer': '500',
      'min': 400,
      'max': 600,
      'near': 2,
      'unit': 'kHz',
    });
    expect(tune.check(501.5).isRight, isTrue);
    expect(tune.check(503).isRight, isFalse);
    expect(tune.clarity(500), 1);
    expect(tune.clarity(510), greaterThan(tune.clarity(520)));
    expect(tune.clarity(400), 0);
  });

  test('a way has to follow every field', () {
    final pattern = read<PatternPuzzle>('pattern', {'answer': '1-4-5'});
    expect(pattern.check([1, 4, 5]).isRight, isTrue);
    expect(pattern.check([1, 4]).isRight, isFalse);
    expect(pattern.check([1, 5, 4]).isRight, isFalse);
  });

  test('a kind that does not exist is a mistake', () {
    expect(
      () => read<Puzzle>('riddle', {}),
      throwsA(isA<DataFormatException>()),
    );
  });

  test('every puzzle of the season can be solved with what it offers', () {
    for (final day in realSeason.days.values) {
      for (final node in day.nodes.whereType<PuzzleNode>()) {
        final puzzle = node.puzzle;
        final reason = '${day.id}/${node.id}';
        expect(puzzle.text.hints, isNotEmpty, reason: reason);
        switch (puzzle) {
          case WordPuzzle(:final answer, :final letters) ||
              MorsePuzzle(:final answer, :final letters):
            final pool = letters.split('');
            for (final letter in answer.replaceAll(' ', '').split('')) {
              expect(pool.remove(letter), isTrue, reason: '$reason $letter');
            }
          case ConnectPuzzle(:final cards, :final links):
            for (final link in links) {
              expect(cards, containsAll([link.a, link.b]), reason: reason);
            }
            for (final card in cards) {
              expect(realSeason.clue(card), isNotNull, reason: reason);
            }
          case TunePuzzle(:final answer, :final min, :final max):
            expect(answer, inInclusiveRange(min, max), reason: reason);
          case ChoosePuzzle(:final items):
            expect(
              items.where((item) => item.isRight),
              hasLength(1),
              reason: reason,
            );
          case MarkPuzzle(:final rightCount, :final items):
            expect(rightCount, inExclusiveRange(0, items.length));
          case CodePuzzle() ||
              OrderPuzzle() ||
              SpotPuzzle() ||
              TilesPuzzle() ||
              PatternPuzzle():
            break;
        }
      }
    }
  });
}
