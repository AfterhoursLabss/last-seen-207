import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:last_seen_207/engine/json_reader.dart';

/// What is known about a recording without opening it.
final class Recording {
  /// Creates the description of a recording.
  const Recording({
    required this.asset,
    required this.length,
    required this.wave,
  });

  /// The file.
  final String asset;

  /// How long it is.
  final Duration length;

  /// How loud it is from start to end, each from 0 to 1. One value for every
  /// [step].
  final List<double> wave;

  /// The time between two values of [wave].
  static const Duration step = Duration(milliseconds: 100);

  /// How loud it is at [position].
  double loudnessAt(Duration position) {
    final at = position.inMilliseconds ~/ step.inMilliseconds;
    return at < 0 || at >= wave.length ? 0 : wave[at];
  }
}

/// What is known about a picture without opening it.
final class Picture {
  /// Creates the description of a picture.
  const Picture({
    required this.asset,
    required this.aspectRatio,
    this.talking = const [],
  });

  /// The file.
  final String asset;

  /// The same picture while the person in it speaks, from quiet to loud. Empty
  /// when there is nobody in it, or nobody who speaks.
  final List<String> talking;

  /// Its width for a height of 1.
  final double aspectRatio;
}

/// Everything one can hear and see in the story.
///
/// A file can be missing, for example while somebody replaces one. Then the
/// words take its place, so nothing here throws.
final class MediaLibrary {
  /// Creates a library.
  const MediaLibrary({
    this.pictures = const {},
    this.recordings = const {},
    this.sounds = const {},
  });

  /// Reads the list that is written together with the files.
  static Future<MediaLibrary> load(AssetBundle bundle) async {
    final manifest = await AssetManifest.loadFromAssetBundle(bundle);
    final assets = manifest.listAssets().toSet();
    if (!assets.contains(index)) return const MediaLibrary();
    final json = JsonReader(
      jsonDecode(await bundle.loadString(index, cache: false)),
      index,
    );
    final pictures = json.mapOf(
      'pictures',
      (id, size) => Picture(
        asset: '$folder/pictures/$id.webp',
        aspectRatio: size.required<int>('w') / size.required<int>('h'),
        talking: [
          for (var n = 1; n <= (size.optional<int>('talking') ?? 0); n++)
            if (assets.contains('$folder/pictures/$id.$n.webp'))
              '$folder/pictures/$id.$n.webp',
        ],
      ),
    );
    final recordings = json.mapOf(
      'recordings',
      (id, sound) => Recording(
        asset: '$folder/voice/$id.m4a',
        length: Duration(milliseconds: sound.required<int>('ms')),
        wave: [
          for (final bar in sound.required<String>('wave').split(''))
            int.parse(bar) / 9,
        ],
      ),
    );
    return MediaLibrary(
      pictures: {
        for (final MapEntry(:key, :value) in pictures.entries)
          if (assets.contains(value.asset)) key: value,
      },
      recordings: {
        for (final MapEntry(:key, :value) in recordings.entries)
          if (assets.contains(value.asset)) key: value,
      },
      sounds: {
        for (final asset in assets)
          if (asset.startsWith('$folder/sound/'))
            asset.split('/').last.split('.').first: asset,
      },
    );
  }

  /// The folder with everything.
  static const String folder = 'assets/media';

  /// The list of sizes and lengths.
  static const String index = '$folder/media.json';

  /// Pictures, by id.
  final Map<String, Picture> pictures;

  /// Recordings, by name and speaker.
  final Map<String, Recording> recordings;

  /// Sounds of the app and of puzzles, by id.
  final Map<String, String> sounds;

  /// A picture, or null.
  Picture? picture(String? id) => pictures[id];

  /// What [person] says in the recording [audio], or null.
  Recording? recording(String? audio, String? person) =>
      audio == null || person == null ? null : recordings['${audio}_$person'];
}
