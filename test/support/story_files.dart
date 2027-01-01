import 'dart:convert';
import 'dart:io';

import 'package:last_seen_207/engine/story.dart';

Object? _read(String path) => jsonDecode(File(path).readAsStringSync());

/// Every episode file in `story/episodes/`, by name.
Map<String, Object?> readEpisodeFiles() => {
  for (final file in Directory('story/episodes').listSync().whereType<File>())
    if (file.path.endsWith('.json'))
      file.uri.pathSegments.last: _read(file.path),
};

/// The real story, read from `story/`.
Story readRealStory() => Story.fromJson(
  characters: _read('story/characters.json'),
  threads: _read('story/threads.json'),
  evidence: _read('story/evidence.json'),
  episodes: readEpisodeFiles(),
);

/// A small story around [nodes], for testing one thing at a time.
Story makeStory(
  Map<String, Object?> nodes, {
  String start = 'start',
  Map<String, Object?> puzzles = const {},
  Map<String, Object?> moreEpisodes = const {},
}) => Story.fromJson(
  characters: const {
    'anu': {'name': 'Anu Sekar', 'short': 'Anu', 'color': '#7D74D8'},
    'dev': {'name': 'Dev Sekar', 'short': 'Dev', 'color': '#FFD27A'},
  },
  threads: const {
    'anu': {
      'title': 'Anu',
      'kind': 'direct',
      'members': ['anu'],
    },
    'dev': {
      'title': 'Dev',
      'kind': 'direct',
      'members': ['dev'],
    },
    'both': {
      'title': 'Find Anu',
      'kind': 'group',
      'members': ['anu', 'dev'],
    },
  },
  evidence: const {
    'ev_one': {'title': 'One', 'description': 'The first clue.'},
    'ev_two': {'title': 'Two', 'description': 'The second clue.'},
  },
  episodes: {
    'episode_01.json': {
      'id': 'episode_01',
      'number': 1,
      'title': 'Test',
      'summary': 'A test.',
      'start': start,
      'puzzles': puzzles,
      'nodes': nodes,
    },
    ...moreEpisodes,
  },
);

/// The JSON of a message node.
Map<String, Object?> message(
  String text, {
  required String next,
  String from = 'anu',
  String thread = 'anu',
}) => {
  'type': 'message',
  'from': from,
  'thread': thread,
  'text': text,
  'next': next,
};

/// The JSON of an end node.
Map<String, Object?> end({String? nextEpisode}) => {
  'type': 'end',
  'cliffhanger': 'To be continued.',
  'nextEpisode': ?nextEpisode,
};
