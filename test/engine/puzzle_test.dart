import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/puzzle.dart';

const _common = {
  'title': 'T',
  'prompt': 'P',
  'hints': ['one', 'two'],
  'hintCostGems': 1,
  'skipAfterAttempts': 3,
};

Puzzle read(Map<String, Object?> json) =>
    Puzzle.fromJson('p_test', JsonReader({..._common, ...json}, 'p_test'));

void main() {
  test('a code ignores case and spaces', () {
    final puzzle = read({
      'type': 'code',
      'answers': ['Pepper Vine', 'pepper'],
    });
    for (final right in ['pepper vine', ' PEPPERVINE ', 'Pepper', 'p e pper']) {
      expect(puzzle.accepts(CodeAnswer(right)), isTrue, reason: right);
    }
    for (final wrong in ['', 'vine', 'peppers']) {
      expect(puzzle.accepts(CodeAnswer(wrong)), isFalse, reason: wrong);
    }
  });

  test('a code knows when a number pad is enough', () {
    final digits = read({
      'type': 'code',
      'digits': 4,
      'answers': ['1958'],
    });
    final word = read({
      'type': 'code',
      'answers': ['1958', 'june'],
    });
    expect((digits as CodePuzzle).isNumeric, isTrue);
    expect((word as CodePuzzle).isNumeric, isFalse);
  });

  test('order needs every item in the right place', () {
    final puzzle = read({
      'type': 'order',
      'items': [
        {'id': 'b', 'text': 'B'},
        {'id': 'a', 'text': 'A'},
        {'id': 'c', 'text': 'C'},
      ],
      'correctOrder': ['a', 'b', 'c'],
    });
    expect(puzzle.accepts(const OrderAnswer(['a', 'b', 'c'])), isTrue);
    expect(puzzle.accepts(const OrderAnswer(['b', 'a', 'c'])), isFalse);
    expect(puzzle.accepts(const OrderAnswer(['a', 'b'])), isFalse);
  });

  test('choose needs the right option', () {
    final puzzle = read({
      'type': 'choose',
      'options': [
        {'id': 'a', 'text': 'A'},
        {'id': 'b', 'text': 'B'},
      ],
      'correct': 'b',
    });
    expect(puzzle.accepts(const ChooseAnswer('b')), isTrue);
    expect(puzzle.accepts(const ChooseAnswer('a')), isFalse);
  });

  test('an answer of the wrong kind is never right', () {
    final puzzle = read({
      'type': 'choose',
      'options': [
        {'id': 'a', 'text': 'A'},
        {'id': 'b', 'text': 'B'},
      ],
      'correct': 'b',
    });
    expect(puzzle.accepts(const CodeAnswer('b')), isFalse);
  });

  test('an unknown type is an error', () {
    expect(() => read({'type': 'riddle'}), throwsA(isA<DataFormatException>()));
  });
}
