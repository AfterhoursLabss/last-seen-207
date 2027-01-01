import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/engine/condition.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/json_reader.dart';

bool check(Map<String, Object?> json, {GameState? state}) => Condition.fromJson(
  JsonReader(json, 'test'),
).isMet(state ?? const GameState(gems: 0));

void main() {
  const state = GameState(
    flags: {'yes': true, 'no': false, 'visits': 2, 'name': 'ravi'},
    trust: {'anu': 2, 'dev': -1},
    evidence: ['ev_one'],
    gems: 0,
  );

  test('a flag that was never set counts as false', () {
    expect(check({'flag': 'never'}), isFalse);
    expect(check({'flag': 'never', 'equals': false}), isTrue);
  });

  test('a flag is compared with its value', () {
    expect(check({'flag': 'yes'}, state: state), isTrue);
    expect(check({'flag': 'no'}, state: state), isFalse);
    expect(check({'flag': 'visits', 'equals': 2}, state: state), isTrue);
    expect(check({'flag': 'visits', 'equals': 3}, state: state), isFalse);
    expect(check({'flag': 'visits'}, state: state), isFalse);
    expect(check({'flag': 'name', 'equals': 'ravi'}, state: state), isTrue);
  });

  test('evidence must have been collected', () {
    expect(check({'evidence': 'ev_one'}, state: state), isTrue);
    expect(check({'evidence': 'ev_two'}, state: state), isFalse);
  });

  test('trust starts at 0 and min means at least', () {
    Map<String, Object?> trust(String who, int min) => {
      'trust': {'char': who, 'min': min},
    };
    expect(check(trust('anu', 0)), isTrue);
    expect(check(trust('anu', 1)), isFalse);
    expect(check(trust('anu', 2), state: state), isTrue);
    expect(check(trust('anu', 3), state: state), isFalse);
    expect(check(trust('dev', 0), state: state), isFalse);
    expect(check(trust('dev', -1), state: state), isTrue);
  });

  test('all, any and not combine', () {
    const yes = {'flag': 'yes'};
    const no = {'flag': 'no'};
    Map<String, Object?> all(List<Object?> parts) => {'all': parts};
    Map<String, Object?> any(List<Object?> parts) => {'any': parts};
    expect(check(all([yes, yes]), state: state), isTrue);
    expect(check(all([yes, no]), state: state), isFalse);
    expect(check(any([no, yes]), state: state), isTrue);
    expect(check(any([no, no]), state: state), isFalse);
    expect(check({'not': no}, state: state), isTrue);
    expect(
      check(
        all([
          yes,
          {
            'not': {'evidence': 'ev_two'},
          },
        ]),
        state: state,
      ),
      isTrue,
    );
  });

  test('a condition needs exactly one key', () {
    expect(() => check({}), throwsA(isA<DataFormatException>()));
    expect(
      () => check({'flag': 'a', 'evidence': 'ev_one'}),
      throwsA(isA<DataFormatException>()),
    );
  });
}
