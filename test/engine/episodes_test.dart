import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/puzzle.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/engine/story_node.dart';

import '../support/fake_clock.dart';
import '../support/story_files.dart';

/// The right answer to any puzzle.
PuzzleAnswer solutionOf(Puzzle puzzle) => switch (puzzle) {
  CodePuzzle(:final answers) => CodeAnswer(answers.first),
  OrderPuzzle(:final correctOrder) => OrderAnswer(correctOrder),
  ChoosePuzzle(:final correct) => ChooseAnswer(correct),
};

/// A wrong answer to any puzzle.
PuzzleAnswer mistakeIn(Puzzle puzzle) => switch (puzzle) {
  CodePuzzle() => const CodeAnswer('not this'),
  OrderPuzzle(:final correctOrder) => OrderAnswer(
    correctOrder.reversed.toList(),
  ),
  ChoosePuzzle(:final options, :final correct) => ChooseAnswer(
    options.firstWhere((option) => option.id != correct).id,
  ),
};

void main() {
  final story = readRealStory();

  for (final episode in story.episodes) {
    test('${episode.id}: every node leads to an end', () {
      final reachesEnd = <String, bool>{};
      bool visit(String id) => reachesEnd[id] ??= switch (episode.nodes[id]!) {
        EndNode() => true,
        final node => node.targets.every(visit),
      };
      expect(visit(episode.start), isTrue);
      expect(reachesEnd.keys.toSet(), episode.nodes.keys.toSet());
    });
  }

  /// Plays every combination of choices and puzzle results with the real
  /// engine. Returns each different state the episode can end in.
  List<GameState> playEverything(
    StoryEngine engine,
    FakeClock clock,
    GameState from,
    Episode episode,
  ) {
    final endings = <String, GameState>{};
    final seen = <String>{};
    final open = [engine.startEpisode(from, episode.id)];
    while (open.isNotEmpty) {
      final state = open.removeLast();
      expect(state.gems, greaterThanOrEqualTo(0));
      final key = jsonEncode([
        state.current!.nodeId,
        state.flags,
        state.trust,
        state.evidence,
        state.current!.attempts,
      ]);
      if (!seen.add(key)) continue;
      switch (engine.statusOf(state)) {
        case Ready():
          open.add(engine.advance(state));
        case Waiting(:final node):
          clock.advance(node.duration);
          open.add(engine.advance(state));
        case AwaitingChoice(:final node, :final options):
          var sent = 0;
          for (var i = 0; i < options.length; i++) {
            final result = engine.choose(state, node.id, i);
            if (result is Accepted) {
              open.add(result.state);
              sent++;
            }
          }
          expect(sent, greaterThan(0), reason: '${node.id} blocks the story');
        case AwaitingPuzzle(:final node, :final puzzle, :final canSkip):
          final solved = engine.answer(state, node.id, solutionOf(puzzle));
          open.add((solved as Accepted).state);
          if (canSkip) {
            final skipped = engine.skipPuzzle(state, node.id);
            open.add((skipped as Accepted).state);
          } else {
            final wrong = engine.answer(state, node.id, mistakeIn(puzzle));
            open.add((wrong as WrongAnswer).state);
          }
        case Ended():
          endings[key] = state;
        case NotStarted():
          fail('the episode did not start');
      }
    }
    expect(endings, isNotEmpty);
    return endings.values.toList();
  }

  for (final gems in [0, 100000]) {
    test('every way through the season reaches an end with $gems gems', () {
      final clock = FakeClock();
      final engine = StoryEngine(
        story: story,
        clock: clock,
        rules: GameRules(startingGems: gems),
      );
      var states = [engine.newGame()];
      for (final episode in story.episodes) {
        final next = <String, GameState>{};
        for (final state in states) {
          for (final ending in playEverything(engine, clock, state, episode)) {
            final key = jsonEncode([
              ending.flags,
              ending.trust,
              ending.evidence,
            ]);
            next[key] = ending;
          }
        }
        states = next.values.toList();
      }
      expect(states, isNotEmpty);
      if (gems == 0) {
        expect(states.every((state) => state.gems == 0), isTrue);
      }
    });
  }

  test('no puzzle shows its answer at the start', () {
    for (final episode in story.episodes) {
      for (final puzzle in episode.puzzles.values) {
        expect(puzzle.accepts(solutionOf(puzzle)), isTrue);
        expect(puzzle.accepts(mistakeIn(puzzle)), isFalse);
        if (puzzle is OrderPuzzle) {
          final shown = OrderAnswer([for (final item in puzzle.items) item.id]);
          expect(puzzle.accepts(shown), isFalse, reason: puzzle.id);
        }
      }
    }
  });

  test('a scripted walkthrough of Episode 1, with free choices', () {
    final clock = FakeClock();
    final engine = StoryEngine(story: story, clock: clock);
    var state = engine.startEpisode(engine.newGame(), 'episode_01');

    /// Runs on, and round-trips every step through JSON like a real save.
    void run() {
      while (engine.statusOf(state) is Ready) {
        final json = jsonEncode(engine.advance(state).toJson());
        state = GameState.fromJson(JsonReader(jsonDecode(json), 'save'));
        expect(jsonEncode(state.toJson()), json);
      }
    }

    void choose(String nodeId, int option) {
      state = (engine.choose(state, nodeId, option) as Accepted).state;
      run();
    }

    run();
    expect(state.evidence, ['ev_voice_0207']);
    choose('c_identity', 1);
    expect(state.flags['posing_as_karthik'], isTrue);
    expect(state.trustOf('anu'), 1);

    choose('c_police', 0);
    expect(state.trustOf('anu'), 2);
    expect(state.evidence, contains('ev_gate_plaque'));

    final gate = engine.statusOf(state) as AwaitingPuzzle;
    expect(gate.threadId, 'anu');
    state =
        (engine.answer(state, 'pz_gate', const CodeAnswer('1958')) as Accepted)
            .state;
    run();

    final road = engine.statusOf(state) as Waiting;
    expect(road.node.id, 'w_fast');
    clock.advance(const Duration(minutes: 2));
    run();
    final silence = engine.statusOf(state) as Waiting;
    expect(silence.node.id, 'w_silence');
    final heard = state.current!.events.map((event) => event.nodeId);
    expect(heard, contains('thanks_karthik'));
    expect(heard, isNot(contains('thanks_stranger')));

    clock.advance(const Duration(seconds: 30));
    run();
    final ended = engine.statusOf(state) as Ended;
    expect(ended.episode.id, 'episode_01');
    expect(ended.node.nextEpisode, 'episode_02');
    expect(state.current!.events.last.threadId, 'unknown');
    expect(state.evidence, [
      'ev_voice_0207',
      'ev_location_pin',
      'ev_gate_plaque',
      'ev_cold_message',
    ]);
    expect(state.gems, engine.rules.startingGems);
  });
}
