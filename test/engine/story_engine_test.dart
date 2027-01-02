import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/story_engine.dart';

import '../support/season_files.dart';

void main() {
  StoryEngine engineOf(
    List<List<Map<String, Object?>>> days, {
    List<Map<String, Object?>>? side,
  }) => StoryEngine(makeSeason(days, side: side));

  group('going on', () {
    test('plays nodes in order and remembers them', () {
      final engine = engineOf([
        [say('a', 'Hello'), say('b', 'Are you there?'), dayEnd()],
      ]);
      var state = engine.newGame();
      expect(engine.next(state)!.id, 'a');
      state = engine.play(state, engine.next(state)!);
      state = engine.play(state, engine.next(state)!);
      expect(engine.next(state), isA<EndNode>());
      expect(state.log!.events.map((event) => event.node), ['a', 'b']);
      expect(state.log!.isFinished, isFalse);
      state = engine.play(state, engine.next(state)!);
      expect(engine.next(state), isNull);
      expect(state.log!.isFinished, isTrue);
    });

    test('skips what does not fit and follows branches', () {
      final engine = engineOf([
        [
          say(
            'a',
            'Only for Ira',
            more: {
              'if': {'var': 'li', 'is': 'ira'},
            },
          ),
          {
            'id': 'b',
            'type': 'branch',
            'cases': [
              {
                'if': {'flag': 'kind'},
                'next': 'c',
              },
            ],
            'next': 'd',
          },
          say('c', 'You were kind', more: {'next': 'end'}),
          say('d', 'You were not'),
          dayEnd(),
        ],
      ]);
      final state = engine.newGame();
      expect(engine.next(state)!.id, 'd');
      final kind = state.copyWith(
        memory: state.memory.copyWith(flags: {'kind'}),
      );
      expect(engine.next(kind)!.id, 'c');
    });

    test('refuses a node that is not next', () {
      final engine = engineOf([
        [say('a', 'One'), say('b', 'Two'), dayEnd()],
      ]);
      final state = engine.newGame();
      final second = engine.story.days['d01']!.node('b')!;
      expect(() => engine.play(state, second), throwsA(isA<IllegalMove>()));
    });

    test('a clue goes on the board and a set changes flags', () {
      final engine = engineOf([
        [
          {'id': 'a', 'type': 'clue', 'clue': 'one', 'thread': 'nandu'},
          {
            'id': 'b',
            'type': 'set',
            'effects': {
              'flags': {'new': true, 'old': false},
              'trust': {'li': 2},
              'vars': {'city': 'chennai'},
            },
          },
          dayEnd(),
        ],
      ]);
      var state = engine.newGame();
      state = state.copyWith(
        memory: state.memory.copyWith(flags: {'old'}, trust: {'li': 1}),
      );
      state = engine.play(state, engine.next(state)!);
      state = engine.play(state, engine.next(state)!);
      expect(state.clues, {'one'});
      expect(state.flags, {'new'});
      expect(state.trust, {'li': 3});
      expect(state.values, {'city': 'chennai'});
    });
  });

  group('choices', () {
    final days = [
      [
        choice('pick', [
          {'text': 'Free.', 'next': 'end'},
          {
            'text': 'Dear.',
            'cost': 3,
            'next': 'x',
            'effects': {
              'trust': {'nandu': 1},
            },
          },
          {'text': 'For the pass.', 'pass': true, 'next': 'end'},
          {
            'text': 'Closed.',
            'if': {'flag': 'never'},
            'lock': 'Be kind first.',
          },
          {
            'text': 'Hidden.',
            'if': {'flag': 'never'},
          },
        ]),
        say('x', 'More'),
        dayEnd(),
      ],
    ];

    test('say why a reply is open or not, and hide the others', () {
      final engine = engineOf(days);
      final state = engine.newGame();
      final node = engine.next(state)! as ChoiceNode;
      expect(
        [for (final option in engine.optionsOf(state, node)) option.access],
        [
          OptionAccess.open,
          OptionAccess.forGems,
          OptionAccess.forPass,
          OptionAccess.locked,
        ],
      );
      final poor = state.copyWith(wallet: const Wallet(gems: 2));
      expect(engine.optionsOf(poor, node)[1].access, OptionAccess.tooExpensive);
      final premium = engine.setPass(state, isActive: true);
      expect(engine.optionsOf(premium, node)[1].access, OptionAccess.open);
      expect(engine.optionsOf(premium, node)[2].access, OptionAccess.open);
    });

    test('cost gems once, even when the day is played again', () {
      final engine = engineOf(days);
      var state = engine.newGame();
      final node = engine.next(state)! as ChoiceNode;
      state = engine.choose(state, node, 1);
      expect(state.wallet.gems, 7);
      expect(state.trust['nandu'], 1);
      expect(engine.next(state)!.id, 'x');

      state = engine.replay(state, 'd01');
      expect(state.wallet.gems, 7);
      expect(state.trust['nandu'], isNull);
      expect(engine.optionsOf(state, node)[1].access, OptionAccess.open);
      state = engine.choose(state, node, 1);
      expect(state.wallet.gems, 7);
    });

    test('never take gems that are not there', () {
      final engine = engineOf(days);
      final poor = engine.newGame(wallet: const Wallet(gems: 2));
      final node = engine.next(poor)! as ChoiceNode;
      for (final closed in [1, 2, 3, 4]) {
        expect(
          () => engine.choose(poor, node, closed),
          throwsA(isA<IllegalMove>()),
          reason: 'option $closed',
        );
      }
      expect(engine.choose(poor, node, 0).wallet.gems, 2);
    });
  });

  group('questions', () {
    final days = [
      [
        {
          'id': 'q',
          'type': 'ask',
          'thread': 'li',
          'at': 1,
          'var': 'name',
          'hint': 'Your first name',
          'max': 5,
          'text': '{name}.',
        },
        dayEnd(),
      ],
    ];

    test('keep the answer', () {
      final engine = engineOf(days);
      final state = engine.newGame();
      final node = engine.next(state)! as AskNode;
      expect(engine.answer(state, node, '  Mira ').values['name'], 'Mira');
    });

    test('refuse an answer that is empty or too long', () {
      final engine = engineOf(days);
      final state = engine.newGame();
      final node = engine.next(state)! as AskNode;
      for (final text in ['', '   ', 'Abcdef']) {
        expect(
          () => engine.answer(state, node, text),
          throwsA(isA<IllegalMove>()),
        );
      }
    });
  });

  group('puzzles', () {
    final days = [
      [
        {
          'id': 'p',
          'type': 'puzzle',
          'thread': 'nandu',
          'at': 1,
          'puzzle': {
            'kind': 'code',
            'title': 'Lock',
            'ask': 'Four digits.',
            'hints': ['Look.'],
            'reward': 1,
            'tries': 2,
            'answer': '1545',
            'done': 'It opens.',
          },
        },
        dayEnd(),
      ],
    ];

    test('give a gem the first time only', () {
      final engine = engineOf(days);
      var state = engine.newGame();
      final node = engine.next(state)! as PuzzleNode;
      state = engine.solve(state, node);
      expect(state.wallet.gems, 11);
      state = engine.solve(engine.replay(state, 'd01'), node);
      expect(state.wallet.gems, 11);
    });

    test('show the answer after enough attempts, without a gem', () {
      final engine = engineOf(days);
      var state = engine.newGame();
      final node = engine.next(state)! as PuzzleNode;
      expect(engine.canShowAnswer(state, node), isFalse);
      expect(
        () => engine.solve(state, node, shown: true),
        throwsA(isA<IllegalMove>()),
      );
      state = engine.miss(engine.miss(engine.readHint(state)));
      expect(state.log!.attempts, 2);
      expect(state.log!.hints, 1);
      expect(engine.canShowAnswer(state, node), isTrue);
      state = engine.solve(state, node, shown: true);
      expect(state.wallet.gems, 10);
      expect(state.log!.events.last.value, answerShown);
      expect(state.log!.attempts, 0, reason: 'the next puzzle starts fresh');
    });
  });

  group('days', () {
    final days = [
      [
        {
          'id': 'a',
          'type': 'set',
          'effects': {
            'flags': {'first': true},
          },
        },
        dayEnd('e1'),
      ],
      [
        {
          'id': 'b',
          'type': 'set',
          'effects': {
            'flags': {'second': true},
          },
        },
        dayEnd('e2'),
      ],
    ];

    GameState finish(StoryEngine engine, GameState state) =>
        playThrough(engine, state, pick: (_) => 0);

    test('open one after the other', () {
      final engine = engineOf(days);
      var state = engine.newGame();
      expect(engine.canBegin(state, 'd02'), isFalse);
      expect(() => engine.begin(state, 'd02'), throwsA(isA<IllegalMove>()));
      state = finish(engine, state);
      state = finish(engine, engine.begin(state, 'd02'));
      expect(state.flags, {'first', 'second'});
      expect(engine.story.dayAfter('d02'), isNull);
    });

    test('playing a day again forgets everything after its morning', () {
      final engine = engineOf(days);
      var state = finish(engine, engine.newGame());
      state = finish(engine, engine.begin(state, 'd02'));
      state = engine.replay(state, 'd02');
      expect(state.flags, {'first'});
      expect(state.logs.keys, ['d01', 'd02']);
      state = engine.replay(state, 'd01');
      expect(state.flags, isEmpty);
      expect(state.logs.keys, ['d01']);
      expect(state.current, 'd01');
    });

    test('an emoji can be put on a message, changed and taken away', () {
      final engine = engineOf(days);
      var state = engine.react(engine.newGame(), 'd01/a', '❤️');
      state = engine.react(state, 'd02/b', '😂');
      expect(state.reactions, {'d01/a': '❤️', 'd02/b': '😂'});
      state = engine.react(state, 'd01/a', '🙏');
      expect(state.reactions['d01/a'], '🙏');
      state = engine.react(state, 'd01/a', '🙏');
      expect(state.reactions.keys, ['d02/b']);
      expect(engine.replay(state, 'd01').reactions, isEmpty);
    });

    test('an ending that was reached stays in the collection', () {
      final engine = engineOf([
        [
          {...dayEnd(), 'ending': 'together', 'title': '2:08'},
        ],
      ]);
      final state = finish(engine, engine.newGame());
      expect(state.endings, {'together'});
      expect(engine.replay(state, 'd01').endings, {'together'});
    });

    test('side stories need the pass and the end of their episode', () {
      final engine = engineOf(days, side: [say('s', 'Before'), dayEnd('es')]);
      var state = finish(engine, engine.newGame());
      expect(engine.canBegin(state, 's01'), isFalse);
      state = finish(engine, engine.begin(state, 'd02'));
      expect(engine.canBegin(state, 's01'), isFalse);
      state = engine.setPass(state, isActive: true);
      expect(engine.canBegin(state, 's01'), isTrue);
      state = finish(engine, engine.begin(state, 's01'));
      final again = engine.replay(state, 'd01');
      expect(again.logs.keys, containsAll(['s01', 'd01']));
      expect(again.logs.containsKey('d02'), isFalse);
    });

    test('a side story can wait while the day goes on', () {
      final engine = engineOf(
        [
          [say('a1', 'One'), say('a2', 'Two'), dayEnd('e1')],
        ],
        side: [say('s', 'Before'), dayEnd('es')],
      );
      var state = engine.setPass(engine.newGame(), isActive: true);
      state = engine.begin(finish(engine, state), 's01');
      state = engine.replay(state, 'd01');
      state = engine.play(state, engine.next(state)!);
      state = engine.begin(state, 's01');
      expect(engine.next(state)!.id, 's');
      state = engine.begin(finish(engine, state), 'd01');
      expect(engine.next(state)!.id, 'a2');
    });
  });

  group('repair', () {
    test('a day whose nodes are gone begins again', () {
      final before = engineOf([
        [say('a', 'One'), say('old', 'Two'), dayEnd()],
      ]);
      var state = before.newGame();
      state = before.play(state, before.next(state)!);
      state = before.play(state, before.next(state)!);
      final after = engineOf([
        [say('a', 'One'), say('new', 'Two'), dayEnd()],
      ]);
      final repaired = after.repair(state);
      expect(after.next(repaired)!.id, 'a');
      expect(repaired.log!.events, isEmpty);
    });

    test('a game that fits is left alone', () {
      final engine = engineOf([
        [say('a', 'One'), dayEnd()],
      ]);
      final state = engine.play(
        engine.newGame(),
        engine.next(engine.newGame())!,
      );
      expect(identical(engine.repair(state), state), isTrue);
    });

    test('a reply that does not exist any more starts the day again', () {
      final engine = engineOf([
        [
          choice('c', [
            {'text': 'Yes', 'next': 'end'},
          ]),
          dayEnd(),
        ],
      ]);
      final state = engine.newGame();
      final broken = state.withLog(
        state.log!.after(const Event('c', '4'), 'end'),
      );
      expect(engine.repair(broken).log!.events, isEmpty);
    });
  });

  group('saving', () {
    test('a game comes back as it was', () {
      final engine = engineOf([
        [
          say('a', 'Hello'),
          choice('c', [
            {'text': 'Yes = no', 'next': 'end'},
          ]),
          dayEnd(),
        ],
      ]);
      var state = engine.newGame();
      state = engine.play(state, engine.next(state)!);
      state = engine.choose(state, engine.next(state)! as ChoiceNode, 0);
      state = engine.markSeen(state, 'nandu', 2);
      state = engine.react(state, 'd01/a', '❤️');
      state = state.copyWith(endings: {'together'});
      final frame = SavedGame.encodeFrame(state);
      final days = {
        for (final log in state.logs.values) log.day: SavedGame.encodeDay(log),
      };
      final back = SavedGame.decode(frame, (day) => days[day])!;
      expect(SavedGame.encodeFrame(back), frame);
      expect(SavedGame.encodeDay(back.log!), days['d01']);
      expect(engine.next(back)!.id, 'end');
    });

    test('a save of another version is not read', () {
      expect(SavedGame.decode('{"version": 1}', (_) => null), isNull);
    });

    test('a broken save says so', () {
      expect(
        () => SavedGame.decode('{', (_) => null),
        throwsA(isA<DataFormatException>()),
      );
      final frame = SavedGame.encodeFrame(
        StoryEngine(
          makeSeason([
            [dayEnd()],
          ]),
        ).newGame(),
      );
      expect(
        () => SavedGame.decode(frame, (_) => null),
        throwsA(isA<DataFormatException>()),
      );
    });

    test('an event keeps an equals sign in its value', () {
      expect(Event.decode('a=b=c').value, 'b=c');
      expect(Event.decode('a').value, isNull);
      expect(const Event('a', 'b=c').encode(), 'a=b=c');
    });
  });
}
