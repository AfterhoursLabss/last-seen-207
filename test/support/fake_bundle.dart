import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

/// Serves assets from memory, so loading needs no real time in widget tests.
class FakeBundle extends CachingAssetBundle {
  /// Creates a bundle with these files.
  FakeBundle(this.files);

  /// The real story from `story/`, with some files replaced or added.
  factory FakeBundle.realStory({Map<String, Object> changes = const {}}) {
    final files = <String, Object>{
      for (final name in ['characters', 'threads', 'evidence'])
        'story/$name.json': File('story/$name.json').readAsStringSync(),
      for (final file in Directory('story/episodes').listSync())
        if (file is File && file.path.endsWith('.json'))
          'story/episodes/${file.uri.pathSegments.last}': file
              .readAsStringSync(),
      for (final font in ['Figtree', 'TenorSans'])
        'assets/fonts/OFL-$font.txt': File(
          'assets/fonts/OFL-$font.txt',
        ).readAsStringSync(),
    };
    return FakeBundle({...files, ...changes});
  }

  /// A small story with one episode made of [nodes].
  factory FakeBundle.story(
    Map<String, Object?> nodes, {
    Map<String, Object?> puzzles = const {},
  }) => FakeBundle.realStory(
    changes: {
      'story/episodes/episode_01.json': jsonEncode({
        'id': 'episode_01',
        'number': 1,
        'title': 'Test',
        'summary': 'A test.',
        'start': 'start',
        'puzzles': puzzles,
        'nodes': nodes,
      }),
    },
  );

  /// Text or bytes, by asset path.
  final Map<String, Object> files;

  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage({
        for (final path in files.keys) path: const <Object?>[],
      })!;
    }
    final file = files[key];
    if (file == null) throw StateError('no such asset: $key');
    final bytes = file is String
        ? Uint8List.fromList(utf8.encode(file))
        : file as Uint8List;
    return ByteData.sublistView(bytes);
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final file = files[key];
    if (file is! String) throw StateError('no such text: $key');
    return file;
  }
}
