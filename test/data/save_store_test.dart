import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/data/key_value_store.dart';
import 'package:last_seen_207/data/save_game.dart';
import 'package:last_seen_207/data/save_store.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../support/memory_store.dart';

SaveGame saveWith(int gems) => SaveGame(state: GameState(gems: gems));

void main() {
  late MemoryStore memory;
  late SaveStore store;
  setUp(() {
    memory = MemoryStore();
    store = SaveStore(memory);
  });

  test('a new player has no save', () async {
    expect(await store.load(), isNull);
  });

  test('a save comes back exactly as it was', () async {
    final save = SaveGame(
      state: GameState(
        flags: const {'posing_as_karthik': true, 'visits': 2, 'name': 'x'},
        trust: const {'anu': 2, 'dev': -1},
        evidence: const ['ev_one'],
        gems: 7,
        episodes: [
          EpisodeProgress(
            episodeId: 'episode_01',
            nodeId: 'wait',
            resumeAt: DateTime(2027, 1, 5, 2, 30),
            attempts: 2,
            hintsShown: 1,
            events: [
              StoryEvent(
                nodeId: 'a',
                kind: EventKind.reply,
                threadId: 'anu',
                at: DateTime(2027, 1, 5, 2, 7),
                option: 1,
              ),
              StoryEvent(
                nodeId: 'b',
                kind: EventKind.evidence,
                threadId: 'anu',
                at: DateTime(2027, 1, 5, 2, 8),
                evidenceId: 'ev_one',
              ),
            ],
          ),
        ],
      ),
      readCounts: const {'anu': 2},
      evidenceSeen: 1,
    );
    await store.write(save);
    final loaded = await store.load();
    expect(jsonEncode(loaded!.toJson()), jsonEncode(save.toJson()));
    expect(loaded.state.current!.resumeAt, DateTime(2027, 1, 5, 2, 30));
    expect(jsonDecode(memory.values['save']!), containsPair('saveVersion', 1));
  });

  test('writes never overtake each other, and the newest wins', () async {
    memory.writeDelay = const Duration(milliseconds: 5);
    final first = store.write(saveWith(0));
    await Future<void>.delayed(const Duration(milliseconds: 1));
    await Future.wait([
      first,
      for (var i = 1; i < 10; i++) store.write(saveWith(i)),
    ]);
    expect((await store.load())!.state.gems, 9);
    expect(memory.writes, hasLength(2));
  });

  test('a write that fails does not block the next one', () async {
    final failing = _FailingStore();
    final broken = SaveStore(failing);
    await expectLater(broken.write(saveWith(1)), throwsStateError);
    failing.isBroken = false;
    await broken.write(saveWith(2));
    expect((await broken.load())!.state.gems, 2);
  });

  test('a cleared save stays cleared, even during a write', () async {
    memory.writeDelay = const Duration(milliseconds: 5);
    final write = store.write(saveWith(1));
    await store.clear();
    await write;
    expect(await store.load(), isNull);
  });

  group('a save that cannot be read is an error, and is kept', () {
    final broken = {
      'not JSON': '{"saveVersion":',
      'not a save': '[]',
      'without a version': '{"game":{}}',
      'from a newer app': jsonEncode({
        ...saveWith(1).toJson(),
        'saveVersion': SaveGame.currentVersion + 1,
      }),
      'with a missing field': '{"saveVersion":1,"read":{},"game":{"gems":3}}',
    };
    for (final MapEntry(key: name, value: text) in broken.entries) {
      test(name, () async {
        memory.values['save'] = text;
        await expectLater(store.load(), throwsA(isA<DataFormatException>()));
        expect(memory.values['save'], text);
      });
    }
  });

  test('the phone store keeps text across instances', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final KeyValueStore first = PreferencesStore();
    await first.write('save', 'text');
    expect(await PreferencesStore().read('save'), 'text');
    await first.remove('save');
    expect(await PreferencesStore().read('save'), isNull);
  });
}

/// Fails at once, without waiting for anything.
class _FailingStore extends MemoryStore {
  bool isBroken = true;

  @override
  Future<void> write(String key, String value) {
    if (isBroken) throw StateError('disk full');
    return super.write(key, value);
  }
}
