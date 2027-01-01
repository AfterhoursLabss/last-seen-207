import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/data/clip_player.dart';
import 'package:last_seen_207/data/media_resolver.dart';
import 'package:last_seen_207/engine/story_node.dart';

import '../support/fake_bundle.dart';
import '../support/fake_clip_player.dart';
import '../support/story_files.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('finds files that are bundled, and says so when they are not', () async {
    final story = makeStory({
      'start': {
        'type': 'voice',
        'from': 'anu',
        'thread': 'anu',
        'clip': 'clip_1',
        'durationSec': 3,
        'transcript': 'Hi',
        'next': 'photo',
      },
      'photo': {
        'type': 'image',
        'from': 'anu',
        'thread': 'anu',
        'asset': 'photo_1',
        'alt': 'A gate.',
        'next': 'call',
      },
      'call': {
        'type': 'call',
        'from': 'anu',
        'thread': 'anu',
        'kind': 'video',
        'clip': 'call_1',
        'durationSec': 3,
        'lines': ['Hi'],
        'next': 'end',
      },
      'end': end(),
    });
    final nodes = story.episodes.single.nodes;
    final voice = nodes['start']! as VoiceNode;
    final photo = nodes['photo']! as ImageNode;
    final call = nodes['call']! as CallNode;

    final empty = await MediaResolver.load(FakeBundle({}));
    expect(empty.voice(voice), isNull);
    expect(empty.image(photo), isNull);
    expect(empty.call(call), isNull);

    const paths = [
      'assets/audio/clip_1.m4a',
      'assets/images/photo_1.webp',
      'assets/video/call_1.mp4',
    ];
    final full = await MediaResolver.load(
      FakeBundle({for (final path in paths) path: ''}),
    );
    expect(full.voice(voice), paths[0]);
    expect(full.image(photo), paths[1]);
    expect(full.call(call), paths[2]);
  });

  test('only one clip plays at a time', () async {
    final deck = ClipDeck((_) => FakeClipPlayer());
    final first = deck.open('a');
    final second = deck.open('b');
    await deck.play(first);
    await deck.play(second);
    expect(first.isPlaying, isFalse);
    expect(second.isPlaying, isTrue);
    deck.release(second);
    await deck.play(first);
    expect(first.isPlaying, isTrue);
  });

  test('of two quick taps, the last one wins', () async {
    final deck = ClipDeck((_) => FakeClipPlayer());
    final [first, second, third] = [
      for (final a in 'abc'.split('')) deck.open(a),
    ];
    await deck.play(first);
    final taps = [deck.play(second), deck.play(third)];
    await Future.wait(taps);
    expect(first.isPlaying, isFalse);
    expect(second.isPlaying, isFalse);
    expect(third.isPlaying, isTrue);
  });

  test('a clip that was closed in the meantime does not start', () async {
    final deck = ClipDeck((_) => FakeClipPlayer());
    final first = deck.open('a');
    final second = deck.open('b');
    await deck.play(first);
    final tap = deck.play(second);
    deck.release(second);
    await tap;
    expect(second.isPlaying, isFalse);
  });
}
