import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/effects.dart';
import 'package:last_seen_207/engine/puzzle.dart';
import 'package:last_seen_207/engine/rule.dart';

/// How a message is typed.
enum Pace {
  /// In this person's own speed.
  normal,

  /// Starts to type, stops, and starts again.
  hesitant,

  /// Takes longer than usual.
  slow,

  /// In a hurry.
  fast,

  /// Is there at once.
  instant;

  /// Reads the `pace` of a line.
  static Pace of(JsonReader json) => switch (json.optional<String>('pace')) {
    null => normal,
    'hes' => hesitant,
    'slow' => slow,
    'fast' => fast,
    'now' => instant,
    final pace => throw DataFormatException(
      '${json.where}.pace: "$pace" is not known',
    ),
  };
}

/// What every node has.
final class NodeFrame {
  /// Creates the frame.
  const NodeFrame({
    required this.id,
    this.chat,
    this.at,
    this.next,
    this.rule,
    this.isQuiet = false,
  });

  /// Reads the frame. [following] is the node below, where the story goes when
  /// the node does not say anything else.
  factory NodeFrame.fromJson(JsonReader json, String? following) => NodeFrame(
    id: json.required<String>('id'),
    chat: json.optional<String>('thread'),
    at: json.optional<int>('at'),
    next: json.optional<String>('next') ?? following,
    rule: json.has('if') ? Rule.fromJson(json.object('if')) : null,
    isQuiet: json.optional<bool>('quiet') ?? false,
  );

  /// The id, which a saved game refers to.
  final String id;

  /// The chat it belongs to.
  final String? chat;

  /// When it happens, in seconds after midnight of the day's date.
  final int? at;

  /// The node after this one. Null at the end of a day.
  final String? next;

  /// The node is skipped when this does not hold.
  final Rule? rule;

  /// Whether it arrives without a sound, as something that came before.
  final bool isQuiet;
}

/// One step of a day.
sealed class Node {
  const Node(this.frame);

  /// Reads a node.
  factory Node.fromJson(JsonReader json, {String? following}) {
    final frame = NodeFrame.fromJson(json, following);
    final type = json.required<String>('type');
    String from() => json.required<String>('from');
    String text() => json.required<String>('text');
    MessageFrame message() => MessageFrame.fromJson(json);
    return switch (type) {
      'say' => SayNode(frame, message(), text: text()),
      'voice' => VoiceNode(
        frame,
        message(),
        text: text(),
        audio: json.optional<String>('audio'),
        voice: json.optional<String>('voice'),
      ),
      'photo' => PhotoNode(
        frame,
        message(),
        picture: json.required<String>('picture'),
        caption: json.optional<String>('text') ?? '',
        isForPass: json.optional<bool>('pass') ?? false,
      ),
      'doc' => DocNode(
        frame,
        message(),
        title: json.required<String>('title'),
        caption: json.optional<String>('text') ?? '',
        rows: [
          for (final row in json.list<List<Object?>>('rows'))
            [for (final cell in row) cell! as String],
        ],
      ),
      'place' => PlaceNode(
        frame,
        message(),
        title: json.required<String>('title'),
        text: json.optional<String>('text') ?? '',
      ),
      'note' => NoteNode(frame, text: text()),
      'typing' => TypingNode(frame, from: from()),
      'retract' => RetractNode(frame, message: json.required<String>('of')),
      'edit' => EditNode(
        frame,
        message: json.required<String>('of'),
        text: text(),
      ),
      'react' => ReactNode(
        frame,
        from: from(),
        message: json.required<String>('of'),
        emoji: json.required<String>('emoji'),
      ),
      'seen' => SeenNode(frame, text: json.optional<String>('text')),
      'ticks' => TicksNode(
        frame,
        level: Ticks.values.byName(json.required<String>('level')),
      ),
      'rename' => RenameNode(
        frame,
        title: json.required<String>('title'),
        face: json.optional<String>('face'),
      ),
      'beat' => BeatNode(frame, seconds: json.required<int>('seconds')),
      'window' => WindowNode(
        frame,
        isOpening: json.optional<bool>('open') ?? false,
      ),
      'clue' => ClueNode(frame, clue: json.required<String>('clue')),
      'fact' => FactNode(
        frame,
        about: json.required<String>('about'),
        text: text(),
      ),
      'set' => SetNode(frame, Effects.fromJson(json.object('effects'))),
      'ask' => AskNode(
        frame,
        value: json.required<String>('var'),
        hint: json.required<String>('hint'),
        maxLength: json.required<int>('max'),
        text: text(),
      ),
      'choice' => ChoiceNode(
        frame,
        options: json.objects('options', Option.fromJson),
      ),
      'branch' => BranchNode(
        frame,
        cases: json.objects('cases', BranchCase.fromJson),
      ),
      'puzzle' => PuzzleNode(frame, Puzzle.fromJson(json.object('puzzle'))),
      'call' => CallNode(
        frame,
        from: from(),
        isOutgoing: json.optional<bool>('out') ?? false,
        isVideo: json.optional<bool>('video') ?? false,
        picture: json.optional<String>('picture'),
      ),
      'missed' => MissedNode(
        frame,
        from: from(),
        isVideo: json.optional<bool>('video') ?? false,
      ),
      'line' => LineNode(
        frame,
        from: from(),
        text: text(),
        audio: json.optional<String>('audio'),
        voice: json.optional<String>('voice'),
        shown: CallPicture.fromJson(json),
      ),
      'sheet' => SheetNode(
        frame,
        text: text(),
        shown: CallPicture.fromJson(json),
      ),
      'sound' => SoundNode(
        frame,
        text: text(),
        shown: CallPicture.fromJson(json),
      ),
      'hangup' => HangupNode(frame),
      'end' => EndNode(
        frame,
        text: text(),
        ending: json.optional<String>('ending'),
        title: json.optional<String>('title'),
      ),
      _ => throw DataFormatException('${json.where}.type: "$type" is unknown'),
    };
  }

  /// What every node has.
  final NodeFrame frame;

  /// The id, which a saved game refers to.
  String get id => frame.id;

  /// The chat it belongs to. Null for things that happen behind the scenes.
  String? get chat => frame.chat;
}

/// What every message has.
final class MessageFrame {
  /// Creates the frame.
  const MessageFrame({
    required this.from,
    this.quote,
    this.pace = Pace.normal,
    this.effects = Effects.none,
  });

  /// Reads the frame.
  factory MessageFrame.fromJson(JsonReader json) => MessageFrame(
    from: json.required<String>('from'),
    quote: json.optional<String>('quote'),
    pace: Pace.of(json),
    effects: json.has('effects')
        ? Effects.fromJson(json.object('effects'))
        : Effects.none,
  );

  /// A person, a role, or `me`.
  final String from;

  /// The message this one answers: a node of this day, or `d01/` and a node.
  final String? quote;

  /// How it is typed.
  final Pace pace;

  /// What changes when it arrives.
  final Effects effects;
}

/// Something somebody sends.
sealed class MessageNode extends Node {
  const MessageNode(super.frame, this.message);

  /// Who sends it, and how.
  final MessageFrame message;

  /// Whether the player sends it.
  bool get isMine => message.from == 'me';
}

/// A text.
final class SayNode extends MessageNode {
  /// Creates the node.
  const SayNode(super.frame, super.message, {required this.text});

  /// The words.
  final String text;
}

/// A voice note.
final class VoiceNode extends MessageNode {
  /// Creates the node.
  const VoiceNode(
    super.frame,
    super.message, {
    required this.text,
    this.audio,
    this.voice,
  });

  /// The words, for everybody who cannot or does not want to listen.
  final String text;

  /// The recording, without the person who speaks.
  final String? audio;

  /// Whose voice it is, if it is not the sender's.
  final String? voice;
}

/// A picture.
final class PhotoNode extends MessageNode {
  /// Creates the node.
  const PhotoNode(
    super.frame,
    super.message, {
    required this.picture,
    required this.caption,
    this.isForPass = false,
  });

  /// The picture's id.
  final String picture;

  /// What the sender writes below it.
  final String caption;

  /// Whether only players with the pass can see it.
  final bool isForPass;
}

/// A document: a few rows of text.
final class DocNode extends MessageNode {
  /// Creates the node.
  const DocNode(
    super.frame,
    super.message, {
    required this.title,
    required this.caption,
    required this.rows,
  });

  /// The name of the document.
  final String title;

  /// What the sender writes below it.
  final String caption;

  /// The lines, each with one or more cells.
  final List<List<String>> rows;
}

/// A shared place.
final class PlaceNode extends MessageNode {
  /// Creates the node.
  const PlaceNode(
    super.frame,
    super.message, {
    required this.title,
    required this.text,
  });

  /// The name of the place.
  final String title;

  /// The address.
  final String text;
}

/// A line that nobody sends: what one sees, hears or remembers.
final class NoteNode extends Node {
  /// Creates the node.
  const NoteNode(super.frame, {required this.text});

  /// The words.
  final String text;
}

/// Somebody starts to type, and stops again.
final class TypingNode extends Node {
  /// Creates the node.
  const TypingNode(super.frame, {required this.from});

  /// Who types.
  final String from;
}

/// Somebody deletes a message.
final class RetractNode extends Node {
  /// Creates the node.
  const RetractNode(super.frame, {required this.message});

  /// The message that disappears.
  final String message;
}

/// Somebody changes a message.
final class EditNode extends Node {
  /// Creates the node.
  const EditNode(super.frame, {required this.message, required this.text});

  /// The message that changes.
  final String message;

  /// What it says now.
  final String text;
}

/// Somebody puts an emoji on a message.
final class ReactNode extends Node {
  /// Creates the node.
  const ReactNode(
    super.frame, {
    required this.from,
    required this.message,
    required this.emoji,
  });

  /// Who does it.
  final String from;

  /// The message.
  final String message;

  /// The emoji.
  final String emoji;
}

/// The line under the name changes: when somebody was here last.
final class SeenNode extends Node {
  /// Creates the node.
  const SeenNode(super.frame, {this.text});

  /// What it says. Null goes back to what the app works out by itself.
  final String? text;
}

/// How far the player's messages get in a chat.
enum Ticks {
  /// They leave this phone, and arrive nowhere.
  sent,

  /// They arrive on a phone that nobody looks at.
  delivered,

  /// They are read.
  read,
}

/// From now on the player's messages in this chat get this far. That counts
/// for the older ones too.
final class TicksNode extends Node {
  /// Creates the node.
  const TicksNode(super.frame, {required this.level});

  /// How far.
  final Ticks level;
}

/// A chat gets another name.
final class RenameNode extends Node {
  /// Creates the node.
  const RenameNode(super.frame, {required this.title, this.face});

  /// The new name.
  final String title;

  /// Whose picture the chat shows from now on.
  final String? face;
}

/// A moment in which nobody does anything.
final class BeatNode extends Node {
  /// Creates the node.
  const BeatNode(super.frame, {required this.seconds});

  /// How long it is.
  final int seconds;
}

/// The three minutes at 2:07 begin or end.
final class WindowNode extends Node {
  /// Creates the node.
  const WindowNode(super.frame, {required this.isOpening});

  /// Whether they begin.
  final bool isOpening;
}

/// A clue goes on the board.
final class ClueNode extends Node {
  /// Creates the node.
  const ClueNode(super.frame, {required this.clue});

  /// The clue's id.
  final String clue;
}

/// The player learns something about somebody.
final class FactNode extends Node {
  /// Creates the node.
  const FactNode(super.frame, {required this.about, required this.text});

  /// A person, a role, or `me`.
  final String about;

  /// What is true.
  final String text;
}

/// Something changes behind the scenes.
final class SetNode extends Node {
  /// Creates the node.
  const SetNode(super.frame, this.effects);

  /// What changes.
  final Effects effects;
}

/// The player types something.
final class AskNode extends Node {
  /// Creates the node.
  const AskNode(
    super.frame, {
    required this.value,
    required this.hint,
    required this.maxLength,
    required this.text,
  });

  /// The value that is set, such as `name`.
  final String value;

  /// What stands in the empty field.
  final String hint;

  /// The longest answer.
  final int maxLength;

  /// What the player sends, with the value in braces.
  final String text;
}

/// One thing the player can answer.
final class Option {
  /// Creates an option.
  const Option({
    required this.text,
    this.label,
    this.next,
    this.effects = Effects.none,
    this.cost = 0,
    this.rule,
    this.isForPass = false,
    this.lockedHint,
  });

  /// Reads an option.
  factory Option.fromJson(JsonReader json) => Option(
    text: json.optional<String>('text') ?? '',
    label: json.optional<String>('label'),
    next: json.optional<String>('next'),
    effects: json.has('effects')
        ? Effects.fromJson(json.object('effects'))
        : Effects.none,
    cost: json.optional<int>('cost') ?? 0,
    rule: json.has('if') ? Rule.fromJson(json.object('if')) : null,
    isForPass: json.optional<bool>('pass') ?? false,
    lockedHint: json.optional<String>('lock'),
  );

  /// What the player sends. Empty when the option is something one does.
  final String text;

  /// What stands on the button, if it is not the text.
  final String? label;

  /// Where the story goes.
  final String? next;

  /// What changes.
  final Effects effects;

  /// The price in gems.
  final int cost;

  /// The option is open only while this holds.
  final Rule? rule;

  /// Whether only players with the pass can take it.
  final bool isForPass;

  /// Why it is closed. An option without this is hidden while it is closed.
  final String? lockedHint;
}

/// The player answers, or does something.
final class ChoiceNode extends Node {
  /// Creates the node.
  const ChoiceNode(super.frame, {required this.options});

  /// The ways to go.
  final List<Option> options;
}

/// One way of a branch.
final class BranchCase {
  /// Creates a case.
  const BranchCase({required this.rule, required this.next});

  /// Reads a case.
  factory BranchCase.fromJson(JsonReader json) => BranchCase(
    rule: Rule.fromJson(json.object('if')),
    next: json.required<String>('next'),
  );

  /// When this way is taken.
  final Rule rule;

  /// Where it leads.
  final String next;
}

/// The story looks at what happened, and goes one way or another.
final class BranchNode extends Node {
  /// Creates the node.
  const BranchNode(super.frame, {required this.cases});

  /// The ways, of which the first that fits is taken. When none fits, the story
  /// goes to the next node.
  final List<BranchCase> cases;
}

/// The player has to work something out.
final class PuzzleNode extends Node {
  /// Creates the node.
  const PuzzleNode(super.frame, this.puzzle);

  /// What has to be worked out.
  final Puzzle puzzle;
}

/// A call begins.
final class CallNode extends Node {
  /// Creates the node.
  const CallNode(
    super.frame, {
    required this.from,
    this.isOutgoing = false,
    this.isVideo = false,
    this.picture,
  });

  /// Who calls. In an outgoing call this is `me`.
  final String from;

  /// Whether the player calls.
  final bool isOutgoing;

  /// Whether there is a picture.
  final bool isVideo;

  /// What one sees.
  final String? picture;
}

/// Somebody called, and the player did not hear it.
final class MissedNode extends Node {
  /// Creates the node.
  const MissedNode(super.frame, {required this.from, this.isVideo = false});

  /// Who called.
  final String from;

  /// Whether it was a video call.
  final bool isVideo;
}

/// What a line of a video call shows from now on.
final class CallPicture {
  /// Creates the change.
  const CallPicture(this.picture, this.of);

  /// Reads the `picture` and the `tile` of a line, if it has any.
  static CallPicture? fromJson(JsonReader json) {
    final picture = json.optional<String>('picture');
    return picture == null
        ? null
        : CallPicture(picture, json.optional<String>('tile'));
  }

  /// The id of the picture.
  final String picture;

  /// Whose window it is, when several people are in the call.
  final String? of;
}

/// Something that happens during a call.
sealed class CallPartNode extends Node {
  const CallPartNode(super.frame, {this.shown});

  /// What one sees from this line on. Null when nothing changes.
  final CallPicture? shown;
}

/// Somebody says something in a call.
final class LineNode extends CallPartNode {
  /// Creates the node.
  const LineNode(
    super.frame, {
    required this.from,
    required this.text,
    this.audio,
    this.voice,
    super.shown,
  });

  /// Who speaks.
  final String from;

  /// The words.
  final String text;

  /// The recording, without the person who speaks.
  final String? audio;

  /// Whose voice it is, if it is not the speaker's.
  final String? voice;
}

/// A sheet of paper that somebody holds up in a silent call.
final class SheetNode extends CallPartNode {
  /// Creates the node.
  const SheetNode(super.frame, {required this.text, super.shown});

  /// What stands on it.
  final String text;
}

/// What one hears or sees in a call, besides the words.
final class SoundNode extends CallPartNode {
  /// Creates the node.
  const SoundNode(super.frame, {required this.text, super.shown});

  /// The words.
  final String text;
}

/// A call ends.
final class HangupNode extends CallPartNode {
  /// Creates the node.
  const HangupNode(super.frame);
}

/// A day ends.
final class EndNode extends Node {
  /// Creates the node.
  const EndNode(super.frame, {required this.text, this.ending, this.title});

  /// The last words of the day.
  final String text;

  /// The id of the ending, on the last day.
  final String? ending;

  /// The name of the ending.
  final String? title;
}
