import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/people.dart';
import 'package:last_seen_207/engine/words.dart';

/// Something that hangs on the board.
final class Clue {
  /// Creates a clue.
  const Clue({
    required this.id,
    required this.title,
    required this.text,
    this.picture,
  });

  /// Reads a clue.
  factory Clue.fromJson(String id, JsonReader json) => Clue(
    id: id,
    title: json.required<String>('title'),
    text: json.required<String>('text'),
    picture: json.optional<String>('picture'),
  );

  /// The id the scripts use.
  final String id;

  /// What stands at the top of the card.
  final String title;

  /// What it says.
  final String text;

  /// A picture on the card.
  final String? picture;
}

/// A day of the story, or a side story.
final class Day {
  /// Creates a day.
  Day({
    required this.id,
    required this.isSide,
    required this.episode,
    required this.number,
    required this.title,
    required this.date,
    required this.clues,
    required this.nodes,
  }) : _places = {for (final (index, node) in nodes.indexed) node.id: index};

  /// Reads a day.
  factory Day.fromJson(JsonReader json) {
    final raw = json.objects('nodes', (node) => node);
    return Day(
      id: json.required<String>('id'),
      isSide: json.required<String>('kind') == 'side',
      episode: json.required<int>('episode'),
      number: json.required<int>('number'),
      title: json.required<String>('title'),
      date: DateTime.parse('${json.required<String>('date')}T00:00:00'),
      clues: json.mapOf('clues', Clue.fromJson),
      nodes: List.unmodifiable([
        for (final (index, node) in raw.indexed)
          Node.fromJson(
            node,
            following: index + 1 < raw.length
                ? raw[index + 1].required<String>('id')
                : null,
          ),
      ]),
    );
  }

  /// The id, such as `d01` or `s01`.
  final String id;

  /// Whether it is a side story.
  final bool isSide;

  /// The episode it belongs to.
  final int episode;

  /// Which day or side story it is, counted from 1.
  final int number;

  /// The name of the day.
  final String title;

  /// The date in the story, at midnight.
  final DateTime date;

  /// The clues that can be found on this day.
  final Map<String, Clue> clues;

  /// Every step, in the order of the script.
  final List<Node> nodes;

  final Map<String, int> _places;

  /// The node with this id, or null.
  Node? node(String id) {
    final place = _places[id];
    return place == null ? null : nodes[place];
  }

  /// When something happens that is [seconds] after midnight.
  DateTime timeOf(int seconds) =>
      DateTime(date.year, date.month, date.day, 0, 0, seconds);
}

/// Three days that belong together.
final class Episode {
  /// Creates an episode.
  const Episode({
    required this.number,
    required this.title,
    required this.line,
    required this.days,
    required this.sides,
  });

  /// Reads an episode.
  factory Episode.fromJson(JsonReader json) => Episode(
    number: json.required<int>('number'),
    title: json.required<String>('title'),
    line: json.required<String>('line'),
    days: json.list<String>('days'),
    sides: json.list<String>('sides'),
  );

  /// Which episode it is, counted from 1.
  final int number;

  /// The name.
  final String title;

  /// One sentence about it.
  final String line;

  /// The ids of its days.
  final List<String> days;

  /// The ids of its side stories.
  final List<String> sides;
}

/// The whole story, as it was written.
final class Story {
  /// Creates a story.
  const Story({
    required this.episodes,
    required this.days,
    required this.people,
    required this.chats,
    required this.words,
    required this.pictures,
  });

  /// The episodes, in order.
  final List<Episode> episodes;

  /// Days and side stories, by id.
  final Map<String, Day> days;

  /// Everybody, by id.
  final Map<String, Person> people;

  /// Every chat, by id.
  final Map<String, Chat> chats;

  /// The words that change with the player.
  final Words words;

  /// What can be seen in each picture, by id.
  final Map<String, String> pictures;

  /// The ids of the main days, in order.
  List<String> get mainDays => [
    for (final episode in episodes) ...episode.days,
  ];

  /// The main day after [id], or null after the last one.
  String? dayAfter(String id) {
    final order = mainDays;
    final place = order.indexOf(id);
    return place < 0 || place + 1 >= order.length ? null : order[place + 1];
  }

  /// The episode of a day or a side story.
  Episode episodeOf(Day day) =>
      episodes.firstWhere((episode) => episode.number == day.episode);

  /// The clue with this id, wherever it was found.
  Clue? clue(String id) {
    for (final day in days.values) {
      final clue = day.clues[id];
      if (clue != null) return clue;
    }
    return null;
  }
}
