import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/engine/tempo.dart';
import 'package:last_seen_207/engine/transcript.dart';

/// Somebody is about to send something.
final class Activity {
  /// Creates an activity.
  const Activity({
    required this.chat,
    required this.person,
    required this.doing,
    required this.length,
    this.draft,
  });

  /// The chat in which it happens.
  final String chat;

  /// Who it is. Null is the player.
  final String? person;

  /// What they do.
  final Doing doing;

  /// How long it takes.
  final Duration length;

  /// What the player is typing.
  final String? draft;
}

/// What the story is waiting for.
enum Waiting {
  /// Nothing. The next thing comes by itself.
  nothing,

  /// The player has to open [Director.waitingChat].
  chat,

  /// The player has to answer, or do something.
  reply,

  /// The player has to type something.
  answer,

  /// The player has to solve a puzzle.
  puzzle,

  /// A call: the player has to pick up, or to dial.
  call,

  /// It is 2:07.
  window,

  /// The day is over.
  dayEnd,

  /// Everything that was begun has been played.
  finished,
}

/// Something that happened just now and that a screen may want to show.
sealed class Moment {
  const Moment();
}

/// A message arrived in [chat].
final class Arrived extends Moment {
  /// Creates the moment.
  const Arrived(this.chat, this.entry, {required this.isHere});

  /// The chat.
  final String chat;

  /// The message.
  final Entry entry;

  /// Whether the player is looking at this chat.
  final bool isHere;
}

/// The player sent something.
final class Sent extends Moment {
  /// Creates the moment.
  const Sent();
}

/// A clue went on the board.
final class Found extends Moment {
  /// Creates the moment.
  const Found(this.clue);

  /// The clue.
  final Clue clue;
}

/// Plays the story in time: it types, waits, and stops where the player has to
/// do something.
///
/// The story goes on in one chat at a time. When it moves to another one, its
/// first message arrives wherever the player is, and the rest waits until the
/// player opens that chat. So nothing is ever missed.
final class Director extends ChangeNotifier {
  /// Creates a director for the game [state]. [onSave] is called after every
  /// change that has to be kept.
  Director({
    required this.engine,
    required GameState state,
    required this.onSave,
    this.tempo = const Tempo(),
  }) : _state = state,
       _transcript = Transcript(engine.story, state) {
    _call = _openCallOf(state);
    _isWindowOpen = _hasOpenWindow(state);
    _lastChat = _lastChatOf(state);
  }

  /// The rules.
  final StoryEngine engine;

  /// Keeps the game.
  final void Function(GameState state) onSave;

  /// How fast everything goes. It counts from the next message on.
  Tempo tempo;

  GameState _state;
  Transcript _transcript;
  final StreamController<Moment> _moments = StreamController.broadcast(
    sync: true,
  );

  Timer? _timer;
  List<Phase> _phases = const [];
  bool _isRunning = false;
  String? _openChat;
  String? _lastChat;
  Node? _node;
  String? _announced;
  String? _declined;
  Waiting _waiting = Waiting.nothing;
  Activity? _activity;
  CallNode? _call;
  bool _isWindowOpen = false;
  String _lastText = '';

  /// The game.
  GameState get state => _state;

  /// The story.
  Story get story => engine.story;

  /// What can be seen in the chats, on the board and in the profiles.
  Transcript get transcript => _transcript;

  /// Things that happen, one by one.
  Stream<Moment> get moments => _moments.stream;

  /// [text] with the name of the player and everybody else put in.
  String fill(String text) => story.words.fill(text, _state);

  /// The short name of [person].
  String nameOf(String person) => fill(story.people[person]!.name);

  /// The name of [chat], also before anybody has written there.
  String titleOf(String chat) =>
      _transcript.chats[chat]?.title ?? fill(story.chats[chat]!.title);

  /// What the story waits for.
  Waiting get waiting => _waiting;

  /// The node that is waiting or about to arrive.
  Node? get node => _node;

  /// What somebody is doing right now.
  Activity? get activity => _activity;

  /// The chat that is on the screen.
  String? get openChat => _openChat;

  /// The chat in which the story goes on, when that is another one.
  String? get waitingChat => _waiting == Waiting.chat ? _node?.chat : null;

  /// The chat in which the story goes on, wherever the player is.
  String? get storyChat => _node?.chat ?? _lastChat;

  /// The call that is going on.
  CallNode? get call => _call;

  /// Whether the three minutes at 2:07 are running.
  bool get isWindowOpen => _isWindowOpen;

  /// The day that is being played.
  Day? get day => story.days[_state.current];

  /// How many of tonight's puzzles are solved.
  int get solvedTonight {
    final day = this.day;
    if (day == null) return 0;
    return _state.log!.events
        .where((event) => day.node(event.node) is PuzzleNode)
        .length;
  }

  /// Whether it was 2:07 already on this day.
  bool get hadWindow {
    final day = this.day;
    if (day == null) return false;
    return _state.log!.events.any(
      (event) => day.node(event.node) is WindowNode,
    );
  }

  /// The story's own clock: when the last thing happened.
  DateTime? get storyTime {
    final day = this.day;
    final log = _state.log;
    if (day == null || log == null) return null;
    for (final event in log.events.reversed) {
      final node = day.node(event.node);
      final at = node?.frame.at;
      if (at != null && !(node!.frame.isQuiet)) return day.timeOf(at);
    }
    final at = _node?.frame.at;
    return at == null ? day.date : day.timeOf(at);
  }

  /// How many entries of [chat] the player has not seen.
  int unseen(String chat) {
    final count = _transcript.chats[chat]?.entries.length ?? 0;
    if (_transcript.side != null) return 0;
    final seen = _state.seen[chat] ?? 0;
    return count > seen ? count - seen : 0;
  }

  /// The story goes on.
  void resume() {
    if (_isRunning) return;
    _isRunning = true;
    _run();
  }

  /// The story stops, for example while the app is in the background.
  void pause() {
    _isRunning = false;
    _cancel();
    _activity = null;
    notifyListeners();
  }

  /// [chat] is on the screen.
  void enter(String chat) {
    _openChat = chat;
    _markSeen(chat);
    _restart();
  }

  /// [chat] is not on the screen any more.
  void leave(String chat) {
    if (_openChat != chat) return;
    _markSeen(chat);
    _openChat = null;
    _restart();
  }

  /// The player does not want to wait for the next message.
  void hurry() {
    final node = _node;
    if (_timer == null || node == null) return;
    _play(node, _phases, _phases.length);
  }

  /// The player takes the reply with the number [index].
  void choose(int index) {
    final node = _node! as ChoiceNode;
    _keep(engine.choose(_state, node, index));
    _lastText = node.options[index].text;
    if (_lastText.isNotEmpty && _call == null) _moments.add(const Sent());
    _run();
  }

  /// The player typed [text].
  void answer(String text) {
    final node = _node! as AskNode;
    _keep(engine.answer(_state, node, text));
    _lastText = text;
    _moments.add(const Sent());
    _run();
  }

  /// The player made a wrong attempt at the puzzle.
  void miss() => _update(engine.miss(_state));

  /// The player read one more hint.
  void readHint() => _update(engine.readHint(_state));

  /// Whether the answer of the puzzle can be shown.
  bool get canShowAnswer => switch (_node) {
    final PuzzleNode node => engine.canShowAnswer(_state, node),
    _ => false,
  };

  /// The puzzle is solved, or its answer was [shown]. The story goes on when
  /// the puzzle has left the screen.
  void solve({bool shown = false}) {
    final node = _node! as PuzzleNode;
    _keep(engine.solve(_state, node, shown: shown));
    _lastText = '';
    _run();
  }

  /// Whether the player has to call: somebody else, or back.
  bool get hasToCall => switch (_node) {
    CallNode(:final id, :final isOutgoing) when _waiting == Waiting.call =>
      _call == null && (isOutgoing || _declined == id),
    _ => false,
  };

  /// Whether the phone is ringing.
  bool get isRinging => _waiting == Waiting.call && _call == null && !hasToCall;

  /// The player does not pick up. The story waits until they call back.
  void decline() {
    _declined = _node?.id;
    notifyListeners();
  }

  /// The player picks up, or dials.
  void pickUp() {
    final node = _node! as CallNode;
    _keep(engine.play(_state, node));
    _call = node;
    _run();
  }

  /// In a call, the screen says when a line was spoken or read.
  void finishCallPart() {
    final node = _node;
    if (_call == null || node == null) return;
    _commit(node);
    if (node is HangupNode) _call = null;
    _run();
  }

  /// The screen has shown that it is 2:07.
  void openWindow() {
    final node = _node! as WindowNode;
    _commit(node);
    _run();
  }

  /// The player has read the end of the day.
  void finishDay() {
    _commit(_node! as EndNode);
    _run();
  }

  /// Begins the day or side story [id], or goes on with it.
  void begin(String id) => _jump(engine.begin(_state, id));

  /// Forgets [id] and begins it again.
  void replay(String id) => _jump(engine.replay(_state, id));

  /// The next main day, when the one before it is over.
  String? get nextDay {
    final order = story.mainDays;
    for (final id in order) {
      final log = _state.logs[id];
      if (log == null) return engine.canBegin(_state, id) ? id : null;
      if (!log.isFinished) return id;
    }
    return null;
  }

  /// The main day that was begun last. After a side story the chats go back to
  /// it.
  String? get lastMainDay {
    for (final id in story.mainDays.reversed) {
      if (_state.logs.containsKey(id)) return id;
    }
    return null;
  }

  /// Puts [emoji] on an entry of a chat, or takes it away.
  void react(String entry, String emoji) =>
      _update(engine.react(_state, entry, emoji));

  /// Gems from the shop.
  void addGems(int gems) => _update(engine.addGems(_state, gems));

  /// Switches the premium pass on or off.
  void setPass({required bool isActive}) =>
      _update(engine.setPass(_state, isActive: isActive));

  @override
  void dispose() {
    _cancel();
    unawaited(_moments.close());
    super.dispose();
  }

  void _jump(GameState state) {
    _cancel();
    _transcript = Transcript(story, state);
    _state = _transcript.side == null ? _withoutLostMessages(state) : state;
    _call = _openCallOf(state);
    _isWindowOpen = _hasOpenWindow(state);
    _lastChat = _lastChatOf(state);
    _lastText = '';
    _announced = null;
    _declined = null;
    onSave(_state);
    _run();
  }

  /// After a day begins again there are fewer messages than the player has
  /// seen. The new ones must count as new.
  GameState _withoutLostMessages(GameState state) => state.copyWith(
    seen: Map.unmodifiable({
      for (final MapEntry(key: chat, value: seen) in state.seen.entries)
        chat: math.min(seen, _transcript.chats[chat]?.entries.length ?? 0),
    }),
  );

  void _update(GameState state) {
    _state = state;
    onSave(state);
    notifyListeners();
  }

  void _restart() {
    _cancel();
    _run();
  }

  void _cancel() {
    _timer?.cancel();
    _timer = null;
  }

  /// Goes on until something takes time or needs the player.
  void _run() {
    if (_timer != null) return;
    while (true) {
      final node = engine.next(_state);
      _node = node;
      _activity = null;
      _waiting = _whatFor(node);
      if (node == null || !_isRunning) break;
      if (_waiting == Waiting.nothing || _needsAnnouncing(node)) {
        final phases = _phasesOf(node);
        if (phases.isNotEmpty) {
          _waiting = Waiting.nothing;
          _play(node, phases, 0);
          break;
        }
      }
      if (_waiting != Waiting.nothing) break;
      _commit(node);
    }
    notifyListeners();
  }

  /// Whether there is a short pause before the player has to do something.
  bool _needsAnnouncing(Node node) =>
      _call == null && _waiting != Waiting.chat && _announced != node.id;

  Waiting _whatFor(Node? node) {
    if (node == null) return Waiting.finished;
    if (_call != null) {
      return switch (node) {
        ChoiceNode() => Waiting.reply,
        CallPartNode() || BeatNode() => Waiting.call,
        _ => Waiting.nothing,
      };
    }
    if (node is WindowNode && node.isOpening) return Waiting.window;
    final chat = node.chat;
    if (chat != null && chat != _openChat && !node.frame.isQuiet) {
      final isNew = chat != _lastChat;
      final arrives = switch (node) {
        MessageNode(:final isMine) => !isMine && isNew,
        CallNode(:final isOutgoing) => !isOutgoing && isNew,
        MissedNode() => true,
        BeatNode() ||
        SeenNode() ||
        TicksNode() ||
        RenameNode() ||
        TypingNode() ||
        ReactNode() => isNew,
        _ => false,
      };
      if (!arrives) return Waiting.chat;
    }
    return switch (node) {
      ChoiceNode() => Waiting.reply,
      AskNode() => Waiting.answer,
      PuzzleNode() => Waiting.puzzle,
      CallNode() => Waiting.call,
      EndNode() => Waiting.dayEnd,
      _ => Waiting.nothing,
    };
  }

  List<Phase> _phasesOf(Node node) {
    if (node.frame.isQuiet || _call != null) return const [];
    final isHere = node.chat == null || node.chat == _openChat;
    // Small things in a chat that nobody looks at take no time.
    final isSmall = switch (node) {
      MessageNode() || CallNode() || MissedNode() || WindowNode() => false,
      _ => true,
    };
    if (!isHere && isSmall) return const [];
    final text = switch (node) {
      SayNode(:final text) ||
      VoiceNode(:final text) => story.words.fill(text, _state),
      _ => '',
    };
    return tempo.before(
      node,
      text: text,
      typingSpeed: _speedOf(node),
      lastText: _lastText,
    );
  }

  int _speedOf(Node node) => switch (node) {
    MessageNode(isMine: false, :final message) =>
      story.people[story.words.personOf(message.from, _state)]?.speed ?? 55,
    _ => 55,
  };

  /// Shows the phase [index], and after the last one the thing itself.
  void _play(Node node, List<Phase> phases, int index) {
    _cancel();
    _phases = phases;
    if (index < phases.length) {
      final phase = phases[index];
      _activity = _activityOf(node, phase);
      _timer = Timer(phase.length, () {
        _play(node, phases, index + 1);
        if (index + 1 < phases.length) notifyListeners();
      });
      return;
    }
    if (_whatFor(node) == Waiting.nothing) {
      _commit(node);
    } else {
      _announced = node.id;
    }
    _run();
  }

  Activity? _activityOf(Node node, Phase phase) {
    final chat = node.chat;
    if (chat == null || phase.doing == Doing.waiting) return null;
    final from = switch (node) {
      MessageNode(:final message) => message.from,
      TypingNode(:final from) => from,
      _ => null,
    };
    if (from == null) return null;
    return Activity(
      chat: chat,
      person: from == 'me' ? null : story.words.personOf(from, _state),
      doing: phase.doing,
      length: phase.length,
      draft: node is SayNode && from == 'me'
          ? story.words.fill(node.text, _state)
          : null,
    );
  }

  /// Plays [node] and tells everybody about it.
  void _commit(Node node) {
    _keep(engine.play(_state, node));
    final chat = node.chat;
    switch (node) {
      case MessageNode(:final isMine) when !node.frame.isQuiet && chat != null:
        final entry = _transcript.chats[chat]!.entries.last;
        _lastText = entry is MessageEntry ? entry.text : '';
        _moments.add(
          isMine
              ? const Sent()
              : Arrived(chat, entry, isHere: chat == _openChat),
        );
      case NoteNode(:final text):
        _lastText = text;
      case MissedNode() when !node.frame.isQuiet && chat != null:
        final entry = _transcript.chats[chat]!.entries.last;
        _moments.add(Arrived(chat, entry, isHere: chat == _openChat));
      case ClueNode(:final clue):
        final card = story.clue(clue);
        if (card != null) _moments.add(Found(card));
      case WindowNode(:final isOpening):
        _isWindowOpen = isOpening;
        _lastText = '';
      case BeatNode():
        _lastText = '';
      case EndNode():
        // On one night the three minutes do not end by themselves.
        _isWindowOpen = false;
      default:
        break;
    }
  }

  void _keep(GameState state) {
    _state = state;
    final event = state.log!.events.last;
    _transcript.add(event, state);
    final node = day!.node(event.node);
    final chat = node?.chat;
    if (chat != null) {
      if (!node!.frame.isQuiet) _lastChat = chat;
      if (chat == _openChat) {
        _markSeen(chat, isSaving: false);
      }
    }
    onSave(_state);
  }

  void _markSeen(String chat, {bool isSaving = true}) {
    if (_transcript.side != null) return;
    final count = _transcript.chats[chat]?.entries.length ?? 0;
    final marked = engine.markSeen(_state, chat, count);
    if (identical(marked, _state)) return;
    _state = marked;
    if (isSaving) onSave(marked);
  }

  /// The call that was going on when the game was saved.
  CallNode? _openCallOf(GameState state) {
    CallNode? call;
    for (final node in _played(state)) {
      if (node is CallNode) call = node;
      if (node is HangupNode) call = null;
    }
    return call;
  }

  bool _hasOpenWindow(GameState state) {
    var isOpen = false;
    for (final node in _played(state)) {
      if (node is WindowNode) isOpen = node.isOpening;
    }
    return isOpen && !(state.log?.isFinished ?? true);
  }

  String? _lastChatOf(GameState state) {
    String? chat;
    for (final node in _played(state)) {
      if (!node.frame.isQuiet) chat = node.chat ?? chat;
    }
    return chat;
  }

  Iterable<Node> _played(GameState state) sync* {
    final log = state.log;
    if (log == null) return;
    final day = story.days[log.day]!;
    for (final event in log.events) {
      final node = day.node(event.node);
      if (node != null) yield node;
    }
  }
}
