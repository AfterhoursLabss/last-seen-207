import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/data/game_store.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/story_engine.dart';

import '../support/memory_store.dart';
import '../support/season_files.dart';

void main() {
  final engine = StoryEngine(
    makeSeason([
      [say('a', 'One'), dayEnd('e1')],
      [say('b', 'Two'), dayEnd('e2')],
    ]),
  );

  GameState step(GameState state) => engine.play(state, engine.next(state)!);

  test('without a save there is no game', () async {
    expect(await GameStore(MemoryStore()).load(), isNull);
  });

  test('a game comes back in a new store', () async {
    final memory = MemoryStore();
    var state = step(engine.newGame());
    await GameStore(memory).save(state);
    state = (await GameStore(memory).load())!;
    expect(engine.next(state)!.id, 'e1');
  });

  test('a message writes only its own day', () async {
    final memory = MemoryStore();
    final store = GameStore(memory);
    var state = engine.begin(step(step(engine.newGame())), 'd02');
    await store.save(state);
    memory.writtenKeys.clear();
    state = step(state);
    await store.save(state);
    expect(memory.writtenKeys, ['game_d02', 'game']);
  });

  test('a day that is played again leaves nothing behind', () async {
    final memory = MemoryStore();
    final store = GameStore(memory);
    var state = engine.begin(step(step(engine.newGame())), 'd02');
    await store.save(state);
    expect(memory.values.keys, contains('game_d02'));
    state = engine.replay(state, 'd01');
    await store.save(state);
    expect(memory.values.keys, isNot(contains('game_d02')));
    expect((await GameStore(memory).load())!.logs.keys, ['d01']);
  });

  test('only the newest of several changes is written', () async {
    final memory = MemoryStore();
    final store = GameStore(memory);
    final first = engine.newGame();
    final second = step(first);
    final third = step(second);
    await Future.wait([
      store.save(first),
      store.save(second),
      store.save(third),
    ]);
    expect(memory.writtenKeys, ['game_d01', 'game']);
    expect((await GameStore(memory).load())!.logs['d01']!.isFinished, isTrue);
  });

  test('clearing deletes the game and its days', () async {
    final memory = MemoryStore();
    await GameStore(memory).save(engine.newGame());
    await GameStore(memory).clear();
    expect(memory.values, isEmpty);
  });

  test('a broken save is reported and can be cleared', () async {
    final memory = MemoryStore()..values['game'] = 'x';
    await expectLater(
      GameStore(memory).load(),
      throwsA(isA<DataFormatException>()),
    );
    expect(memory.values, isNotEmpty);
    await GameStore(memory).clear();
    expect(memory.values, isEmpty);
  });
}
