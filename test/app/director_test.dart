import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/app/director.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/engine/tempo.dart';
import 'package:last_seen_207/engine/transcript.dart';

import '../support/season_files.dart';

void main() {
  late List<GameState> saved;
  late List<Moment> moments;

  /// A director whose story is running, with the chat of Nandu open. It stops
  /// when the test is over.
  Future<Director> direct(
    WidgetTester tester,
    List<List<Map<String, Object?>>> days, {
    String? open = 'nandu',
    List<Map<String, Object?>>? side,
    GameState? state,
  }) async {
    final engine = StoryEngine(makeSeason(days, side: side));
    saved = [];
    moments = [];
    final director = Director(
      engine: engine,
      state: state ?? engine.newGame(),
      onSave: saved.add,
    );
    await tester.pumpWidget(_Owner(director));
    director.moments.listen(moments.add);
    if (open != null) director.enter(open);
    director.resume();
    return director;
  }

  List<String> textsIn(Director director, String chat) => [
    for (final entry in director.transcript.chats[chat]?.entries ?? <Entry>[])
      if (entry is MessageEntry) entry.text,
  ];

  Future<void> wait(WidgetTester tester, int directors) =>
      tester.pump(Duration(seconds: directors));

  testWidgets('somebody types before a message arrives', (tester) async {
    final director = await direct(tester, [
      [say('a', 'Are you there?'), dayEnd()],
    ]);
    expect(textsIn(director, 'nandu'), isEmpty);
    await tester.pump(const Duration(milliseconds: 500));
    expect(director.activity!.person, 'nandu');
    expect(director.activity!.doing, Doing.typing);
    expect(director.activity!.chat, 'nandu');
    await wait(tester, 5);
    expect(textsIn(director, 'nandu'), ['Are you there?']);
    expect(moments.single, isA<Arrived>());
    expect((moments.single as Arrived).isHere, isTrue);
  });

  testWidgets('a tap brings the next message at once', (tester) async {
    final director = await direct(tester, [
      [
        say('a', 'One'),
        say('b', 'Two', more: {'pace': 'hes'}),
        dayEnd(),
      ],
    ]);
    director.hurry();
    expect(textsIn(director, 'nandu'), ['One']);
    director.hurry();
    expect(textsIn(director, 'nandu'), ['One', 'Two']);
    director.hurry();
    expect(director.waiting, Waiting.dayEnd);
    director.hurry();
    expect(director.waiting, Waiting.dayEnd);
  });

  testWidgets('the words of the player appear in the field first', (
    tester,
  ) async {
    final director = await direct(tester, [
      [say('a', 'I am here.', from: 'me'), dayEnd()],
    ]);
    await tester.pump(const Duration(milliseconds: 400));
    expect(director.activity!.person, isNull);
    expect(director.activity!.draft, 'I am here.');
    await wait(tester, 4);
    expect(textsIn(director, 'nandu'), ['I am here.']);
    expect(moments.single, isA<Sent>());
  });

  testWidgets('the first message of another chat arrives, the rest waits', (
    tester,
  ) async {
    final director = await direct(tester, [
      [
        say('a', 'Hello'),
        say('b', 'Kanna?', chat: 'amma', from: 'amma'),
        say('c', 'Did you eat?', chat: 'amma', from: 'amma'),
        dayEnd(),
      ],
    ]);
    for (var second = 0; second < 30; second++) {
      await wait(tester, 1);
    }
    expect(textsIn(director, 'amma'), ['Kanna?']);
    expect((moments.last as Arrived).isHere, isFalse);
    expect(director.waiting, Waiting.chat);
    expect(director.waitingChat, 'amma');
    expect(director.unseen('amma'), 1);

    director
      ..leave('nandu')
      ..enter('amma');
    expect(director.unseen('amma'), 0);
    await wait(tester, 5);
    expect(textsIn(director, 'amma'), ['Kanna?', 'Did you eat?']);
  });

  testWidgets('what the player has to say waits for the chat', (tester) async {
    final director = await direct(tester, [
      [say('a', 'Appa?', chat: 'appa', from: 'me'), dayEnd()],
    ]);
    await wait(tester, 10);
    expect(director.waitingChat, 'appa');
    expect(textsIn(director, 'appa'), isEmpty);
  });

  testWidgets('leaving a chat stops the story, coming back goes on', (
    tester,
  ) async {
    final director = await direct(tester, [
      [say('a', 'One'), say('b', 'Two'), dayEnd()],
    ]);
    director
      ..hurry()
      ..leave('nandu');
    await wait(tester, 20);
    expect(textsIn(director, 'nandu'), ['One']);
    expect(director.waitingChat, 'nandu');
    director.enter('nandu');
    await wait(tester, 5);
    expect(textsIn(director, 'nandu'), ['One', 'Two']);
  });

  testWidgets('quiet messages need no time and no open chat', (tester) async {
    final director = await direct(tester, [
      [
        say('a', 'Old news', chat: 'amma', from: 'amma', more: {'quiet': true}),
        say('b', 'Hello'),
        dayEnd(),
      ],
    ]);
    expect(textsIn(director, 'amma'), ['Old news']);
    expect(director.unseen('amma'), 1);
    expect(moments, isEmpty);
    await wait(tester, 5);
    expect(textsIn(director, 'nandu'), ['Hello']);
  });

  testWidgets('nothing happens while the app is in the background', (
    tester,
  ) async {
    final director = await direct(tester, [
      [say('a', 'One'), dayEnd()],
    ]);
    await tester.pump(const Duration(milliseconds: 500));
    director.pause();
    expect(director.activity, isNull);
    await wait(tester, 20);
    expect(textsIn(director, 'nandu'), isEmpty);
    director.resume();
    await wait(tester, 5);
    expect(textsIn(director, 'nandu'), ['One']);
  });

  testWidgets('replies come after a short pause and go on with the story', (
    tester,
  ) async {
    final director = await direct(tester, [
      [
        choice('c', [
          {'text': 'Yes.', 'next': 'y'},
          {'text': 'No.', 'next': 'n'},
        ]),
        say('y', 'Good.', more: {'next': 'end'}),
        say('n', 'Oh.'),
        dayEnd(),
      ],
    ]);
    expect(director.waiting, Waiting.nothing);
    await wait(tester, 1);
    expect(director.waiting, Waiting.reply);
    director.choose(1);
    expect(textsIn(director, 'nandu'), ['No.']);
    await wait(tester, 5);
    expect(textsIn(director, 'nandu'), ['No.', 'Oh.']);
  });

  testWidgets('the player types a name', (tester) async {
    final director = await direct(tester, [
      [
        {
          'id': 'q',
          'type': 'ask',
          'thread': 'nandu',
          'at': 1,
          'var': 'name',
          'hint': 'Your first name',
          'max': 20,
          'text': '{name}.',
        },
        say('b', 'Hello, {name}.'),
        dayEnd(),
      ],
    ]);
    await wait(tester, 1);
    expect(director.waiting, Waiting.answer);
    director.answer('Mira');
    await wait(tester, 5);
    expect(textsIn(director, 'nandu'), ['Mira.', 'Hello, Mira.']);
  });

  testWidgets('a call goes line by line, as fast as the screen says', (
    tester,
  ) async {
    Map<String, Object?> line(String id, String text) => {
      'id': id,
      'type': 'line',
      'thread': 'nandu',
      'at': 1,
      'from': 'nandu',
      'text': text,
      'audio': 'x',
    };
    final director = await direct(tester, open: null, [
      [
        {
          'id': 'call',
          'type': 'call',
          'thread': 'nandu',
          'at': 1,
          'from': 'nandu',
        },
        line('l1', 'Hello?'),
        choice('c', [
          {'text': 'I am here.'},
        ]),
        line('l2', 'Good.'),
        {'id': 'h', 'type': 'hangup', 'thread': 'nandu', 'at': 30},
        say('after', 'Thank you.'),
        dayEnd(),
      ],
    ]);
    await wait(tester, 2);
    expect(director.waiting, Waiting.call);
    expect(director.node, isA<CallNode>());
    director.pickUp();
    expect(director.call, isNotNull);
    expect((director.node! as LineNode).text, 'Hello?');
    await wait(tester, 30);
    expect((director.node! as LineNode).text, 'Hello?');
    director.finishCallPart();
    expect(director.waiting, Waiting.reply);
    director.choose(0);
    expect((director.node! as LineNode).text, 'Good.');
    director
      ..finishCallPart()
      ..finishCallPart();
    expect(director.call, isNull);
    final call =
        director.transcript.chats['nandu']!.entries.single as CallEntry;
    expect(call.lines.map((line) => line.text), [
      'Hello?',
      'I am here.',
      'Good.',
    ]);
    expect(call.end!.difference(call.time), const Duration(seconds: 29));
  });

  testWidgets('a game that was closed during a call goes on in the call', (
    tester,
  ) async {
    final days = [
      [
        {
          'id': 'call',
          'type': 'call',
          'thread': 'nandu',
          'at': 1,
          'from': 'nandu',
        },
        {
          'id': 'l1',
          'type': 'line',
          'thread': 'nandu',
          'at': 1,
          'from': 'nandu',
          'text': 'Hello?',
          'audio': 'x',
        },
        {'id': 'h', 'type': 'hangup', 'thread': 'nandu', 'at': 30},
        dayEnd(),
      ],
    ];
    final first = await direct(tester, days, open: null);
    await wait(tester, 2);
    first.pickUp();
    final again = await direct(tester, days, open: null, state: saved.last);
    expect(again.call, isNotNull);
    expect(again.waiting, Waiting.call);
    expect(again.node, isA<LineNode>());
  });

  testWidgets('2:07 waits for the screen, wherever the player is', (
    tester,
  ) async {
    final director = await direct(tester, open: 'amma', [
      [
        {
          'id': 'w',
          'type': 'window',
          'open': true,
          'thread': 'appa',
          'at': 7620,
        },
        say('a', 'SAFE?', chat: 'appa', from: 'appa'),
        {
          'id': 'x',
          'type': 'window',
          'open': false,
          'thread': 'appa',
          'at': 7800,
        },
        dayEnd(),
      ],
    ]);
    await wait(tester, 3);
    expect(director.waiting, Waiting.window);
    expect(director.isWindowOpen, isFalse);
    director
      ..leave('amma')
      ..enter('appa')
      ..openWindow();
    expect(director.isWindowOpen, isTrue);
    await wait(tester, 5);
    expect(textsIn(director, 'appa'), ['SAFE?']);
    await wait(tester, 5);
    expect(director.isWindowOpen, isFalse);
  });

  testWidgets('a puzzle waits, and counts for tonight', (tester) async {
    final director = await direct(tester, [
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
            'tries': 1,
            'answer': '1545',
            'done': 'It opens.',
          },
        },
        say('a', 'You did it!'),
        dayEnd(),
      ],
    ]);
    await wait(tester, 2);
    expect(director.waiting, Waiting.puzzle);
    expect(director.solvedTonight, 0);
    expect(director.canShowAnswer, isFalse);
    director.miss();
    expect(director.canShowAnswer, isTrue);
    director.solve();
    expect(director.solvedTonight, 1);
    await wait(tester, 5);
    expect(textsIn(director, 'nandu'), ['You did it!']);
  });

  testWidgets('a missed call arrives anywhere', (tester) async {
    await direct(tester, open: null, [
      [
        {
          'id': 'm',
          'type': 'missed',
          'thread': 'amma',
          'at': 1,
          'from': 'amma',
          'video': false,
        },
        dayEnd(),
      ],
    ]);
    await wait(tester, 2);
    final arrived = moments.single as Arrived;
    expect(arrived.chat, 'amma');
    expect((arrived.entry as CallEntry).isMissed, isTrue);
  });

  testWidgets('after a day begins again its messages are new', (tester) async {
    final director = await direct(tester, [
      [say('a', 'One'), say('b', 'Two'), dayEnd()],
    ]);
    director
      ..hurry()
      ..hurry()
      ..leave('nandu')
      ..replay('d01')
      ..hurry();
    expect(textsIn(director, 'nandu'), ['One']);
    expect(director.unseen('nandu'), 1);
  });

  testWidgets('every change is saved', (tester) async {
    final director = await direct(tester, [
      [say('a', 'One'), dayEnd()],
      [say('b', 'Two'), dayEnd()],
    ]);
    director.hurry();
    expect(saved.last.log!.events.single.node, 'a');
    director
      ..hurry()
      ..finishDay();
    expect(director.waiting, Waiting.finished);
    expect(director.nextDay, 'd02');
    director.begin('d02');
    expect(saved.last.current, 'd02');
    director
      ..setPass(isActive: true)
      ..addGems(20);
    expect(saved.last.wallet.gems, 30);
    expect(saved.last.wallet.hasPass, isTrue);
  });

  testWidgets('the whole season can be played', (tester) async {
    final engine = StoryEngine(realSeason);
    final pick = randomPick(7);
    final director = Director(
      engine: engine,
      state: engine.setPass(engine.newGame(), isActive: true),
      onSave: (_) {},
    );
    await tester.pumpWidget(_Owner(director));
    director.resume();
    final waits = <Waiting>{};
    for (final episode in realSeason.episodes) {
      for (final day in [...episode.days, ...episode.sides]) {
        if (day != 'd01') director.begin(day);
        for (var step = 0; director.waiting != Waiting.finished; step++) {
          expect(step, lessThan(3000), reason: 'stuck at ${director.node?.id}');
          waits.add(director.waiting);
          switch (director.waiting) {
            case Waiting.nothing:
              director.hurry();
            case Waiting.chat:
              final chat = director.waitingChat!;
              if (director.openChat case final open?) director.leave(open);
              director.enter(chat);
            case Waiting.reply:
              final node = director.node! as ChoiceNode;
              final open = [
                for (final option in engine.optionsOf(director.state, node))
                  if (option.access == OptionAccess.open) option,
              ];
              director.choose(open[pick(open)].index);
            case Waiting.answer:
              director.answer('Arun');
            case Waiting.puzzle:
              director.solve();
            case Waiting.call:
              if (director.call == null) {
                director.pickUp();
              } else {
                director.finishCallPart();
              }
            case Waiting.window:
              final chat = director.node!.chat!;
              if (director.openChat case final open?) director.leave(open);
              director
                ..enter(chat)
                ..openWindow();
            case Waiting.dayEnd:
              director.finishDay();
            case Waiting.finished:
              break;
          }
        }
        expect(director.isWindowOpen, isFalse, reason: 'after $day');
        expect(director.call, isNull, reason: 'after $day');
      }
    }
    expect(waits, Waiting.values.toSet()..remove(Waiting.finished));
  });
}

/// Stops [director] when the test takes the screen down.
class _Owner extends StatefulWidget {
  const _Owner(this.director);

  final Director director;

  @override
  State<_Owner> createState() => _OwnerState();
}

class _OwnerState extends State<_Owner> {
  @override
  void dispose() {
    widget.director.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
