import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:last_seen_207/data/save_game.dart';
import 'package:last_seen_207/data/save_store.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/pacing.dart';
import 'package:last_seen_207/engine/puzzle.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/engine/story_node.dart';

/// Something a character is doing right now.
final class Typing {
  /// Creates the activity.
  const Typing({required this.node});

  /// What is about to arrive.
  final SpokenNode node;

  /// The thread it will arrive in.
  String get threadId => node.threadId;
}

/// One thing in a chat, with the node it came from.
final class ChatEntry {
  /// Creates the entry.
  const ChatEntry({
    required this.event,
    required this.node,
    required this.episode,
  });

  /// What happened.
  final StoryEvent event;

  /// Where the words are.
  final StoryNode node;

  /// The episode it belongs to.
  final Episode episode;

  /// The character it came from, or null.
  String? get from => switch (node) {
    SpokenNode(:final from) when event.kind == EventKind.line => from,
    _ => null,
  };

  /// What the player said, when this is a reply.
  String? get reply => switch (node) {
    ChoiceNode(:final options) when event.kind == EventKind.reply =>
      options[event.option!].text,
    _ => null,
  };
}

/// A conversation as the inbox shows it.
final class ThreadSummary {
  /// Creates the summary.
  const ThreadSummary({
    required this.thread,
    required this.last,
    required this.unread,
  });

  /// The thread.
  final ChatThread thread;

  /// What was said last.
  final ChatEntry last;

  /// How many lines the player has not seen.
  final int unread;
}

/// How long the pauses between messages are.
abstract final class Pauses {
  /// Between the player's reply and the moment someone reads it.
  static const Duration afterReply = Duration(milliseconds: 1000);

  /// Before a system line.
  static const Duration beforeSystemLine = Duration(milliseconds: 800);

  /// Before a clue is added to the Evidence Board.
  static const Duration beforeEvidence = Duration(milliseconds: 600);

  /// Before the phone rings.
  static const Duration beforeCall = Duration(milliseconds: 1200);

  /// How long someone records a voice note.
  static const Duration recording = Duration(milliseconds: 2400);

  /// How long a photo takes to send.
  static const Duration sendingPhoto = Duration(milliseconds: 2000);

  /// Time to read [text] before the next line starts.
  static Duration toRead(String text) =>
      Duration(milliseconds: (300 + 12 * text.length).clamp(400, 1600));
}

/// Plays the story for the screens.
///
/// It runs the engine at a human pace, shows who is typing, keeps track of what
/// was read, and saves after every step. It only runs while the app is on
/// screen.
class StoryPlayer extends ChangeNotifier {
  /// Creates a player that goes on from [save], or waits for [begin].
  StoryPlayer({required this.engine, required this._saves, this._save});

  /// The engine, and with it the story and the clock.
  final StoryEngine engine;

  final SaveStore _saves;

  SaveGame? _save;
  Typing? _typing;
  CallNode? _call;
  (String, PuzzleAnswer)? _draft;
  bool _callPostponed = false;
  bool _callReturned = false;
  bool _isActive = false;
  bool _isDisposed = false;
  bool _saveFailed = false;

  /// The chat screens that are open, newest last. While one replaces another
  /// both are here for a moment, and sometimes they show the same thread.
  final List<String> _openThreads = [];
  Timer? _timer;

  /// The story being played.
  Story get story => engine.story;

  /// Whether the player has started the game.
  bool get hasBegun => _save != null;

  /// The state of the story. Only valid after [begin].
  GameState get state => _save!.state;

  /// The gem balance.
  int get gems => _save?.state.gems ?? engine.rules.startingGems;

  /// What the story needs next.
  StoryStatus get status =>
      hasBegun ? engine.statusOf(state) : const NotStarted();

  /// What a character is doing right now, or null.
  Typing? get typing => _typing;

  /// A call that is ringing or going on, or null.
  CallNode? get call => _callPostponed ? null : _call;

  /// A call the player did not take yet, or null.
  CallNode? get missedCall => _callPostponed ? _call : null;

  /// Whether the player is calling back, so [call] does not ring.
  bool get isCallReturned => _callReturned;

  /// Whether the last save could not be written.
  bool get saveFailed => _saveFailed;

  /// How many clues the player has not looked at.
  int get newEvidence =>
      hasBegun ? state.evidence.length - _save!.evidenceSeen : 0;

  // Starting and stopping

  /// Starts a new game with the first episode.
  void begin() {
    final fresh = engine.startEpisode(
      engine.newGame(),
      story.episodes.first.id,
    );
    _save = SaveGame(state: fresh);
    _changed();
    _continue();
  }

  /// Starts an episode that is available.
  void startEpisode(String episodeId) {
    _setState(engine.startEpisode(state, episodeId));
    _continue();
  }

  /// Goes on with the story. Called when the app comes on screen.
  void resume() {
    if (_isActive) return;
    _isActive = true;
    if (!hasBegun) return;
    final repaired = engine.repairWait(state);
    if (!identical(repaired, state)) _setState(repaired);
    _markOpenThreadRead();
    _continue();
  }

  /// Holds the story. Called when the app leaves the screen.
  void pause() {
    _isActive = false;
    _stopTimer();
    _notify();
  }

  /// Deletes all progress, and goes back to the first launch.
  Future<void> reset() async {
    _stopTimer();
    _draft = null;
    _call = null;
    _callPostponed = false;
    _callReturned = false;
    _openThreads.clear();
    await _saves.clear();
    _save = null;
    _saveFailed = false;
    _notify();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    super.dispose();
  }

  // What the player does

  /// Sends a reply.
  ActionResult reply(String nodeId, int option) =>
      _act(engine.choose(state, nodeId, option));

  /// Answers a puzzle.
  ActionResult answer(String nodeId, PuzzleAnswer answer) =>
      _act(engine.answer(state, nodeId, answer));

  /// What the player had put in before leaving a puzzle to look something up.
  PuzzleAnswer? draftOf(String nodeId) =>
      _draft?.$1 == nodeId ? _draft?.$2 : null;

  /// Keeps an unfinished answer until the puzzle is opened again.
  void keepDraft(String nodeId, PuzzleAnswer answer) =>
      _draft = (nodeId, answer);

  /// Shows the next hint.
  ActionResult showHint(String nodeId) => _act(engine.showHint(state, nodeId));

  /// Skips a puzzle.
  ActionResult skipPuzzle(String nodeId) =>
      _act(engine.skipPuzzle(state, nodeId));

  /// Ends a wait early.
  ActionResult skipWait(String nodeId) => _act(engine.skipWait(state, nodeId));

  /// Adds free gems. There are no real purchases.
  void addTestGems(int amount) {
    assert(amount > 0, 'gems are only ever added here');
    _setState(state.copyWith(gems: state.gems + amount));
  }

  /// Leaves a ringing call for later.
  void postponeCall() {
    if (_call == null) return;
    _callPostponed = true;
    _notify();
  }

  /// Calls back after [postponeCall].
  void returnCall() {
    if (_call == null) return;
    _callPostponed = false;
    _callReturned = true;
    _notify();
  }

  /// Ends a call that was answered. The story goes on.
  void finishCall() {
    if (_call == null) return;
    _call = null;
    _callPostponed = false;
    _callReturned = false;
    _step();
  }

  /// Marks a thread as being read, until [closeThread].
  void openThread(String threadId) {
    _openThreads.add(threadId);
    if (_markOpenThreadRead()) _changed();
  }

  /// The player left the thread.
  void closeThread(String threadId) {
    _openThreads.remove(threadId);
  }

  /// Whether the thread is on screen now.
  bool isOpen(String threadId) => _openThreads.lastOrNull == threadId;

  /// The player looked at the Evidence Board.
  void markEvidenceSeen() {
    if (newEvidence == 0) return;
    _save = _save!.copyWith(evidenceSeen: state.evidence.length);
    _changed();
  }

  // What the screens show

  /// Everything in a thread, oldest first, across all episodes.
  List<ChatEntry> entriesOf(String threadId) => [
    for (final entry in _allEntries())
      if (entry.event.threadId == threadId) entry,
  ];

  /// Every thread that has something in it, newest first.
  List<ThreadSummary> get threads {
    final byThread = <String, List<ChatEntry>>{};
    for (final entry in _allEntries()) {
      byThread.putIfAbsent(entry.event.threadId, () => []).add(entry);
    }
    final order = byThread.keys.toList().reversed.toList();
    final summaries = [
      for (final id in order)
        ThreadSummary(
          thread: story.threads[id]!,
          last: _lastMessage(byThread[id]!),
          unread: _unreadIn(id, byThread[id]!),
        ),
    ];
    // A stable sort by hand: two lines can arrive in the same millisecond.
    final indexed = summaries.indexed.toList()
      ..sort((a, b) {
        final byTime = b.$2.last.event.at.compareTo(a.$2.last.event.at);
        return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
      });
    return [for (final (_, summary) in indexed) summary];
  }

  /// Everyone who has written or called so far, in the order of the cast.
  List<Character> get peopleMet {
    if (!hasBegun) return const [];
    final ids = {
      for (final thread in story.threads.keys)
        for (final entry in entriesOf(thread)) ?entry.from,
    };
    return [
      for (final character in story.characters.values)
        if (ids.contains(character.id)) character,
    ];
  }

  /// The moment a clue was found, or null.
  ChatEntry? entryOfEvidence(String evidenceId) {
    for (final entry in _allEntries()) {
      if (entry.event.evidenceId == evidenceId) return entry;
    }
    return null;
  }

  /// The thread where the story needs the player now, or null.
  String? get threadNeedingPlayer => switch (status) {
    AwaitingChoice(:final node) => node.threadId,
    AwaitingPuzzle(:final threadId) => threadId,
    _ => missedCall?.threadId,
  };

  Iterable<ChatEntry> _allEntries() sync* {
    if (!hasBegun) return;
    for (final progress in state.episodes) {
      final episode = story.episode(progress.episodeId)!;
      for (final event in progress.events) {
        final node = episode.nodes[event.nodeId];
        if (node == null || !story.threads.containsKey(event.threadId)) {
          continue;
        }
        yield ChatEntry(event: event, node: node, episode: episode);
      }
    }
  }

  /// What someone said last. Notes about clues and puzzles only count when
  /// there is nothing else.
  ChatEntry _lastMessage(List<ChatEntry> entries) => entries.lastWhere(
    (entry) =>
        entry.event.kind == EventKind.line ||
        entry.event.kind == EventKind.reply,
    orElse: () => entries.last,
  );

  int _unreadIn(String threadId, List<ChatEntry> entries) => entries
      .skip(_save!.readCounts[threadId] ?? 0)
      .where((entry) => entry.event.kind == EventKind.line)
      .length;

  // Running the story

  ActionResult _act(ActionResult result) {
    switch (result) {
      case Accepted(:final state):
        _setState(state);
        _continue();
      case WrongAnswer(:final state):
        _setState(state);
      case NotEnoughGems():
      case Refused():
        break;
    }
    return result;
  }

  /// Runs one node and plans the next one.
  void _step() {
    _typing = null;
    _setState(engine.advance(state));
    _continue();
  }

  /// Plans whatever comes next.
  void _continue() {
    _stopTimer();
    if (!_isActive || !hasBegun) return;
    switch (status) {
      case Ready(:final node):
        _plan(node);
      case Waiting(:final until):
        _after(until.difference(engine.clock.now()), _continue);
      case NotStarted():
      case AwaitingChoice():
      case AwaitingPuzzle():
      case Ended():
        break;
    }
  }

  void _plan(StoryNode node) {
    switch (node) {
      case CallNode():
        if (_call != null) return;
        _after(Pauses.beforeCall, () {
          _call = node;
          _notify();
        });
      case SpokenNode():
        final busy = switch (node) {
          MessageNode() => typingTime(node),
          VoiceNode() => Pauses.recording,
          _ => Pauses.sendingPhoto,
        };
        _after(_pauseBefore(node), () {
          _typing = Typing(node: node);
          _notify();
          _after(busy, _step);
        });
      case SystemNode():
        _after(Pauses.beforeSystemLine, _step);
      case EvidenceNode():
        _after(Pauses.beforeEvidence, _step);
      case SetNode():
      case BranchNode():
      case JumpNode():
      case WaitNode():
      case ChoiceNode():
      case PuzzleNode():
      case EndNode():
        _step();
    }
  }

  Duration _pauseBefore(SpokenNode node) {
    final events = state.current!.events;
    if (events.isEmpty) return Pauses.beforeSystemLine;
    final last = events.last;
    if (last.kind == EventKind.reply) return Pauses.afterReply;
    final lastNode = story
        .episode(state.current!.episodeId)!
        .nodes[last.nodeId];
    return Pauses.toRead(switch (lastNode) {
      MessageNode(:final text) => text,
      SystemNode(:final text) => text,
      VoiceNode(:final transcript) => transcript,
      ImageNode(:final alt) => alt,
      _ => '',
    });
  }

  void _after(Duration delay, VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(delay.isNegative ? Duration.zero : delay, action);
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    _typing = null;
  }

  void _setState(GameState state) {
    _save = _save!.copyWith(state: state);
    _markOpenThreadRead();
    _changed();
  }

  bool _markOpenThreadRead() {
    final threadId = _openThreads.lastOrNull;
    if (threadId == null || !_isActive || !hasBegun) return false;
    final count = entriesOf(threadId).length;
    if (_save!.readCounts[threadId] == count) return false;
    _save = _save!.copyWith(
      readCounts: {..._save!.readCounts, threadId: count},
    );
    return true;
  }

  /// Saves, and tells the screens.
  void _changed() {
    final save = _save;
    if (save != null) {
      unawaited(
        _saves
            .write(save)
            .then(
              (_) => _setSaveFailed(false),
              onError: (Object error) => _setSaveFailed(true),
            ),
      );
    }
    _notify();
  }

  void _setSaveFailed(bool failed) {
    if (_saveFailed == failed) return;
    _saveFailed = failed;
    _notify();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }
}
