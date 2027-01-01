import 'package:last_seen_207/engine/clock.dart';
import 'package:last_seen_207/engine/effects.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/puzzle.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/story_node.dart';

/// Prices and starting values. They are settings of the app, not of the story.
final class GameRules {
  /// Creates the rules.
  const GameRules({this.startingGems = 10, this.skipWaitGems = 1});

  /// Test gems a new player starts with.
  final int startingGems;

  /// What it costs to skip a wait.
  final int skipWaitGems;
}

/// What the story needs before it can go on.
sealed class StoryStatus {
  const StoryStatus();
}

/// No episode was started yet.
final class NotStarted extends StoryStatus {
  /// Creates the status.
  const NotStarted();
}

/// The next node can run now. See [StoryEngine.advance].
final class Ready extends StoryStatus {
  /// Creates the status.
  const Ready(this.node);

  /// The node that runs next.
  final StoryNode node;
}

/// The player has to pick a reply.
final class AwaitingChoice extends StoryStatus {
  /// Creates the status.
  const AwaitingChoice(this.node, this.options);

  /// The choice.
  final ChoiceNode node;

  /// Its replies, and whether each can be sent.
  final List<OptionState> options;
}

/// The player has to solve or skip a puzzle.
final class AwaitingPuzzle extends StoryStatus {
  /// Creates the status.
  const AwaitingPuzzle(
    this.node,
    this.puzzle, {
    required this.threadId,
    required this.attempts,
    required this.hintsShown,
  });

  /// The node that opened it.
  final PuzzleNode node;

  /// The puzzle.
  final Puzzle puzzle;

  /// The thread it came up in.
  final String threadId;

  /// Wrong answers so far.
  final int attempts;

  /// Hints shown so far.
  final int hintsShown;

  /// Whether the player tried often enough to skip it.
  bool get canSkip => attempts >= puzzle.skipAfterAttempts;

  /// Wrong answers left before the player may skip.
  int get attemptsUntilSkip =>
      canSkip ? 0 : puzzle.skipAfterAttempts - attempts;

  /// Whether there is another hint.
  bool get hasMoreHints => hintsShown < puzzle.hints.length;
}

/// The story is paused until a moment in real time.
final class Waiting extends StoryStatus {
  /// Creates the status.
  const Waiting(this.node, {required this.threadId, required this.until});

  /// The wait.
  final WaitNode node;

  /// The thread it belongs to.
  final String threadId;

  /// When it ends.
  final DateTime until;
}

/// The episode is over.
final class Ended extends StoryStatus {
  /// Creates the status.
  const Ended(this.node, this.episode);

  /// The ending.
  final EndNode node;

  /// The episode that ended.
  final Episode episode;
}

/// A reply, and whether the player can send it.
final class OptionState {
  /// Creates the option state.
  const OptionState(
    this.option, {
    required this.isLocked,
    required this.isAffordable,
  });

  /// The reply.
  final ReplyOption option;

  /// Whether its condition is not met.
  final bool isLocked;

  /// Whether the balance covers its cost.
  final bool isAffordable;
}

/// Where an episode stands for this player.
enum EpisodeStatus {
  /// The episode before it is not finished.
  locked,

  /// It can be started now.
  available,

  /// It is being played.
  playing,

  /// It was played to the end.
  finished,
}

/// What came of something the player did.
sealed class ActionResult {
  const ActionResult();
}

/// It worked.
final class Accepted extends ActionResult {
  /// Creates the result.
  const Accepted(this.state);

  /// The state afterwards.
  final GameState state;
}

/// The puzzle answer was wrong. The try was counted.
final class WrongAnswer extends ActionResult {
  /// Creates the result.
  const WrongAnswer(this.state);

  /// The state afterwards.
  final GameState state;
}

/// The balance does not cover the cost. Nothing changed.
final class NotEnoughGems extends ActionResult {
  /// Creates the result.
  const NotEnoughGems({required this.cost, required this.balance});

  /// What it costs.
  final int cost;

  /// What the player has.
  final int balance;
}

/// It is not possible now, for example after a double tap. Nothing changed.
final class Refused extends ActionResult {
  /// Creates the result.
  const Refused();
}

/// Moves a [GameState] through the story.
///
/// The engine keeps no state of its own. Every method takes a state and returns
/// a new one, so a step can be saved, tested or thrown away. It never touches
/// the disk, the network or Flutter.
final class StoryEngine {
  /// Creates an engine for [story].
  const StoryEngine({
    required this.story,
    this.clock = const SystemClock(),
    this.rules = const GameRules(),
  });

  /// The story to play.
  final Story story;

  /// Where the time comes from.
  final Clock clock;

  /// Prices and starting values.
  final GameRules rules;

  /// The state of someone who has not played yet.
  GameState newGame() => GameState(gems: rules.startingGems);

  /// Whether [state] fits this story. A save can point at a node that no longer
  /// exists when the story was changed against the rules.
  bool canPlay(GameState state) => state.episodes.every(
    (progress) =>
        story.episode(progress.episodeId)?.nodes.containsKey(progress.nodeId) ??
        false,
  );

  /// Where an episode stands.
  EpisodeStatus episodeStatus(GameState state, Episode episode) {
    final progress = state.progressIn(episode.id);
    if (progress != null) {
      return episode.nodes[progress.nodeId] is EndNode
          ? EpisodeStatus.finished
          : EpisodeStatus.playing;
    }
    final index = story.episodes.indexOf(episode);
    final previousFinished =
        index == 0 ||
        episodeStatus(state, story.episodes[index - 1]) ==
            EpisodeStatus.finished;
    return previousFinished ? EpisodeStatus.available : EpisodeStatus.locked;
  }

  /// Starts an episode. It must be [EpisodeStatus.available].
  GameState startEpisode(GameState state, String episodeId) {
    final episode = story.episode(episodeId);
    if (episode == null ||
        episodeStatus(state, episode) != EpisodeStatus.available) {
      throw StateError('Episode "$episodeId" cannot be started now.');
    }
    final started = state.copyWith(
      episodes: [
        ...state.episodes,
        EpisodeProgress(episodeId: episode.id, nodeId: episode.start),
      ],
    );
    return _moveTo(started, episode.start);
  }

  /// What the story needs next.
  StoryStatus statusOf(GameState state) {
    final progress = state.current;
    if (progress == null) return const NotStarted();
    final episode = _episodeOf(progress);
    final node = episode.nodes[progress.nodeId]!;
    switch (node) {
      case ChoiceNode():
        return AwaitingChoice(node, [
          for (final option in node.options)
            OptionState(
              option,
              isLocked: !(option.requires?.isMet(state) ?? true),
              isAffordable: state.gems >= option.gemCost,
            ),
        ]);
      case PuzzleNode():
        return AwaitingPuzzle(
          node,
          episode.puzzles[node.puzzleId]!,
          threadId: _currentThread(progress),
          attempts: progress.attempts,
          hintsShown: progress.hintsShown,
        );
      case WaitNode():
        final until = progress.resumeAt;
        if (until == null || !clock.now().isBefore(until)) return Ready(node);
        return Waiting(
          node,
          threadId: node.threadId ?? _currentThread(progress),
          until: until,
        );
      case EndNode():
        return Ended(node, episode);
      case LineNode():
      case EvidenceNode():
      case SetNode():
      case BranchNode():
      case JumpNode():
        return Ready(node);
    }
  }

  /// Runs the next node. Returns [state] unchanged when the story is not
  /// [Ready].
  GameState advance(GameState state) {
    final status = statusOf(state);
    if (status is! Ready) return state;
    final node = status.node;
    switch (node) {
      case LineNode():
        return _moveTo(
          _record(state, node.id, EventKind.line, node.threadId),
          node.next,
        );
      case EvidenceNode():
        return _moveTo(_collect(state, node.id, node.evidenceId), node.next);
      case SetNode():
        return _moveTo(_apply(state, node.id, node.effects), node.next);
      case BranchNode():
        for (final branch in node.cases) {
          if (branch.condition.isMet(state)) return _moveTo(state, branch.next);
        }
        return _moveTo(state, node.otherwise);
      case JumpNode():
        return _moveTo(state, node.to);
      case WaitNode():
        return _moveTo(state, node.next);
      case ChoiceNode():
      case PuzzleNode():
      case EndNode():
        return state;
    }
  }

  /// Sends reply number [option] of the choice [nodeId].
  ///
  /// The caller names the choice it showed, so a second tap cannot answer the
  /// next question.
  ActionResult choose(GameState state, String nodeId, int option) {
    final status = statusOf(state);
    if (status is! AwaitingChoice || status.node.id != nodeId) {
      return const Refused();
    }
    if (option < 0 || option >= status.options.length) return const Refused();
    final picked = status.options[option];
    if (picked.isLocked) return const Refused();
    final reply = picked.option;
    if (!picked.isAffordable) {
      return NotEnoughGems(cost: reply.gemCost, balance: state.gems);
    }
    final paid = state.copyWith(gems: state.gems - reply.gemCost);
    final sent = _record(
      paid,
      nodeId,
      EventKind.reply,
      status.node.threadId,
      option: option,
    );
    return Accepted(_moveTo(_apply(sent, nodeId, reply.effects), reply.next));
  }

  /// Checks an [answer] to the puzzle opened by [nodeId].
  ActionResult answer(GameState state, String nodeId, PuzzleAnswer answer) {
    final status = statusOf(state);
    if (status is! AwaitingPuzzle || status.node.id != nodeId) {
      return const Refused();
    }
    if (!status.puzzle.accepts(answer)) {
      final progress = state.current!;
      return WrongAnswer(
        state.withCurrent(progress.copyWith(attempts: progress.attempts + 1)),
      );
    }
    var solved = _record(state, nodeId, EventKind.solved, status.threadId);
    for (final id in status.puzzle.evidenceOnSolve) {
      solved = _collect(solved, nodeId, id);
    }
    return Accepted(_moveTo(solved, status.node.onSolved));
  }

  /// Shows the next hint of the puzzle opened by [nodeId], and charges for it.
  ActionResult showHint(GameState state, String nodeId) {
    final status = statusOf(state);
    if (status is! AwaitingPuzzle ||
        status.node.id != nodeId ||
        !status.hasMoreHints) {
      return const Refused();
    }
    final cost = status.puzzle.hintCostGems;
    if (state.gems < cost) {
      return NotEnoughGems(cost: cost, balance: state.gems);
    }
    return Accepted(
      state
          .copyWith(gems: state.gems - cost)
          .withCurrent(
            state.current!.copyWith(hintsShown: status.hintsShown + 1),
          ),
    );
  }

  /// Skips the puzzle opened by [nodeId], after enough wrong answers.
  ActionResult skipPuzzle(GameState state, String nodeId) {
    final status = statusOf(state);
    if (status is! AwaitingPuzzle ||
        status.node.id != nodeId ||
        !status.canSkip) {
      return const Refused();
    }
    return Accepted(
      _moveTo(
        _record(state, nodeId, EventKind.skipped, status.threadId),
        status.node.onSkipped,
      ),
    );
  }

  /// Ends the wait [nodeId] now, and charges for it.
  ActionResult skipWait(GameState state, String nodeId) {
    final status = statusOf(state);
    if (status is! Waiting || status.node.id != nodeId) return const Refused();
    final cost = rules.skipWaitGems;
    if (state.gems < cost) {
      return NotEnoughGems(cost: cost, balance: state.gems);
    }
    return Accepted(
      _moveTo(state.copyWith(gems: state.gems - cost), status.node.next),
    );
  }

  /// Shortens a wait that is longer than the story asked for.
  ///
  /// That happens when the phone's clock was moved back after the wait began.
  /// Without this the player could be stuck for days.
  GameState repairWait(GameState state) {
    final status = statusOf(state);
    if (status is! Waiting) return state;
    final latest = clock.now().add(status.node.duration);
    if (!status.until.isAfter(latest)) return state;
    return state.withCurrent(state.current!.copyWith(resumeAt: latest));
  }

  Episode _episodeOf(EpisodeProgress progress) =>
      story.episode(progress.episodeId)!;

  /// Nodes such as `puzzle` and `evidence` name no thread. They belong to the
  /// chat where something last happened.
  String _currentThread(EpisodeProgress progress) => progress.events.isEmpty
      ? story.threads.keys.first
      : progress.events.last.threadId;

  GameState _moveTo(GameState state, String nodeId) {
    final progress = state.current!;
    final node = _episodeOf(progress).nodes[nodeId]!;
    return state.withCurrent(
      progress.movedTo(
        nodeId,
        resumeAt: node is WaitNode ? clock.now().add(node.duration) : null,
      ),
    );
  }

  GameState _record(
    GameState state,
    String nodeId,
    EventKind kind,
    String threadId, {
    int? option,
    String? evidenceId,
  }) {
    final progress = state.current!;
    return state.withCurrent(
      progress.copyWith(
        events: List.unmodifiable([
          ...progress.events,
          StoryEvent(
            nodeId: nodeId,
            kind: kind,
            threadId: threadId,
            at: clock.now(),
            option: option,
            evidenceId: evidenceId,
          ),
        ]),
      ),
    );
  }

  GameState _collect(GameState state, String nodeId, String evidenceId) {
    if (state.evidence.contains(evidenceId)) return state;
    return _record(
      state.copyWith(evidence: [...state.evidence, evidenceId]),
      nodeId,
      EventKind.evidence,
      _currentThread(state.current!),
      evidenceId: evidenceId,
    );
  }

  GameState _apply(GameState state, String nodeId, Effects effects) {
    var changed = state.copyWith(
      flags: {...state.flags, ...effects.flags},
      trust: {
        ...state.trust,
        for (final entry in effects.trust.entries)
          entry.key: state.trustOf(entry.key) + entry.value,
      },
      gems: state.gems + effects.gems,
    );
    for (final id in effects.evidence) {
      changed = _collect(changed, nodeId, id);
    }
    return changed;
  }
}
