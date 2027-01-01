import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/story.dart';

/// Reads the story from the files bundled with the app.
class StoryLoader {
  /// Creates a loader that reads from [bundle].
  const StoryLoader(this.bundle);

  /// Where the files come from.
  final AssetBundle bundle;

  static final RegExp _episodePath = RegExp(
    r'^story/episodes/episode_\d{2}\.json$',
  );

  /// Loads and checks the whole story.
  ///
  /// Throws a [DataFormatException] that names the file when one is broken.
  Future<Story> load() async {
    final manifest = await AssetManifest.loadFromAssetBundle(bundle);
    final episodes = manifest.listAssets().where(_episodePath.hasMatch);
    return Story.fromJson(
      characters: await _read('story/characters.json'),
      threads: await _read('story/threads.json'),
      evidence: await _read('story/evidence.json'),
      episodes: {
        for (final path in episodes) path.split('/').last: await _read(path),
      },
    );
  }

  Future<Object?> _read(String path) async {
    final text = await bundle.loadString(path, cache: false);
    try {
      return jsonDecode(text);
    } on FormatException catch (error) {
      throw DataFormatException('$path is not valid JSON: ${error.message}');
    }
  }
}
