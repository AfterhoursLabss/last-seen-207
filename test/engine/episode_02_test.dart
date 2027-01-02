import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/puzzle.dart';
import 'package:last_seen_207/engine/story_engine.dart';

import '../support/fake_clock.dart';
import '../support/story_files.dart';

/// Checks that what the player did in Episode 1 comes back in Episode 2.
void main() {
  final story = readRealStory();

  late FakeClock clock;
  late StoryEngine engine;
  late GameState state;

  setUp(() {
    clock = FakeClock();
    engine = StoryEngine(
      story: story,
      clock: clock,
      rules: const GameRules(startingGems: 50),
    );
    state = engine.newGame();
  });

  /// Plays on until the choice or puzzle [nodeId]. On the way it takes the
  /// option in [picks], or else the first one, and solves every puzzle unless
  /// it is in [skips].
  void playTo(
    String nodeId, {
    Map<String, int> picks = const {},
    Set<String> skips = const {},
  }) {
    while (true) {
      switch (engine.statusOf(state)) {
        case Ready():
          state = engine.advance(state);
        case Waiting(:final node):
          clock.advance(node.duration);
          state = engine.advance(state);
        case AwaitingChoice(:final node):
          if (node.id == nodeId) return;
          final result = engine.choose(state, node.id, picks[node.id] ?? 0);
          state = (result as Accepted).state;
        case AwaitingPuzzle(:final node, :final puzzle, :final canSkip):
          if (node.id == nodeId) return;
          if (!skips.contains(node.id)) {
            final answer = switch (puzzle) {
              CodePuzzle(:final answers) => CodeAnswer(answers.first),
              OrderPuzzle(:final correctOrder) => OrderAnswer(correctOrder),
              ChoosePuzzle(:final correct) => ChooseAnswer(correct),
            };
            final result = engine.answer(state, node.id, answer);
            state = (result as Accepted).state;
          } else if (canSkip) {
            state = (engine.skipPuzzle(state, node.id) as Accepted).state;
          } else {
            final wrong = engine.answer(state, node.id, switch (puzzle) {
              CodePuzzle() => const CodeAnswer('no'),
              OrderPuzzle(:final items) => OrderAnswer([
                for (final item in items) item.id,
              ]),
              ChoosePuzzle(:final options) => ChooseAnswer(options.first.id),
            });
            state = (wrong as WrongAnswer).state;
          }
        case Ended(:final node):
          expect(node.id, nodeId, reason: 'the episode ended too early');
          return;
        case NotStarted():
          fail('nothing to play');
      }
    }
  }

  void playEpisode1({
    Map<String, int> picks = const {},
    Set<String> skips = const {},
  }) {
    state = engine.startEpisode(state, 'episode_01');
    playTo('the_end', picks: picks, skips: skips);
    state = engine.startEpisode(state, 'episode_02');
  }

  List<bool> locksAt(String nodeId) {
    playTo(nodeId);
    final status = engine.statusOf(state) as AwaitingChoice;
    return [for (final option in status.options) option.isLocked];
  }

  Iterable<String> shown() => state.current!.events.map((e) => e.nodeId);

  test('telling the truth in Episode 1: Dev asks who Karthik is', () {
    playEpisode1();
    playTo('c_name');
    expect(shown(), isNot(contains('c_name_posed')));
  });

  test('posing as Karthik can go on, and Dev finds out', () {
    playEpisode1(picks: {'c_identity': 1});
    playTo('c_claim', picks: {'c_name_posed': 1});
    expect(state.flags['claimed_karthik'], isTrue);
    final before = state.trustOf('dev');
    playTo('the_end');
    expect(state.flags['claimed_karthik'], isFalse);
    expect(state.trustOf('dev'), before - 1);
    expect(shown(), isNot(contains('plain_1')));
  });

  test('owning up to posing ends it', () {
    playEpisode1(picks: {'c_identity': 1});
    playTo('the_end', picks: {'c_name_posed': 0});
    expect(state.flags['claimed_karthik'], isFalse);
    expect(shown(), contains('plain_1'));
    expect(shown(), isNot(contains('claim_1')));
  });

  test('what Anu overheard is worth something to Dev', () {
    playEpisode1(picks: {'c_police': 2});
    expect(locksAt('c_dev'), [false, false, false]);
  });

  test('without it, and without the register, those replies are locked', () {
    playEpisode1();
    expect(locksAt('c_dev'), [false, false, true]);
    expect(locksAt('c_police'), [false, false, true]);
    expect(locksAt('c_riya'), [false, true, false]);
  });

  test('the register from Episode 1 is news to Riya', () {
    playEpisode1(picks: {'c_identity': 2});
    expect(locksAt('c_riya'), [false, false, false]);
  });

  test('wanting to call the police is remembered', () {
    playEpisode1(picks: {'c_police': 1});
    expect(locksAt('c_police'), [false, false, false]);
  });

  test('time lost at the gate is remembered', () {
    playEpisode1(skips: {'pz_gate'});
    playTo('the_end');
    expect(shown(), contains('gate_late'));
    expect(shown(), isNot(contains('gate_early')));
  });

  test('hiding the last message comes out, and costs trust', () {
    playEpisode1();
    playTo('c_caught', picks: {'c_cold': 1});
    final before = state.trustOf('dev');
    playTo('the_end');
    expect(state.trustOf('dev'), before - 1);
  });

  test('telling Dev about it at once avoids that', () {
    playEpisode1();
    playTo('the_end', picks: {'c_cold': 0});
    expect(shown(), contains('known_1'));
    expect(shown(), isNot(contains('caught_1')));
  });

  test('the premium reply adds a scene and a clue, and nothing is lost '
      'without it', () {
    playEpisode1();
    final start = state;
    final gems = state.gems;
    playTo('the_end', picks: {'c_riya': 0});
    expect(state.evidence, contains('ev_letter'));
    expect(state.gems, gems - 3);

    state = start;
    playTo('the_end', picks: {'c_riya': 2});
    expect(state.evidence, isNot(contains('ev_letter')));
    expect(state.evidence, contains('ev_dormitory_photo'));
    expect(state.evidence, contains('ev_photo_date'));
    expect(state.gems, gems);
  });

  test('both puzzles can be skipped', () {
    playEpisode1();
    playTo('the_end', skips: {'pz_tonight', 'pz_dormitory'});
    expect(shown(), containsAll(['order_skip', 'vine_skip']));
    expect(state.evidence, contains('ev_photo_date'));
  });
}
