import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/rule.dart';

void main() {
  const state = GameState(
    memory: Memory(
      values: {'li': 'ira', 'name': 'Karthik'},
      flags: {'kind'},
      trust: {'li': 3},
      clues: {'one'},
    ),
  );
  bool holds(Map<String, Object?> json, [GameState on = state]) =>
      Rule.fromJson(JsonReader(json, 'rule')).holds(on);

  test('a flag', () {
    expect(holds({'flag': 'kind'}), isTrue);
    expect(holds({'flag': 'rude'}), isFalse);
  });

  test('a value, in any capitals', () {
    expect(holds({'var': 'name', 'is': 'karthik'}), isTrue);
    expect(holds({'var': 'li', 'is': 'joel'}), isFalse);
    expect(holds({'var': 'city', 'is': 'chennai'}), isFalse);
  });

  test('trust, from zero', () {
    expect(holds({'trust': 'li', 'min': 3}), isTrue);
    expect(holds({'trust': 'li', 'min': 4}), isFalse);
    expect(holds({'trust': 'amma', 'min': 0}), isTrue);
  });

  test('a clue and the pass', () {
    expect(holds({'clue': 'one'}), isTrue);
    expect(holds({'clue': 'two'}), isFalse);
    expect(holds({'pass': true}), isFalse);
    final premium = state.copyWith(wallet: const Wallet(hasPass: true));
    expect(holds({'pass': true}, premium), isTrue);
  });

  test('all, any and not', () {
    const yes = {'flag': 'kind'};
    const no = {'flag': 'rude'};
    expect(
      holds({
        'all': [yes, yes],
      }),
      isTrue,
    );
    expect(
      holds({
        'all': [yes, no],
      }),
      isFalse,
    );
    expect(
      holds({
        'any': [no, yes],
      }),
      isTrue,
    );
    expect(
      holds({
        'any': [no, no],
      }),
      isFalse,
    );
    expect(holds({'not': no}), isTrue);
    expect(holds({'not': yes}), isFalse);
  });

  test('exactly one test at a time', () {
    for (final json in [
      <String, Object?>{},
      {'flag': 'a', 'clue': 'b'},
    ]) {
      expect(
        () => Rule.fromJson(JsonReader(json, 'rule')),
        throwsA(isA<DataFormatException>()),
      );
    }
  });
}
