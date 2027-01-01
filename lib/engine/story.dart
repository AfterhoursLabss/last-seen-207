import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/puzzle.dart';
import 'package:last_seen_207/engine/story_node.dart';

/// Someone who can write to the player.
final class Character {
  /// Creates the character.
  const Character({
    required this.id,
    required this.name,
    required this.shortName,
    required this.colorValue,
  });

  /// Reads a character from `characters.json`.
  factory Character.fromJson(String id, JsonReader json) {
    final color = json.required<String>('color');
    if (!RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(color)) {
      throw DataFormatException('${json.where}.color must look like #A1B2C3');
    }
    return Character(
      id: id,
      name: json.required<String>('name'),
      shortName: json.required<String>('short'),
      colorValue: 0xFF000000 | int.parse(color.substring(1), radix: 16),
    );
  }

  /// The character's id.
  final String id;

  /// Full name.
  final String name;

  /// The name used in bubbles and notifications.
  final String shortName;

  /// Accent colour as 0xAARRGGBB. The engine has no Flutter colour type.
  final int colorValue;
}

/// One conversation in the inbox.
final class ChatThread {
  /// Creates the thread.
  const ChatThread({
    required this.id,
    required this.title,
    required this.isGroup,
    required this.members,
  });

  /// Reads a thread from `threads.json`.
  factory ChatThread.fromJson(String id, JsonReader json) => ChatThread(
    id: id,
    title: json.required<String>('title'),
    isGroup: json.required<String>('kind') == 'group',
    members: json.list<String>('members'),
  );

  /// The thread's id.
  final String id;

  /// What the inbox calls it.
  final String title;

  /// Whether several characters write in it.
  final bool isGroup;

  /// The ids of the characters in it.
  final List<String> members;
}

/// A clue on the Evidence Board.
final class EvidenceItem {
  /// Creates the clue.
  const EvidenceItem({
    required this.id,
    required this.title,
    required this.description,
  });

  /// Reads a clue from `evidence.json`.
  factory EvidenceItem.fromJson(String id, JsonReader json) => EvidenceItem(
    id: id,
    title: json.required<String>('title'),
    description: json.required<String>('description'),
  );

  /// The clue's id.
  final String id;

  /// Short name.
  final String title;

  /// What the player knows about it.
  final String description;
}

/// One episode: a graph of nodes.
final class Episode {
  /// Creates the episode.
  const Episode({
    required this.id,
    required this.number,
    required this.title,
    required this.summary,
    required this.start,
    required this.puzzles,
    required this.nodes,
  });

  /// Reads an episode and checks that every link leads somewhere.
  factory Episode.fromJson(JsonReader json) {
    final episode = Episode(
      id: json.required<String>('id'),
      number: json.required<int>('number'),
      title: json.required<String>('title'),
      summary: json.required<String>('summary'),
      start: json.required<String>('start'),
      puzzles: json.mapOf('puzzles', Puzzle.fromJson),
      nodes: json.mapOf('nodes', StoryNode.fromJson),
    );
    void mustExist(String id, String from) {
      if (!episode.nodes.containsKey(id)) {
        throw DataFormatException(
          '${json.where}: $from points at "$id", which does not exist',
        );
      }
    }

    mustExist(episode.start, 'start');
    for (final node in episode.nodes.values) {
      for (final target in node.targets) {
        mustExist(target, node.id);
      }
      if (node is PuzzleNode && !episode.puzzles.containsKey(node.puzzleId)) {
        throw DataFormatException(
          '${json.where}: ${node.id} opens "${node.puzzleId}", '
          'which does not exist',
        );
      }
    }
    return episode;
  }

  /// The episode's id, such as `episode_01`.
  final String id;

  /// Its place in the season, from 1.
  final int number;

  /// Its title.
  final String title;

  /// One line for the episode list.
  final String summary;

  /// The id of the first node.
  final String start;

  /// The puzzles, by id.
  final Map<String, Puzzle> puzzles;

  /// The nodes, by id.
  final Map<String, StoryNode> nodes;
}

/// Everything the writers made: characters, threads, evidence and episodes.
final class Story {
  /// Creates the story.
  const Story({
    required this.characters,
    required this.threads,
    required this.evidence,
    required this.episodes,
  });

  /// Reads the story from decoded JSON files.
  factory Story.fromJson({
    required Object? characters,
    required Object? threads,
    required Object? evidence,
    required Map<String, Object?> episodes,
  }) {
    final read = [
      for (final entry in episodes.entries)
        Episode.fromJson(JsonReader(entry.value, entry.key)),
    ]..sort((a, b) => a.number.compareTo(b.number));
    if (read.isEmpty) {
      throw const DataFormatException('there are no episodes');
    }
    final story = Story(
      characters: JsonReader(
        characters,
        'characters.json',
      ).entries(Character.fromJson),
      threads: JsonReader(threads, 'threads.json').entries(ChatThread.fromJson),
      evidence: JsonReader(
        evidence,
        'evidence.json',
      ).entries(EvidenceItem.fromJson),
      episodes: List.unmodifiable(read),
    );
    story._checkReferences();
    return story;
  }

  /// The characters, by id.
  final Map<String, Character> characters;

  /// The threads, by id.
  final Map<String, ChatThread> threads;

  /// The clues, by id.
  final Map<String, EvidenceItem> evidence;

  /// The episodes, in order.
  final List<Episode> episodes;

  /// The episode with this id, or null when it is not written yet.
  Episode? episode(String id) {
    for (final episode in episodes) {
      if (episode.id == id) return episode;
    }
    return null;
  }

  void _checkReferences() {
    void need(bool exists, String what) {
      if (!exists) throw DataFormatException('$what is not defined');
    }

    for (final thread in threads.values) {
      for (final member in thread.members) {
        need(characters.containsKey(member), 'character "$member"');
      }
    }
    for (final episode in episodes) {
      for (final node in episode.nodes.values) {
        final at = '${episode.id} ${node.id}:';
        final threadId = switch (node) {
          LineNode(:final threadId) => threadId,
          ChoiceNode(:final threadId) => threadId,
          WaitNode(:final threadId) => threadId,
          _ => null,
        };
        if (threadId != null) {
          need(threads.containsKey(threadId), '$at thread "$threadId"');
        }
        if (node is SpokenNode) {
          need(
            characters.containsKey(node.from),
            '$at character "${node.from}"',
          );
        }
        if (node is EvidenceNode) {
          need(
            evidence.containsKey(node.evidenceId),
            '$at evidence "${node.evidenceId}"',
          );
        }
      }
    }
  }
}
