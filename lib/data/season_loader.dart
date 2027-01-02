import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/people.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/words.dart';

/// Reads the story from the files that the scripts are compiled to.
final class SeasonLoader {
  /// Creates a loader that reads from [_bundle].
  const SeasonLoader(this._bundle);

  /// The folder with people, chats, words and pictures.
  static const String world = 'story/world';

  /// The folder with one file for each day.
  static const String days = 'story/days';

  final AssetBundle _bundle;

  /// Reads everything. Throws a [DataFormatException] when a file is wrong.
  Future<Story> load() async {
    final season = await _read('$world/season.json');
    final episodes = season.objects('episodes', Episode.fromJson);
    final ids = [
      for (final episode in episodes) ...[...episode.days, ...episode.sides],
    ];
    return Story(
      episodes: episodes,
      people: (await _read('$world/people.json')).entries(Person.fromJson),
      chats: (await _read('$world/threads.json')).entries(Chat.fromJson),
      words: Words.fromJson(await _read('$world/words.json')),
      pictures: (await _read(
        '$world/pictures.json',
      )).entries((_, picture) => picture.required<String>('alt')),
      days: {
        for (final id in ids) id: Day.fromJson(await _read('$days/$id.json')),
      },
    );
  }

  Future<JsonReader> _read(String path) async {
    final text = await _bundle.loadString(path, cache: false);
    try {
      return JsonReader(jsonDecode(text), path);
    } on FormatException catch (error) {
      throw DataFormatException('$path is not JSON: ${error.message}');
    }
  }
}
