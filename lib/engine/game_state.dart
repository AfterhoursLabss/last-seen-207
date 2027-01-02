import 'dart:convert';

import 'package:last_seen_207/engine/json_reader.dart';

/// What the player owns. It stays when a day is played again.
final class Wallet {
  /// Creates a wallet.
  const Wallet({
    this.gems = startingGems,
    this.hasPass = false,
    this.paid = const {},
    this.rewarded = const {},
  });

  /// Reads a saved wallet.
  factory Wallet.fromJson(JsonReader json) => Wallet(
    gems: json.required<int>('gems'),
    hasPass: json.optional<bool>('pass') ?? false,
    paid: json.list<String>('paid').toSet(),
    rewarded: json.list<String>('rewarded').toSet(),
  );

  /// The gems of a new player.
  static const int startingGems = 10;

  /// How many gems there are.
  final int gems;

  /// Whether the premium pass is active.
  final bool hasPass;

  /// Replies that were paid for, as `day/node:option`. They are free the next
  /// time.
  final Set<String> paid;

  /// Puzzles that have given their gems, as `day/node`. They give them once.
  final Set<String> rewarded;

  /// A wallet with some changes.
  Wallet copyWith({
    int? gems,
    bool? hasPass,
    Set<String>? paid,
    Set<String>? rewarded,
  }) => Wallet(
    gems: gems ?? this.gems,
    hasPass: hasPass ?? this.hasPass,
    paid: paid ?? this.paid,
    rewarded: rewarded ?? this.rewarded,
  );

  /// What is saved.
  Map<String, Object?> toJson() => {
    'gems': gems,
    'pass': hasPass,
    'paid': paid.toList(),
    'rewarded': rewarded.toList(),
  };
}

/// Everything the story remembers about the player's choices.
final class Memory {
  /// Creates a memory.
  const Memory({
    this.values = const {},
    this.flags = const {},
    this.trust = const {},
    this.clues = const {},
  });

  /// Reads a saved memory.
  factory Memory.fromJson(JsonReader json) => Memory(
    values: {
      for (final name in json.object('values').keys)
        name: json.object('values').required<String>(name),
    },
    flags: json.list<String>('flags').toSet(),
    trust: {
      for (final name in json.object('trust').keys)
        name: json.object('trust').required<int>(name),
    },
    clues: json.list<String>('clues').toSet(),
  );

  /// The name, the city and so on.
  final Map<String, String> values;

  /// Things that happened.
  final Set<String> flags;

  /// How close somebody is.
  final Map<String, int> trust;

  /// What hangs on the board.
  final Set<String> clues;

  /// A memory with some changes.
  Memory copyWith({
    Map<String, String>? values,
    Set<String>? flags,
    Map<String, int>? trust,
    Set<String>? clues,
  }) => Memory(
    values: values ?? this.values,
    flags: flags ?? this.flags,
    trust: trust ?? this.trust,
    clues: clues ?? this.clues,
  );

  /// What is saved.
  Map<String, Object?> toJson() => {
    'values': values,
    'flags': flags.toList(),
    'trust': trust,
    'clues': clues.toList(),
  };
}

/// One thing that happened: a node that was played, and what the player did.
final class Event {
  /// Creates an event.
  const Event(this.node, [this.value]);

  /// Reads `node` or `node=value`.
  factory Event.decode(String text) {
    final cut = text.indexOf('=');
    return cut < 0
        ? Event(text)
        : Event(text.substring(0, cut), text.substring(cut + 1));
  }

  /// The node's id.
  final String node;

  /// The number of the reply, the text that was typed, or how a puzzle ended.
  final String? value;

  /// `node` or `node=value`.
  String encode() => value == null ? node : '$node=$value';
}

/// How far a day has been played.
final class DayLog {
  /// Creates a log.
  const DayLog({
    required this.day,
    required this.start,
    this.at,
    this.events = const [],
    this.attempts = 0,
    this.hints = 0,
  });

  /// Reads a saved log.
  factory DayLog.fromJson(JsonReader json) => DayLog(
    day: json.required<String>('day'),
    start: Memory.fromJson(json.object('start')),
    at: json.optional<String>('at'),
    events: [
      for (final event in json.list<String>('events')) Event.decode(event),
    ],
    attempts: json.optional<int>('attempts') ?? 0,
    hints: json.optional<int>('hints') ?? 0,
  );

  /// The day's id.
  final String day;

  /// What the story remembered in the morning, for playing the day again.
  final Memory start;

  /// The next node. Null when the day is over.
  final String? at;

  /// Everything that happened, in order.
  final List<Event> events;

  /// Wrong attempts at the puzzle that is open.
  final int attempts;

  /// Hints that were read for the puzzle that is open.
  final int hints;

  /// Whether the day is over.
  bool get isFinished => at == null;

  /// The log after [event]. The story goes on at [at].
  DayLog after(Event event, String? at) => DayLog(
    day: day,
    start: start,
    at: at,
    events: List.unmodifiable([...events, event]),
  );

  /// The log with other numbers for the open puzzle.
  DayLog withHelp({int? attempts, int? hints}) => DayLog(
    day: day,
    start: start,
    at: at,
    events: events,
    attempts: attempts ?? this.attempts,
    hints: hints ?? this.hints,
  );

  /// What is saved.
  Map<String, Object?> toJson() => {
    'day': day,
    'start': start.toJson(),
    'at': ?at,
    'events': [for (final event in events) event.encode()],
    if (attempts > 0) 'attempts': attempts,
    if (hints > 0) 'hints': hints,
  };
}

/// A game, from the first message to this moment.
final class GameState {
  /// Creates a state.
  const GameState({
    this.memory = const Memory(),
    this.wallet = const Wallet(),
    this.logs = const {},
    this.current,
    this.seen = const {},
    this.reactions = const {},
    this.endings = const {},
  });

  /// What the story remembers.
  final Memory memory;

  /// What the player owns.
  final Wallet wallet;

  /// The days that were begun, by id.
  final Map<String, DayLog> logs;

  /// The day that is being played. Null before the first one.
  final String? current;

  /// How many entries of each chat the player has seen.
  final Map<String, int> seen;

  /// Emojis that the player put on messages, by entry.
  final Map<String, String> reactions;

  /// The endings that were ever reached. They stay when days are played again.
  final Set<String> endings;

  /// The name, the city and so on.
  Map<String, String> get values => memory.values;

  /// Things that happened.
  Set<String> get flags => memory.flags;

  /// How close somebody is.
  Map<String, int> get trust => memory.trust;

  /// What hangs on the board.
  Set<String> get clues => memory.clues;

  /// The log of the day that is being played.
  DayLog? get log => logs[current];

  /// A state with some changes.
  GameState copyWith({
    Memory? memory,
    Wallet? wallet,
    Map<String, DayLog>? logs,
    String? current,
    Map<String, int>? seen,
    Map<String, String>? reactions,
    Set<String>? endings,
  }) => GameState(
    memory: memory ?? this.memory,
    wallet: wallet ?? this.wallet,
    logs: logs ?? this.logs,
    current: current ?? this.current,
    seen: seen ?? this.seen,
    reactions: reactions ?? this.reactions,
    endings: endings ?? this.endings,
  );

  /// This state with another log for the day that is being played.
  GameState withLog(DayLog log) =>
      copyWith(logs: Map.unmodifiable({...logs, log.day: log}));
}

/// The saved form of a game: one text for the whole, and one for every day, so
/// that a message only has to write the day it belongs to.
final class SavedGame {
  const SavedGame._();

  /// The version of the format. A save with another number starts again.
  static const int version = 2;

  /// The part that is not about one day.
  static String encodeFrame(GameState state) => jsonEncode({
    'version': version,
    'memory': state.memory.toJson(),
    'wallet': state.wallet.toJson(),
    'days': state.logs.keys.toList(),
    'current': state.current,
    'seen': state.seen,
    'reactions': state.reactions,
    'endings': state.endings.toList(),
  });

  /// One day.
  static String encodeDay(DayLog log) => jsonEncode(log.toJson());

  /// The days that [frame] speaks about.
  static List<String> daysIn(String frame) =>
      JsonReader(_parse(frame, 'save'), 'save').list<String>('days');

  /// Puts a game together. [readDay] gives the text of a day. Returns null when
  /// the save comes from a version that cannot be read any more.
  static GameState? decode(String frame, String? Function(String) readDay) {
    final json = JsonReader(_parse(frame, 'save'), 'save');
    if (json.raw('version') != version) return null;
    final logs = <String, DayLog>{};
    for (final day in json.list<String>('days')) {
      final text = readDay(day);
      if (text == null) throw DataFormatException('the day $day is missing');
      logs[day] = DayLog.fromJson(JsonReader(_parse(text, day), day));
    }
    final seen = json.object('seen');
    final reactions = json.object('reactions');
    return GameState(
      memory: Memory.fromJson(json.object('memory')),
      wallet: Wallet.fromJson(json.object('wallet')),
      logs: Map.unmodifiable(logs),
      current: json.optional<String>('current'),
      seen: {for (final chat in seen.keys) chat: seen.required<int>(chat)},
      reactions: {
        for (final entry in reactions.keys)
          entry: reactions.required<String>(entry),
      },
      endings: json.list<String>('endings').toSet(),
    );
  }

  static Object? _parse(String text, String where) {
    try {
      return jsonDecode(text);
    } on FormatException catch (error) {
      throw DataFormatException('$where is not JSON: ${error.message}');
    }
  }
}
