import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/app/story_player.dart';
import 'package:last_seen_207/data/save_game.dart';
import 'package:last_seen_207/data/save_store.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/story_engine.dart';

import '../support/harness.dart';
import '../support/memory_store.dart';
import '../support/story_files.dart';

void main() {
  late MemoryStore store;
  setUp(() => store = MemoryStore());

  Future<StoryPlayer> makePlayer(
    WidgetTester tester,
    Map<String, Object?> nodes, {
    SaveGame? save,
    TesterClock? clock,
    MemoryStore? memory,
  }) async {
    final player = StoryPlayer(
      engine: StoryEngine(
        story: makeStory(nodes),
        clock: clock ?? TesterClock(tester),
      ),
      saves: SaveStore(memory ?? store),
      save: save,
    );
    await tester.pumpWidget(_Owner(key: ValueKey(player), player: player));
    return player;
  }

  final twoLines = {
    'start': message('Hello', next: 'more'),
    'more': message('x' * 50, next: 'end', from: 'dev', thread: 'dev'),
    'end': end(),
  };

  testWidgets('someone types before a message arrives', (tester) async {
    final player = await makePlayer(tester, twoLines);
    player
      ..resume()
      ..begin();
    expect(player.typing, isNull);
    await tester.pump(Pauses.beforeSystemLine);
    expect(player.typing!.threadId, 'anu');
    expect(player.threads, isEmpty);
    await tester.pump(const Duration(milliseconds: 600));
    expect(player.typing, isNull);
    expect(player.entriesOf('anu'), hasLength(1));

    await tester.pump(Pauses.toRead('Hello'));
    expect(player.typing!.threadId, 'dev');
    await tester.pump(const Duration(milliseconds: 1799));
    expect(player.entriesOf('dev'), isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(player.entriesOf('dev'), hasLength(1));
    expect(player.status, isA<Ended>());
  });

  testWidgets('every step is saved', (tester) async {
    (await makePlayer(tester, twoLines))
      ..resume()
      ..begin();
    await tester.pump();
    expect(readSave(store.values['save']!).state.current!.nodeId, 'start');
    await tester.pump(const Duration(seconds: 2));
    expect(readSave(store.values['save']!).state.current!.nodeId, 'more');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 5));
    expect(readSave(store.values['save']!).state.current!.nodeId, 'end');
  });

  testWidgets('the story holds while the app is in the background', (
    tester,
  ) async {
    final player = await makePlayer(tester, twoLines);
    player
      ..resume()
      ..begin();
    await tester.pump(Pauses.beforeSystemLine);
    expect(player.typing, isNotNull);
    player.pause();
    expect(player.typing, isNull);
    await tester.pump(const Duration(hours: 1));
    expect(player.entriesOf('anu'), isEmpty);
    player.resume();
    await tester.pump(Pauses.beforeSystemLine);
    await tester.pump(const Duration(milliseconds: 600));
    expect(player.entriesOf('anu'), hasLength(1));
  });

  testWidgets('a chat that is open is read, others are not', (tester) async {
    final player = await makePlayer(tester, twoLines);
    player
      ..resume()
      ..begin()
      ..openThread('anu');
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    final unread = {
      for (final summary in player.threads) summary.thread.id: summary.unread,
    };
    expect(unread, {'dev': 1, 'anu': 0});
    expect(player.threads.first.thread.id, 'dev');
    player.openThread('dev');
    expect(player.threads.first.unread, 0);
  });

  testWidgets('a message that arrives after a chat was left is unread', (
    tester,
  ) async {
    final player = await makePlayer(tester, {
      'start': message('One', next: 'two'),
      'two': message('Two', next: 'end'),
      'end': end(),
    });
    player
      ..resume()
      ..begin()
      ..openThread('anu');
    await tester.pump(Pauses.beforeSystemLine);
    await tester.pump(const Duration(milliseconds: 600));
    expect(player.threads.single.unread, 0);
    player.closeThread('anu');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(player.threads.single.unread, 1);
  });

  testWidgets('a chat stays open until its last screen is closed', (
    tester,
  ) async {
    final player = await makePlayer(tester, twoLines);
    player
      ..begin()
      ..openThread('anu')
      ..openThread('anu')
      ..closeThread('anu');
    expect(player.isOpen('anu'), isTrue);
    player
      ..openThread('dev')
      ..closeThread('anu');
    expect(player.isOpen('dev'), isTrue);
    player.closeThread('dev');
    expect(player.isOpen('dev'), isFalse);
  });

  testWidgets('the inbox shows what was said last, not a note', (tester) async {
    final player = await makePlayer(tester, {
      'start': message('She is fine.', next: 'clue'),
      'clue': {'type': 'evidence', 'evidenceId': 'ev_one', 'next': 'end'},
      'end': end(),
    });
    player
      ..resume()
      ..begin();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(player.entriesOf('anu'), hasLength(2));
    expect(player.threads.single.last.event.nodeId, 'start');
  });

  testWidgets('a wait that ended while the app was closed goes on', (
    tester,
  ) async {
    final nodes = {
      'start': {
        'type': 'wait',
        'seconds': 3600,
        'label': 'Gone',
        'next': 'back',
      },
      'back': message('Back', next: 'end'),
      'end': end(),
    };
    final clock = TesterClock(tester);
    final first = await makePlayer(tester, nodes, clock: clock);
    first
      ..resume()
      ..begin();
    await tester.pump(const Duration(minutes: 1));
    expect(first.status, isA<Waiting>());
    first.pause();
    await tester.pump(const Duration(hours: 2));

    final second = await makePlayer(
      tester,
      nodes,
      clock: clock,
      save: readSave(store.values['save']!),
    );
    second.resume();
    await tester.pump(Pauses.beforeSystemLine);
    await tester.pump(const Duration(seconds: 1));
    expect(second.entriesOf('anu').single.event.nodeId, 'back');
  });

  testWidgets('a failed save is noticed, and so is the next good one', (
    tester,
  ) async {
    final full = _FullStore();
    final player = await makePlayer(tester, twoLines, memory: full);
    player.begin();
    await tester.pump();
    expect(player.saveFailed, isTrue);
    full.isFull = false;
    player.addTestGems(1);
    await tester.pump();
    expect(player.saveFailed, isFalse);
  });

  testWidgets('a reset deletes everything', (tester) async {
    final player = await makePlayer(tester, twoLines);
    player
      ..resume()
      ..begin();
    await tester.pump(const Duration(seconds: 2));
    await player.reset();
    await tester.pump(const Duration(seconds: 10));
    expect(player.hasBegun, isFalse);
    expect(player.threads, isEmpty);
    expect(store.values, isEmpty);
  });

  test('a reply knows its words, and a line knows its sender', () {
    final story = makeStory({
      'start': {
        'type': 'choice',
        'thread': 'anu',
        'options': [
          {'text': 'Yes', 'next': 'end'},
          {'text': 'No', 'next': 'end'},
        ],
      },
      'end': end(),
    });
    final episode = story.episodes.single;
    final entry = ChatEntry(
      event: StoryEvent(
        nodeId: 'start',
        kind: EventKind.reply,
        threadId: 'anu',
        at: DateTime(2027),
        option: 1,
      ),
      node: episode.nodes['start']!,
      episode: episode,
    );
    expect(entry.reply, 'No');
    expect(entry.from, isNull);
  });
}

/// Disposes the player together with the widget tree.
class _Owner extends StatefulWidget {
  const _Owner({super.key, required this.player});

  final StoryPlayer player;

  @override
  State<_Owner> createState() => _OwnerState();
}

class _OwnerState extends State<_Owner> {
  @override
  void dispose() {
    widget.player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}

class _FullStore extends MemoryStore {
  bool isFull = true;

  @override
  Future<void> write(String key, String value) {
    if (isFull) throw StateError('disk full');
    return super.write(key, value);
  }
}
