import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/puzzle.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/story_engine.dart';

/// One thing in a chat.
sealed class Entry {
  const Entry({required this.id, required this.time});

  /// The day and the node, as `d01/abc123`.
  final String id;

  /// When it happened in the story.
  final DateTime time;
}

/// A message.
final class MessageEntry extends Entry {
  /// Creates a message.
  const MessageEntry({
    required super.id,
    required super.time,
    required this.node,
    required this.person,
    this.text = '',
    this.quoted,
    this.isEdited = false,
    this.isRetracted = false,
    this.reactions = const {},
  });

  /// What was sent. Null for a reply that the player chose or typed.
  final MessageNode? node;

  /// Who sent it. Null is the player.
  final String? person;

  /// The words: the text, the caption, or what is said in a voice note.
  final String text;

  /// The message it answers.
  final MessageEntry? quoted;

  /// Whether the text was changed.
  final bool isEdited;

  /// Whether it was deleted.
  final bool isRetracted;

  /// Emojis on it, by person. The player is `me`.
  final Map<String, String> reactions;

  /// Whether the player sent it.
  bool get isMine => person == null;

  /// The message with some changes.
  MessageEntry copyWith({
    String? text,
    bool? isEdited,
    bool? isRetracted,
    Map<String, String>? reactions,
  }) => MessageEntry(
    id: id,
    time: time,
    node: node,
    person: person,
    text: text ?? this.text,
    quoted: quoted,
    isEdited: isEdited ?? this.isEdited,
    isRetracted: isRetracted ?? this.isRetracted,
    reactions: reactions ?? this.reactions,
  );
}

/// A line that nobody sent.
final class NoteEntry extends Entry {
  /// Creates a note.
  const NoteEntry({required super.id, required super.time, required this.text});

  /// The words.
  final String text;
}

/// A clue went on the board.
final class ClueEntry extends Entry {
  /// Creates the entry.
  const ClueEntry({required super.id, required super.time, required this.clue});

  /// The clue.
  final Clue clue;
}

/// A puzzle that was solved.
final class PuzzleEntry extends Entry {
  /// Creates the entry.
  const PuzzleEntry({
    required super.id,
    required super.time,
    required this.puzzle,
    required this.wasShown,
  });

  /// The puzzle.
  final Puzzle puzzle;

  /// Whether the player looked at the answer.
  final bool wasShown;
}

/// The three minutes at 2:07 began or ended.
final class WindowEntry extends Entry {
  /// Creates the entry.
  const WindowEntry({
    required super.id,
    required super.time,
    required this.isOpening,
  });

  /// Whether they began.
  final bool isOpening;
}

/// Something that was said or happened in a call.
final class CallLine {
  /// Creates a line.
  const CallLine({required this.node, required this.text, this.person});

  /// What happened. Null for something the player said or did.
  final CallPartNode? node;

  /// Who speaks. Null when it is the player, or nobody.
  final String? person;

  /// The words.
  final String text;
}

/// A call.
final class CallEntry extends Entry {
  /// Creates a call.
  const CallEntry({
    required super.id,
    required super.time,
    required this.person,
    required this.isVideo,
    required this.isOutgoing,
    this.isMissed = false,
    this.end,
    this.lines = const [],
  });

  /// Who called, or null when it was the player.
  final String? person;

  /// Whether there was a picture.
  final bool isVideo;

  /// Whether the player called.
  final bool isOutgoing;

  /// Whether nobody picked up.
  final bool isMissed;

  /// When it was over. Null while it goes on.
  final DateTime? end;

  /// What was said.
  final List<CallLine> lines;

  /// The call with some changes.
  CallEntry copyWith({DateTime? end, List<CallLine>? lines}) => CallEntry(
    id: id,
    time: time,
    person: person,
    isVideo: isVideo,
    isOutgoing: isOutgoing,
    isMissed: isMissed,
    end: end ?? this.end,
    lines: lines ?? this.lines,
  );
}

/// What a chat looks like right now.
final class ChatLog {
  ChatLog._(this.title, this.face);

  /// The name at the top.
  String title;

  /// The person whose picture the chat shows. Null in a group.
  String? face;

  /// Everything in it, from old to new.
  final List<Entry> entries = [];

  /// The line under the name, when the story says what it is.
  String? presence;

  /// How far the player's messages get.
  Ticks ticks = Ticks.read;
}

/// Two cards that were tied together, and the episode in which it happened.
final class Thread {
  /// Creates a thread.
  const Thread(this.link, this.episode);

  /// The cards, and what one understands.
  final CardLink link;

  /// The number of the episode.
  final int episode;
}

/// Everything the player can look at, put together from what happened.
///
/// A side story has its own: its messages do not mix with the chats.
final class Transcript {
  /// Puts together what happened in [state].
  Transcript(this.story, GameState state) {
    final day = story.days[state.current];
    _side = (day?.isSide ?? false) ? day!.id : null;
    for (final id in [...story.mainDays, ..._sides]) {
      final log = state.logs[id];
      if (log == null) continue;
      for (final event in log.events) {
        _add(story.days[id]!, event, state);
      }
    }
  }

  /// The story.
  final Story story;

  /// The side story whose chats these are, or null.
  String? get side => _side;
  String? _side;

  /// The chats in which something happened, by id.
  final Map<String, ChatLog> chats = {};

  /// What is known about somebody, by person. The player is `me`.
  final Map<String, List<String>> facts = {};

  /// The clues on the board, by episode.
  final Map<int, List<Clue>> clues = {};

  /// The cards that were tied together.
  final List<Thread> threads = [];

  /// Counts the chats' changes, so that a list knows when to sort itself again.
  final List<String> order = [];

  /// The names and faces that the story gave to chats. A side story takes them
  /// from the days before it.
  final Map<String, RenameNode> _names = {};
  CallEntry? _call;
  String? _callChat;

  Iterable<String> get _sides => [
    for (final episode in story.episodes) ...episode.sides,
  ];

  /// Adds [event], which just happened in [state].
  void add(Event event, GameState state) =>
      _add(story.days[state.current]!, event, state);

  void _add(Day day, Event event, GameState state) {
    final node = day.node(event.node);
    if (node == null) return;
    _learn(day, node, event, state);
    // Chats show either the story or one side story.
    if (day.isSide ? day.id != _side : _side != null) return;
    _show(day, node, event, state);
  }

  /// What [chat] looks like before anybody has written in it.
  ChatLog emptyChat(String chat, GameState state) {
    final known = _names[chat];
    final info = story.chats[chat]!;
    final face = known?.face ?? (info.isUnknown ? null : info.main);
    return ChatLog._(
      story.words.fill(known?.title ?? info.title, state),
      face == null ? null : story.words.personOf(face, state),
    );
  }

  void _learn(Day day, Node node, Event event, GameState state) {
    switch (node) {
      case FactNode(:final about, :final text):
        final person = story.words.personOf(about, state);
        (facts[person] ??= []).add(story.words.fill(text, state));
      case RenameNode(:final chat?) when !day.isSide || day.id == _side:
        _names[chat] = node;
      case ClueNode(:final clue):
        final card = story.clue(clue);
        if (card != null) (clues[day.episode] ??= []).add(_filled(card, state));
      case PuzzleNode(puzzle: ConnectPuzzle(:final links)):
        for (final link in links) {
          final words = story.words.fill(link.text, state);
          final filled = CardLink(a: link.a, b: link.b, text: words);
          threads.add(Thread(filled, day.episode));
        }
      default:
        break;
    }
  }

  Clue _filled(Clue clue, GameState state) => Clue(
    id: clue.id,
    title: story.words.fill(clue.title, state),
    text: story.words.fill(clue.text, state),
    picture: clue.picture,
  );

  void _show(Day day, Node node, Event event, GameState state) {
    final chat = node.chat;
    if (chat == null) return;
    final log = chats.putIfAbsent(chat, () => emptyChat(chat, state));
    final id = '${day.id}/${node.id}';
    final time = day.timeOf(node.frame.at ?? 0);
    String fill(String text) => story.words.fill(text, state);
    String? personOf(String from) =>
        from == 'me' ? null : story.words.personOf(from, state);

    void put(Entry entry) {
      log.entries.add(entry);
      order
        ..remove(chat)
        ..add(chat);
    }

    MessageEntry? find(String target) {
      final full = target.contains('/') ? target : '${day.id}/$target';
      for (final entry in log.entries.reversed) {
        if (entry.id == full && entry is MessageEntry) return entry;
      }
      return null;
    }

    void change(String target, MessageEntry Function(MessageEntry) edit) {
      final found = find(target);
      if (found == null) return;
      log.entries[log.entries.lastIndexOf(found)] = edit(found);
    }

    void callLine(CallPartNode? part, String? person, String text) {
      final call = _call;
      if (call == null || _callChat != chat || text.isEmpty) return;
      _replaceCall(
        log,
        call.copyWith(
          lines: [
            ...call.lines,
            CallLine(node: part, person: person, text: text),
          ],
        ),
      );
    }

    void mine(String text) {
      if (_call != null && _callChat == chat) {
        callLine(null, null, text);
      } else {
        put(
          MessageEntry(
            id: id,
            time: time,
            node: null,
            person: null,
            text: text,
          ),
        );
      }
    }

    switch (node) {
      case MessageNode(:final message):
        put(
          MessageEntry(
            id: id,
            time: time,
            node: node,
            person: personOf(message.from),
            text: fill(_textOf(node)),
            quoted: message.quote == null ? null : find(message.quote!),
          ),
        );
      case NoteNode(:final text):
        put(NoteEntry(id: id, time: time, text: fill(text)));
      case RetractNode(:final message):
        change(message, (entry) => entry.copyWith(isRetracted: true));
      case EditNode(:final message, :final text):
        change(
          message,
          (entry) => entry.copyWith(text: fill(text), isEdited: true),
        );
      case ReactNode(:final message, :final emoji, :final from):
        change(
          message,
          (entry) => entry.copyWith(
            reactions: {...entry.reactions, personOf(from) ?? 'me': emoji},
          ),
        );
      case SeenNode(:final text):
        log.presence = text;
      case TicksNode(:final level):
        log.ticks = level;
      case RenameNode(:final title, :final face):
        log.title = fill(title);
        if (face != null) log.face = personOf(face);
      case WindowNode(:final isOpening):
        put(WindowEntry(id: id, time: time, isOpening: isOpening));
      case ClueNode(:final clue):
        final card = story.clue(clue);
        if (card != null) {
          put(ClueEntry(id: id, time: time, clue: _filled(card, state)));
        }
      case PuzzleNode(:final puzzle):
        put(
          PuzzleEntry(
            id: id,
            time: time,
            puzzle: puzzle,
            wasShown: event.value == answerShown,
          ),
        );
      case AskNode(:final text, :final value):
        final said = text.replaceAll('{$value}', event.value ?? '');
        mine(fill(said));
      case ChoiceNode(:final options):
        final option = options[int.parse(event.value!)];
        if (option.text.isNotEmpty) mine(fill(option.text));
      case CallNode(:final from, :final isVideo, :final isOutgoing):
        final call = CallEntry(
          id: id,
          time: time,
          person: personOf(from),
          isVideo: isVideo,
          isOutgoing: isOutgoing,
        );
        put(call);
        _call = call;
        _callChat = chat;
      case MissedNode(:final from, :final isVideo):
        put(
          CallEntry(
            id: id,
            time: time,
            person: personOf(from),
            isVideo: isVideo,
            isOutgoing: false,
            isMissed: true,
          ),
        );
      case LineNode(:final from, :final text):
        callLine(node, personOf(from), fill(text));
      case SheetNode(:final text) || SoundNode(:final text):
        callLine(node as CallPartNode, null, fill(text));
      case HangupNode():
        final call = _call;
        if (call != null) _replaceCall(log, call.copyWith(end: time));
        _call = null;
        _callChat = null;
      case TypingNode() ||
          BeatNode() ||
          FactNode() ||
          SetNode() ||
          BranchNode() ||
          EndNode():
        break;
    }
  }

  void _replaceCall(ChatLog log, CallEntry call) {
    final place = log.entries.lastIndexWhere((entry) => entry.id == call.id);
    if (place >= 0) log.entries[place] = call;
    _call = call;
  }

  static String _textOf(MessageNode node) => switch (node) {
    SayNode(:final text) => text,
    VoiceNode(:final text) => text,
    PhotoNode(:final caption) => caption,
    DocNode(:final caption) => caption,
    PlaceNode(:final text) => text,
  };
}
