import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/puzzle.dart';
import 'package:last_seen_207/engine/story_engine.dart';

import '../support/fake_clock.dart';
import '../support/story_files.dart';

void main() {
  late FakeClock clock;
  setUp(() => clock = FakeClock());

  StoryEngine engineFor(
    Map<String, Object?> nodes, {
    Map<String, Object?> puzzles = const {},
    Map<String, Object?> moreEpisodes = const {},
    int gems = 10,
  }) => StoryEngine(
    story: makeStory(nodes, puzzles: puzzles, moreEpisodes: moreEpisodes),
    clock: clock,
    rules: GameRules(startingGems: gems),
  );

  GameState begin(StoryEngine engine) =>
      engine.startEpisode(engine.newGame(), 'episode_01');

  /// Runs until the story needs the player, the clock, or nothing more.
  GameState run(StoryEngine engine, GameState state) {
    var current = state;
    while (engine.statusOf(current) is Ready) {
      current = engine.advance(current);
    }
    return current;
  }

  Map<String, Object?> choice(List<Map<String, Object?>> options) => {
    'type': 'choice',
    'thread': 'anu',
    'options': options,
  };

  group('running nodes', () {
    test('nothing runs before an episode is started', () {
      final engine = engineFor({'start': end()});
      expect(engine.statusOf(engine.newGame()), isA<NotStarted>());
      expect(engine.advance(engine.newGame()).episodes, isEmpty);
    });

    test('one step delivers one line, with the time it arrived', () {
      final engine = engineFor({
        'start': message('Hello?', next: 'second'),
        'second': message('Anyone?', next: 'end'),
        'end': end(),
      });
      final state = engine.advance(begin(engine));
      expect(state.current!.events, hasLength(1));
      expect(state.current!.events.single.nodeId, 'start');
      expect(state.current!.events.single.at, clock.now());
      expect(state.current!.nodeId, 'second');
    });

    test('an episode ends, and then nothing more runs', () {
      final engine = engineFor({
        'start': message('Hello?', next: 'end'),
        'end': end(),
      });
      final state = run(engine, begin(engine));
      expect(engine.statusOf(state), isA<Ended>());
      expect(engine.advance(state), same(state));
    });

    test('set, branch and jump run without showing anything', () {
      final engine = engineFor({
        'start': {
          'type': 'set',
          'effects': {
            'flags': {'seen': true},
            'trust': {'anu': 2, 'dev': -1},
            'gems': 3,
          },
          'next': 'fork',
        },
        'fork': {
          'type': 'branch',
          'cases': [
            {
              'if': {'flag': 'other'},
              'next': 'wrong',
            },
            {
              'if': {'flag': 'seen'},
              'next': 'join',
            },
            {
              'if': {
                'trust': {'char': 'anu', 'min': 1},
              },
              'next': 'wrong',
            },
          ],
          'else': 'wrong',
        },
        'wrong': message('Wrong way', next: 'end'),
        'join': {'type': 'jump', 'to': 'end'},
        'end': end(),
      });
      final state = run(engine, begin(engine));
      expect(state.current!.events, isEmpty);
      expect(state.flags, {'seen': true});
      expect(state.trustOf('anu'), 2);
      expect(state.trustOf('dev'), -1);
      expect(state.gems, 13);
      expect(engine.statusOf(state), isA<Ended>());
    });

    test('a branch with no true case takes else', () {
      final engine = engineFor({
        'start': {
          'type': 'branch',
          'cases': [
            {
              'if': {'evidence': 'ev_one'},
              'next': 'yes',
            },
          ],
          'else': 'no',
        },
        'yes': message('Yes', next: 'end'),
        'no': message('No', next: 'end'),
        'end': end(),
      });
      final state = run(engine, begin(engine));
      expect(state.current!.events.single.nodeId, 'no');
    });

    test('evidence shows in the chat where it was found, and only once', () {
      final engine = engineFor({
        'start': message('Look.', next: 'e1', from: 'dev', thread: 'dev'),
        'e1': {'type': 'evidence', 'evidenceId': 'ev_one', 'next': 'e2'},
        'e2': {'type': 'evidence', 'evidenceId': 'ev_one', 'next': 'end'},
        'end': end(),
      });
      final state = run(engine, begin(engine));
      expect(state.evidence, ['ev_one']);
      final found = state.current!.events
          .where((event) => event.kind == EventKind.evidence)
          .toList();
      expect(found, hasLength(1));
      expect(found.single.threadId, 'dev');
      expect(found.single.evidenceId, 'ev_one');
    });
  });

  group('choices', () {
    final nodes = {
      'start': choice([
        {'text': 'Free', 'next': 'free'},
        {
          'text': 'Paid',
          'gemCost': 3,
          'next': 'paid',
          'effects': {
            'trust': {'anu': 1},
            'evidence': ['ev_two'],
          },
        },
        {
          'text': 'Locked',
          'next': 'paid',
          'requires': {'evidence': 'ev_one'},
          'lockedHint': 'You never found it.',
        },
      ]),
      'free': message('Free', next: 'end'),
      'paid': message('Paid', next: 'end'),
      'end': end(),
    };

    test('the story stops until a reply is picked', () {
      final engine = engineFor(nodes);
      final state = begin(engine);
      final status = engine.statusOf(state);
      expect(status, isA<AwaitingChoice>());
      expect(engine.advance(state), same(state));
      final options = (status as AwaitingChoice).options;
      expect(options.map((o) => o.isLocked), [false, false, true]);
      expect(options.map((o) => o.isAffordable), [true, true, true]);
    });

    test('a free reply costs nothing and is recorded', () {
      final engine = engineFor(nodes);
      final result = engine.choose(begin(engine), 'start', 0);
      final state = (result as Accepted).state;
      expect(state.gems, 10);
      expect(state.current!.nodeId, 'free');
      final reply = state.current!.events.single;
      expect(reply.kind, EventKind.reply);
      expect(reply.option, 0);
      expect(reply.threadId, 'anu');
    });

    test('a premium reply is charged once and applies its effects', () {
      final engine = engineFor(nodes);
      final result = engine.choose(begin(engine), 'start', 1);
      final state = (result as Accepted).state;
      expect(state.gems, 7);
      expect(state.trustOf('anu'), 1);
      expect(state.evidence, ['ev_two']);
    });

    test('exactly enough gems is enough', () {
      final engine = engineFor(nodes, gems: 3);
      final result = engine.choose(begin(engine), 'start', 1);
      expect((result as Accepted).state.gems, 0);
    });

    test('a premium reply is refused when the balance is too low', () {
      final engine = engineFor(nodes, gems: 2);
      final state = begin(engine);
      final status = engine.statusOf(state) as AwaitingChoice;
      expect(status.options[1].isAffordable, isFalse);
      final result = engine.choose(state, 'start', 1);
      expect(result, isA<NotEnoughGems>());
      expect((result as NotEnoughGems).cost, 3);
      expect(result.balance, 2);
      expect(state.gems, 2);
    });

    test('a locked reply is refused', () {
      final engine = engineFor(nodes);
      expect(engine.choose(begin(engine), 'start', 2), isA<Refused>());
    });

    test('a second tap does not answer the next question', () {
      final engine = engineFor({
        'start': choice([
          {'text': 'A', 'next': 'again'},
          {'text': 'B', 'next': 'again'},
        ]),
        'again': choice([
          {'text': 'C', 'next': 'end'},
          {'text': 'D', 'next': 'end'},
        ]),
        'end': end(),
      });
      final first = engine.choose(begin(engine), 'start', 0) as Accepted;
      expect(engine.choose(first.state, 'start', 0), isA<Refused>());
    });

    test('an option that does not exist is refused', () {
      final engine = engineFor(nodes);
      expect(engine.choose(begin(engine), 'start', 7), isA<Refused>());
      expect(engine.choose(begin(engine), 'start', -1), isA<Refused>());
    });
  });

  group('waits', () {
    final nodes = {
      'start': message('Brb', next: 'wait'),
      'wait': {'type': 'wait', 'seconds': 240, 'label': 'Gone', 'next': 'back'},
      'back': message('Back', next: 'end'),
      'end': end(),
    };

    test('a wait ends after its time, and not before', () {
      final engine = engineFor(nodes);
      final state = run(engine, begin(engine));
      final status = engine.statusOf(state) as Waiting;
      expect(status.until, clock.now().add(const Duration(minutes: 4)));
      expect(status.threadId, 'anu');

      clock.advance(const Duration(minutes: 3, seconds: 59));
      expect(engine.statusOf(state), isA<Waiting>());
      expect(engine.advance(state), same(state));

      clock.advance(const Duration(seconds: 1));
      final after = run(engine, state);
      expect(engine.statusOf(after), isA<Ended>());
      expect(after.current!.resumeAt, isNull);
      expect(after.current!.events.last.nodeId, 'back');
    });

    test('a wait survives being saved and loaded', () {
      final engine = engineFor(nodes);
      final saved = jsonEncode(run(engine, begin(engine)).toJson());
      clock.advance(const Duration(hours: 5));
      final loaded = GameState.fromJson(JsonReader(jsonDecode(saved), 'save'));
      expect(engine.statusOf(loaded), isA<Ready>());
      expect(engine.statusOf(run(engine, loaded)), isA<Ended>());
    });

    test('skipping a wait costs gems', () {
      final engine = engineFor(nodes);
      final state = run(engine, begin(engine));
      final result = engine.skipWait(state, 'wait') as Accepted;
      expect(result.state.gems, 9);
      expect(result.state.current!.nodeId, 'back');
      expect(engine.skipWait(result.state, 'wait'), isA<Refused>());
    });

    test('skipping a wait without gems is refused', () {
      final engine = engineFor(nodes, gems: 0);
      final state = run(engine, begin(engine));
      expect(engine.skipWait(state, 'wait'), isA<NotEnoughGems>());
      expect(state.gems, 0);
    });

    test('moving the clock back cannot make a wait longer', () {
      final engine = engineFor(nodes);
      final state = run(engine, begin(engine));
      clock.advance(const Duration(days: -3));
      final repaired = engine.repairWait(state);
      final status = engine.statusOf(repaired) as Waiting;
      expect(status.until, clock.now().add(const Duration(minutes: 4)));
      expect(engine.repairWait(repaired), same(repaired));
    });
  });

  group('puzzles', () {
    final nodes = {
      'start': message('Help', next: 'pz', thread: 'both'),
      'pz': {
        'type': 'puzzle',
        'puzzleId': 'p_gate',
        'onSolved': 'solved',
        'onSkipped': 'skipped',
      },
      'solved': message('Open', next: 'end'),
      'skipped': message('Slow', next: 'end'),
      'end': end(),
    };
    final puzzles = {
      'p_gate': {
        'type': 'code',
        'title': 'Gate',
        'prompt': 'Year?',
        'answers': ['1958'],
        'digits': 4,
        'hints': ['First', 'Second'],
        'hintCostGems': 1,
        'skipAfterAttempts': 2,
        'evidenceOnSolve': ['ev_one'],
      },
    };

    test('the right answer goes on and gives the clue', () {
      final engine = engineFor(nodes, puzzles: puzzles);
      final state = run(engine, begin(engine));
      expect((engine.statusOf(state) as AwaitingPuzzle).threadId, 'both');
      final result = engine.answer(state, 'pz', const CodeAnswer('1958'));
      final after = (result as Accepted).state;
      expect(after.current!.nodeId, 'solved');
      expect(after.evidence, ['ev_one']);
      expect(after.current!.events.map((e) => e.kind), [
        EventKind.line,
        EventKind.solved,
        EventKind.evidence,
      ]);
    });

    test('a wrong answer is counted and the puzzle stays open', () {
      final engine = engineFor(nodes, puzzles: puzzles);
      final state = run(engine, begin(engine));
      final result = engine.answer(state, 'pz', const CodeAnswer('1959'));
      final after = (result as WrongAnswer).state;
      final status = engine.statusOf(after) as AwaitingPuzzle;
      expect(status.attempts, 1);
      expect(status.attemptsUntilSkip, 1);
      expect(status.canSkip, isFalse);
    });

    test('a puzzle can be skipped after enough tries, and not before', () {
      final engine = engineFor(nodes, puzzles: puzzles);
      var state = run(engine, begin(engine));
      expect(engine.skipPuzzle(state, 'pz'), isA<Refused>());
      for (var i = 0; i < 2; i++) {
        final result = engine.answer(state, 'pz', const CodeAnswer('0000'));
        state = (result as WrongAnswer).state;
      }
      expect((engine.statusOf(state) as AwaitingPuzzle).canSkip, isTrue);
      final skipped = engine.skipPuzzle(state, 'pz') as Accepted;
      expect(skipped.state.current!.nodeId, 'skipped');
      expect(skipped.state.evidence, isEmpty);
      expect(skipped.state.current!.attempts, 0);
      expect(skipped.state.current!.events.last.kind, EventKind.skipped);
    });

    test('hints come one at a time and cost gems', () {
      final engine = engineFor(nodes, puzzles: puzzles, gems: 2);
      var state = run(engine, begin(engine));
      for (final gems in [1, 0]) {
        state = (engine.showHint(state, 'pz') as Accepted).state;
        expect(state.gems, gems);
      }
      final status = engine.statusOf(state) as AwaitingPuzzle;
      expect(status.hintsShown, 2);
      expect(status.hasMoreHints, isFalse);
      expect(engine.showHint(state, 'pz'), isA<Refused>());
    });

    test('a hint without gems is refused', () {
      final engine = engineFor(nodes, puzzles: puzzles, gems: 0);
      final state = run(engine, begin(engine));
      expect(engine.showHint(state, 'pz'), isA<NotEnoughGems>());
    });
  });

  group('episodes', () {
    final second = {
      'episode_02.json': {
        'id': 'episode_02',
        'number': 2,
        'title': 'Second',
        'summary': 'Another test.',
        'start': 'start',
        'nodes': {'start': message('Again', next: 'end'), 'end': end()},
      },
    };
    final nodes = {
      'start': message('Hello', next: 'end'),
      'end': end(nextEpisode: 'episode_02'),
    };

    test('an episode opens when the one before it is finished', () {
      final engine = engineFor(nodes, moreEpisodes: second);
      final [one, two] = engine.story.episodes;
      var state = engine.newGame();
      expect(engine.episodeStatus(state, one), EpisodeStatus.available);
      expect(engine.episodeStatus(state, two), EpisodeStatus.locked);
      expect(() => engine.startEpisode(state, 'episode_02'), throwsStateError);

      state = begin(engine);
      expect(engine.episodeStatus(state, one), EpisodeStatus.playing);
      expect(engine.episodeStatus(state, two), EpisodeStatus.locked);

      state = run(engine, state);
      expect(engine.episodeStatus(state, one), EpisodeStatus.finished);
      expect(engine.episodeStatus(state, two), EpisodeStatus.available);
      expect(() => engine.startEpisode(state, 'episode_01'), throwsStateError);

      state = run(engine, engine.startEpisode(state, 'episode_02'));
      expect(engine.episodeStatus(state, two), EpisodeStatus.finished);
      expect(state.episodes, hasLength(2));
    });

    test('an episode that is not written yet cannot be started', () {
      final engine = engineFor(nodes);
      final state = run(engine, begin(engine));
      expect(() => engine.startEpisode(state, 'episode_02'), throwsStateError);
    });

    test('a save that points at a missing node cannot be played', () {
      final engine = engineFor(nodes);
      expect(engine.canPlay(begin(engine)), isTrue);
      const lost = GameState(
        gems: 1,
        episodes: [EpisodeProgress(episodeId: 'episode_01', nodeId: 'gone')],
      );
      const unknown = GameState(
        gems: 1,
        episodes: [EpisodeProgress(episodeId: 'episode_09', nodeId: 'start')],
      );
      expect(engine.canPlay(lost), isFalse);
      expect(engine.canPlay(unknown), isFalse);
    });
  });

  group('state', () {
    test('gems can never be negative', () {
      expect(() => GameState(gems: -1), throwsA(isA<AssertionError>()));
      final loaded = GameState.fromJson(
        JsonReader(const {
          'flags': <String, Object?>{},
          'trust': <String, Object?>{},
          'evidence': <Object?>[],
          'gems': -5,
          'episodes': <Object?>[],
        }, 'save'),
      );
      expect(loaded.gems, 0);
    });

    test('a state cannot be changed from outside', () {
      final engine = engineFor({
        'start': message('Hello', next: 'end'),
        'end': end(),
      });
      final state = run(engine, begin(engine));
      expect(() => state.episodes.clear(), throwsUnsupportedError);
      expect(() => state.current!.events.clear(), throwsUnsupportedError);
    });
  });
}
