import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/data/story_loader.dart';
import 'package:last_seen_207/engine/json_reader.dart';

import '../support/story_files.dart';

/// Serves the real assets, except for one broken file.
class _BrokenBundle extends CachingAssetBundle {
  _BrokenBundle(this.brokenPath);

  final String brokenPath;

  @override
  Future<ByteData> load(String key) => rootBundle.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      key == brokenPath ? '{ "anu": ' : rootBundle.loadString(key);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every episode file is bundled and loaded, in order', () async {
    final story = await StoryLoader(rootBundle).load();
    expect(story.episodes, hasLength(readEpisodeFiles().length));
    expect(
      [for (final episode in story.episodes) episode.number],
      [for (var i = 1; i <= story.episodes.length; i++) i],
    );
    expect(story.characters['anu']!.name, 'Anu Sekar');
    expect(story.threads['find_anu']!.isGroup, isTrue);
  });

  test('a broken file is named in the error', () {
    final loader = StoryLoader(_BrokenBundle('story/characters.json'));
    expect(
      loader.load(),
      throwsA(
        isA<DataFormatException>().having(
          (e) => e.message,
          'message',
          contains('story/characters.json'),
        ),
      ),
    );
  });
}
