import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/engine/transcript.dart';

import '../support/season_files.dart';

/// Every text in a transcript, for looking at what the player reads.
Iterable<String> textsOf(Transcript transcript) sync* {
  for (final chat in transcript.chats.values) {
    yield chat.title;
    for (final entry in chat.entries) {
      switch (entry) {
        case MessageEntry(:final text, :final node):
          yield text;
          if (node case DocNode(:final title)) yield title;
        case NoteEntry(:final text):
          yield text;
        case CallEntry(:final lines):
          yield* lines.map((line) => line.text);
        case ClueEntry(:final clue):
          yield clue.title;
          yield clue.text;
        case PuzzleEntry() || WindowEntry():
          break;
      }
    }
  }
  for (final facts in transcript.facts.values) {
    yield* facts;
  }
  for (final thread in transcript.threads) {
    yield thread.link.text;
  }
}

void main() {
  final engine = StoryEngine(realSeason);

  /// Plays every day, and with the pass every side story too.
  GameState playSeason(
    int seed, {
    bool hasPass = false,
    void Function(Node, GameState)? onNode,
    void Function(GameState)? onDayEnd,
  }) {
    var state = engine.newGame();
    if (hasPass) state = engine.setPass(state, isActive: true);
    final pick = randomPick(seed);
    final ids = [
      for (final episode in realSeason.episodes) ...[
        ...episode.days,
        if (hasPass) ...episode.sides,
      ],
    ];
    for (final id in ids) {
      state = playThrough(
        engine,
        engine.begin(state, id),
        pick: pick,
        onNode: onNode,
      );
      onDayEnd?.call(state);
    }
    return state;
  }

  test('there are five episodes of three days, and six side stories', () {
    expect(realSeason.episodes, hasLength(5));
    expect(realSeason.mainDays, hasLength(15));
    for (final episode in realSeason.episodes) {
      expect(episode.days, hasLength(3));
      expect(episode.sides, isNotEmpty);
    }
    expect(realSeason.days, hasLength(21));
  });

  test('every path ends, and gems never go below zero', () {
    for (var seed = 0; seed < 25; seed++) {
      final state = playSeason(
        seed,
        hasPass: seed.isOdd,
        onNode: (_, state) =>
            expect(state.wallet.gems, greaterThanOrEqualTo(0)),
      );
      expect(state.logs.values.every((log) => log.isFinished), isTrue);
      expect(state.logs, hasLength(seed.isOdd ? 21 : 15));
    }
  });

  test('three puzzles open the 2:07 chat on every day', () {
    for (var seed = 0; seed < 10; seed++) {
      var solved = 0;
      var windows = 0;
      playSeason(
        seed,
        onNode: (node, _) {
          if (node is PuzzleNode) solved++;
          if (node case WindowNode(isOpening: true)) {
            windows++;
            expect(solved, 3, reason: 'before ${node.id}');
          }
        },
        onDayEnd: (_) {
          expect(solved, 3);
          solved = 0;
        },
      );
      expect(windows, greaterThanOrEqualTo(12));
    }
  });

  test('the transcript grows in the same way as it is put together', () {
    for (final seed in [3, 4]) {
      var state = engine.newGame();
      final pick = randomPick(seed);
      for (final id in realSeason.mainDays) {
        state = engine.begin(state, id);
        final grown = Transcript(realSeason, state);
        state = playThrough(
          engine,
          state,
          pick: pick,
          onNode: (_, state) => grown.add(state.log!.events.last, state),
        );
        final whole = Transcript(realSeason, state);
        expect(textsOf(grown), textsOf(whole));
        expect(grown.order, whole.order);
      }
    }
  });

  test('no word in braces is left in any text', () {
    for (var seed = 0; seed < 12; seed++) {
      final state = playSeason(seed);
      final transcript = Transcript(realSeason, state);
      for (final text in textsOf(transcript)) {
        expect(text, isNot(contains('{')));
        expect(text, isNot(contains('}')));
        expect(text, isNot(contains('null')));
      }
    }
  });

  test('side stories have chats of their own', () {
    final state = playSeason(1, hasPass: true);
    final main = Transcript(realSeason, engine.begin(state, 'd15'));
    final side = Transcript(realSeason, engine.begin(state, 's01'));
    expect(main.side, isNull);
    expect(side.side, 's01');
    expect(side.chats, hasLength(1));
    expect(main.chats.length, greaterThan(15));
    // What is known about people stays the same everywhere.
    expect(side.facts, main.facts);
  });

  test('a stranger has no face, and a side story knows the new name', () {
    final start = engine.newGame();
    final first = playThrough(
      engine,
      start,
      pick: randomPick(1),
      stop: (node) => node is ChoiceNode && node.chat == 'li',
    );
    final stranger = Transcript(realSeason, first).chats['li']!;
    expect(stranger.title, startsWith('+44'));
    expect(stranger.face, isNull);

    final state = playSeason(1, hasPass: true);
    final side = Transcript(realSeason, engine.begin(state, 's06'));
    expect(side.chats['families']!.title, 'Home');
    expect(side.chats['amma']!.face, 'amma');
  });

  test('messages to Appa arrive on day 11, and not before', () {
    Ticks? ticksAfter(int days) {
      var state = engine.newGame();
      for (final id in realSeason.mainDays.take(days)) {
        state = playThrough(
          engine,
          engine.begin(state, id),
          pick: randomPick(2),
        );
      }
      return Transcript(realSeason, state).chats['appa']?.ticks;
    }

    expect(ticksAfter(10), Ticks.sent);
    expect(ticksAfter(11), Ticks.delivered);
  });

  test('every picture that is shown has a description', () {
    for (final day in realSeason.days.values) {
      for (final node in day.nodes) {
        final picture = switch (node) {
          PhotoNode(:final picture) => picture,
          CallNode(:final picture) => picture,
          PuzzleNode(:final puzzle) => puzzle.text.picture,
          CallPartNode(:final shown) => shown?.picture,
          _ => null,
        };
        if (picture != null) {
          expect(realSeason.pictures, contains(picture), reason: node.id);
        }
      }
    }
  });
}
