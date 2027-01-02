import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/story_node.dart';

import '../support/story_files.dart';

Matcher failsWith(String text) => throwsA(
  isA<DataFormatException>().having(
    (e) => e.message,
    'message',
    contains(text),
  ),
);

void main() {
  test('all 13 node types are read', () {
    final story = makeStory(
      {
        'start': {'type': 'system', 'thread': 'anu', 'text': 'x', 'next': 'b'},
        'b': message('x', next: 'c'),
        'c': {
          'type': 'voice',
          'from': 'anu',
          'thread': 'anu',
          'clip': 'clip',
          'durationSec': 16,
          'transcript': 'x',
          'next': 'd',
        },
        'd': {
          'type': 'image',
          'from': 'anu',
          'thread': 'anu',
          'asset': 'asset',
          'alt': 'x',
          'next': 'e',
        },
        'e': {
          'type': 'call',
          'from': 'dev',
          'thread': 'dev',
          'kind': 'video',
          'clip': 'call',
          'durationSec': 20,
          'lines': ['x', 'y'],
          'next': 'f',
        },
        'f': {
          'type': 'choice',
          'thread': 'anu',
          'options': [
            {'text': 'x', 'next': 'g'},
            {'text': 'y', 'next': 'g'},
          ],
        },
        'g': {'type': 'wait', 'seconds': 5, 'label': 'x', 'next': 'h'},
        'h': {'type': 'evidence', 'evidenceId': 'ev_one', 'next': 'i'},
        'i': {'type': 'set', 'effects': <String, Object?>{}, 'next': 'j'},
        'j': {
          'type': 'branch',
          'cases': [
            {
              'if': {'flag': 'x'},
              'next': 'k',
            },
          ],
          'else': 'k',
        },
        'k': {
          'type': 'puzzle',
          'puzzleId': 'p_one',
          'onSolved': 'l',
          'onSkipped': 'l',
        },
        'l': {'type': 'jump', 'to': 'm'},
        'm': end(),
      },
      puzzles: {
        'p_one': {
          'type': 'code',
          'title': 'x',
          'prompt': 'x',
          'answers': ['x'],
          'hints': <Object?>[],
          'hintCostGems': 0,
          'skipAfterAttempts': 1,
        },
      },
    );
    final nodes = story.episodes.single.nodes;
    expect(nodes.values.map((node) => node.runtimeType).toSet(), hasLength(13));
    expect((nodes['e']! as CallNode).isVideo, isTrue);
    expect((nodes['c']! as VoiceNode).duration, const Duration(seconds: 16));
  });

  group('a broken story says what is wrong', () {
    test('a missing field', () {
      expect(
        () => makeStory({
          'start': {'type': 'system', 'thread': 'anu', 'next': 'end'},
          'end': end(),
        }),
        failsWith('start.text'),
      );
    });

    test('a link to nowhere', () {
      expect(
        () => makeStory({'start': message('x', next: 'gone')}),
        failsWith('"gone"'),
      );
    });

    test('an unknown node type', () {
      expect(
        () => makeStory({
          'start': {'type': 'dance'},
        }),
        failsWith('dance'),
      );
    });

    test('an unknown puzzle', () {
      expect(
        () => makeStory({
          'start': {
            'type': 'puzzle',
            'puzzleId': 'p_gone',
            'onSolved': 'end',
            'onSkipped': 'end',
          },
          'end': end(),
        }),
        failsWith('p_gone'),
      );
    });

    test('an unknown character, thread or clue', () {
      expect(
        () => makeStory({
          'start': message('x', from: 'bob', next: 'end'),
          'end': end(),
        }),
        failsWith('"bob"'),
      );
      expect(
        () => makeStory({
          'start': message('x', thread: 'attic', next: 'end'),
          'end': end(),
        }),
        failsWith('"attic"'),
      );
      expect(
        () => makeStory({
          'start': {'type': 'evidence', 'evidenceId': 'ev_x', 'next': 'end'},
          'end': end(),
        }),
        failsWith('"ev_x"'),
      );
    });

    test('a colour that is not a colour', () {
      expect(
        () => Character.fromJson(
          'anu',
          JsonReader(const {
            'name': 'Anu',
            'short': 'Anu',
            'color': 'red',
          }, 'anu'),
        ),
        failsWith('color'),
      );
    });

    test('no episodes at all', () {
      expect(
        () => Story.fromJson(
          characters: const <String, Object?>{},
          threads: const <String, Object?>{},
          evidence: const <String, Object?>{},
          episodes: const {},
        ),
        failsWith('no episodes'),
      );
    });
  });
}
