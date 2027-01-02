import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:last_seen_207/data/season_loader.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/people.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/engine/words.dart';

JsonReader _read(String path) =>
    JsonReader(jsonDecode(File(path).readAsStringSync()), path);

/// The real season, read from `story/`.
final Story realSeason = _readSeason();

Story _readSeason() {
  const world = SeasonLoader.world;
  final episodes = _read(
    '$world/season.json',
  ).objects('episodes', Episode.fromJson);
  return Story(
    episodes: episodes,
    people: _read('$world/people.json').entries(Person.fromJson),
    chats: _read('$world/threads.json').entries(Chat.fromJson),
    words: Words.fromJson(_read('$world/words.json')),
    pictures: _read(
      '$world/pictures.json',
    ).entries((_, picture) => picture.required<String>('alt')),
    days: {
      for (final episode in episodes)
        for (final id in [...episode.days, ...episode.sides])
          id: Day.fromJson(_read('${SeasonLoader.days}/$id.json')),
    },
  );
}

/// A story with one episode. [days] holds the nodes of each day, and [side] the
/// nodes of one side story.
Story makeSeason(
  List<List<Map<String, Object?>>> days, {
  List<Map<String, Object?>>? side,
  Map<String, Object?> clues = const {
    'one': {'title': 'One', 'text': 'The first clue.'},
    'two': {'title': 'Two', 'text': 'The second clue.'},
  },
}) {
  Day day(String id, int number, List<Map<String, Object?>> nodes) =>
      Day.fromJson(
        JsonReader({
          'id': id,
          'kind': id.startsWith('s') ? 'side' : 'day',
          'episode': 1,
          'number': number,
          'title': 'Day $number',
          'date': '2026-09-${'${7 + number}'.padLeft(2, '0')}',
          'clues': number == 1 ? clues : const <String, Object?>{},
          'nodes': nodes,
        }, id),
      );
  return Story(
    episodes: [
      Episode(
        number: 1,
        title: 'Test',
        line: 'A test.',
        days: [for (var n = 1; n <= days.length; n++) 'd0$n'],
        sides: [if (side != null) 's01'],
      ),
    ],
    people: realSeason.people,
    chats: realSeason.chats,
    words: realSeason.words,
    pictures: realSeason.pictures,
    days: {
      for (final (index, nodes) in days.indexed)
        'd0${index + 1}': day('d0${index + 1}', index + 1, nodes),
      if (side != null) 's01': day('s01', 1, side),
    },
  );
}

/// A message.
Map<String, Object?> say(
  String id,
  String text, {
  String chat = 'nandu',
  String from = 'nandu',
  int at = 36000,
  Map<String, Object?> more = const {},
}) => {
  'id': id,
  'type': 'say',
  'thread': chat,
  'at': at,
  'from': from,
  'text': text,
  ...more,
};

/// The end of a day.
Map<String, Object?> dayEnd([String id = 'end']) => {
  'id': id,
  'type': 'end',
  'text': 'To be continued.',
};

/// A choice with these options.
Map<String, Object?> choice(
  String id,
  List<Map<String, Object?>> options, {
  String chat = 'nandu',
}) => {
  'id': id,
  'type': 'choice',
  'thread': chat,
  'at': 36000,
  'options': options,
};

/// Plays the day that is open until its end, or until [stop] says so. [pick]
/// chooses among the replies that can be taken.
GameState playThrough(
  StoryEngine engine,
  GameState state, {
  required int Function(List<OpenOption> open) pick,
  void Function(Node node, GameState state)? onNode,
  bool Function(Node node)? stop,
  String name = 'Arun',
}) {
  var now = state;
  for (var steps = 0; steps < 2000; steps++) {
    final node = engine.next(now);
    if (node == null || (stop?.call(node) ?? false)) return now;
    now = switch (node) {
      ChoiceNode() => engine.choose(now, node, () {
        final open = [
          for (final option in engine.optionsOf(now, node))
            if (option.access == OptionAccess.open ||
                option.access == OptionAccess.forGems)
              option,
        ];
        return open[pick(open)].index;
      }()),
      AskNode() => engine.answer(now, node, name),
      PuzzleNode() => engine.solve(now, node),
      _ => engine.play(now, node),
    };
    onNode?.call(node, now);
  }
  throw StateError('the day does not end');
}

/// Chooses at random, the same way for the same [seed].
int Function(List<OpenOption>) randomPick(int seed) {
  final random = Random(seed);
  return (open) => random.nextInt(open.length);
}
