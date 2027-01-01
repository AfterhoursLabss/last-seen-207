import 'package:last_seen_207/engine/json_reader.dart';

/// What kind of thing happened in a chat.
enum EventKind {
  /// A system line, message, voice note, image or call was delivered.
  line,

  /// The player sent a reply.
  reply,

  /// A clue was added to the Evidence Board.
  evidence,

  /// The player solved a puzzle.
  solved,

  /// The player skipped a puzzle.
  skipped,
}

/// Something that already happened, in the order it happened.
///
/// It points at a node instead of copying the words, so a fixed typo also shows
/// in old saves.
final class StoryEvent {
  /// Creates the event.
  const StoryEvent({
    required this.nodeId,
    required this.kind,
    required this.threadId,
    required this.at,
    this.option,
    this.evidenceId,
  });

  /// Reads an event from a save.
  factory StoryEvent.fromJson(JsonReader json) {
    final kind = json.required<String>('kind');
    return StoryEvent(
      nodeId: json.required<String>('node'),
      kind: EventKind.values.firstWhere(
        (value) => value.name == kind,
        orElse: () =>
            throw DataFormatException('${json.where}: unknown kind "$kind"'),
      ),
      threadId: json.required<String>('thread'),
      at: DateTime.fromMillisecondsSinceEpoch(json.required<int>('at')),
      option: json.optional<int>('option'),
      evidenceId: json.optional<String>('evidence'),
    );
  }

  /// The node it came from.
  final String nodeId;

  /// What happened.
  final EventKind kind;

  /// The thread it shows in.
  final String threadId;

  /// When it happened, by the phone's clock.
  final DateTime at;

  /// The index of the chosen reply, for [EventKind.reply].
  final int? option;

  /// The clue, for [EventKind.evidence].
  final String? evidenceId;

  /// The event as JSON.
  Map<String, Object?> toJson() => {
    'node': nodeId,
    'kind': kind.name,
    'thread': threadId,
    'at': at.millisecondsSinceEpoch,
    if (option != null) 'option': option,
    if (evidenceId != null) 'evidence': evidenceId,
  };
}

/// How far the player is in one episode.
final class EpisodeProgress {
  /// Creates the progress.
  const EpisodeProgress({
    required this.episodeId,
    required this.nodeId,
    this.events = const [],
    this.resumeAt,
    this.attempts = 0,
    this.hintsShown = 0,
  });

  /// Reads the progress from a save.
  factory EpisodeProgress.fromJson(JsonReader json) {
    final resumeAt = json.optional<int>('resumeAt');
    return EpisodeProgress(
      episodeId: json.required<String>('episode'),
      nodeId: json.required<String>('node'),
      events: json.objects('events', StoryEvent.fromJson),
      resumeAt: resumeAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(resumeAt),
      attempts: json.optional<int>('attempts') ?? 0,
      hintsShown: json.optional<int>('hintsShown') ?? 0,
    );
  }

  /// The episode.
  final String episodeId;

  /// The node that runs next, or that is waiting for the player.
  final String nodeId;

  /// Everything delivered so far.
  final List<StoryEvent> events;

  /// When the current wait ends. Null when the story is not waiting.
  final DateTime? resumeAt;

  /// Wrong answers to the current puzzle.
  final int attempts;

  /// Hints shown for the current puzzle.
  final int hintsShown;

  /// The same progress at another node. Puzzle counts start again.
  EpisodeProgress movedTo(String nodeId, {DateTime? resumeAt}) =>
      EpisodeProgress(
        episodeId: episodeId,
        nodeId: nodeId,
        events: events,
        resumeAt: resumeAt,
      );

  /// A copy with some values replaced.
  EpisodeProgress copyWith({
    List<StoryEvent>? events,
    DateTime? resumeAt,
    int? attempts,
    int? hintsShown,
  }) => EpisodeProgress(
    episodeId: episodeId,
    nodeId: nodeId,
    events: events ?? this.events,
    resumeAt: resumeAt ?? this.resumeAt,
    attempts: attempts ?? this.attempts,
    hintsShown: hintsShown ?? this.hintsShown,
  );

  /// The progress as JSON.
  Map<String, Object?> toJson() => {
    'episode': episodeId,
    'node': nodeId,
    'events': [for (final event in events) event.toJson()],
    if (resumeAt != null) 'resumeAt': resumeAt!.millisecondsSinceEpoch,
    if (attempts > 0) 'attempts': attempts,
    if (hintsShown > 0) 'hintsShown': hintsShown,
  };
}

/// Everything the story remembers about one player. Immutable.
final class GameState {
  /// Creates a state. Gems can never be negative.
  const GameState({
    this.flags = const {},
    this.trust = const {},
    this.evidence = const [],
    required this.gems,
    this.episodes = const [],
  }) : assert(gems >= 0, 'gems can never be negative');

  /// Reads a state from a save.
  factory GameState.fromJson(JsonReader json) {
    final flags = json.object('flags');
    final trust = json.object('trust');
    final gems = json.required<int>('gems');
    return GameState(
      flags: Map.unmodifiable({
        for (final key in flags.keys) key: flags.required<Object>(key),
      }),
      trust: Map.unmodifiable({
        for (final key in trust.keys) key: trust.required<int>(key),
      }),
      evidence: json.list<String>('evidence'),
      gems: gems < 0 ? 0 : gems,
      episodes: json.objects('episodes', EpisodeProgress.fromJson),
    );
  }

  /// What the story noted down, by name. An unset flag counts as false.
  final Map<String, Object> flags;

  /// How much each character trusts the player. Hidden from the player.
  final Map<String, int> trust;

  /// Collected clues, oldest first.
  final List<String> evidence;

  /// The gem balance.
  final int gems;

  /// Every episode that was started, in order. The last one is the current one.
  final List<EpisodeProgress> episodes;

  /// The current episode, or null before the first one starts.
  EpisodeProgress? get current => episodes.isEmpty ? null : episodes.last;

  /// The trust of a character. Starts at 0.
  int trustOf(String characterId) => trust[characterId] ?? 0;

  /// The progress in an episode, or null when it was never started.
  EpisodeProgress? progressIn(String episodeId) {
    for (final progress in episodes) {
      if (progress.episodeId == episodeId) return progress;
    }
    return null;
  }

  /// A copy with some values replaced.
  GameState copyWith({
    Map<String, Object>? flags,
    Map<String, int>? trust,
    List<String>? evidence,
    int? gems,
    List<EpisodeProgress>? episodes,
  }) => GameState(
    flags: flags == null ? this.flags : Map.unmodifiable(flags),
    trust: trust == null ? this.trust : Map.unmodifiable(trust),
    evidence: evidence == null ? this.evidence : List.unmodifiable(evidence),
    gems: gems ?? this.gems,
    episodes: episodes == null ? this.episodes : List.unmodifiable(episodes),
  );

  /// A copy with the current episode's progress replaced.
  GameState withCurrent(EpisodeProgress progress) =>
      copyWith(episodes: [...episodes.take(episodes.length - 1), progress]);

  /// The state as JSON.
  Map<String, Object?> toJson() => {
    'flags': flags,
    'trust': trust,
    'evidence': evidence,
    'gems': gems,
    'episodes': [for (final episode in episodes) episode.toJson()],
  };
}
