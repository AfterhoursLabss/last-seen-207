import 'package:last_seen_207/engine/condition.dart';
import 'package:last_seen_207/engine/effects.dart';
import 'package:last_seen_207/engine/json_reader.dart';

/// One step of an episode. See docs/DATA_MODEL.md for what each type does.
sealed class StoryNode {
  const StoryNode(this.id);

  /// Reads a node from a story file.
  factory StoryNode.fromJson(String id, JsonReader json) {
    final type = json.required<String>('type');
    String text(String key) => json.required<String>(key);
    switch (type) {
      case 'system':
        return SystemNode(
          id,
          threadId: text('thread'),
          text: text('text'),
          next: text('next'),
        );
      case 'message':
        return MessageNode(
          id,
          from: text('from'),
          threadId: text('thread'),
          text: text('text'),
          typingMs: json.optional<int>('typingMs'),
          next: text('next'),
        );
      case 'voice':
        return VoiceNode(
          id,
          from: text('from'),
          threadId: text('thread'),
          clip: text('clip'),
          duration: Duration(seconds: json.required<int>('durationSec')),
          transcript: text('transcript'),
          next: text('next'),
        );
      case 'image':
        return ImageNode(
          id,
          from: text('from'),
          threadId: text('thread'),
          asset: text('asset'),
          alt: text('alt'),
          caption: json.optional<String>('caption'),
          next: text('next'),
        );
      case 'call':
        return CallNode(
          id,
          from: text('from'),
          threadId: text('thread'),
          isVideo: switch (text('kind')) {
            'video' => true,
            'voice' => false,
            final other => throw DataFormatException(
              '${json.where}.kind: unknown call kind "$other"',
            ),
          },
          clip: text('clip'),
          duration: Duration(seconds: json.required<int>('durationSec')),
          lines: json.list<String>('lines'),
          next: text('next'),
        );
      case 'choice':
        return ChoiceNode(
          id,
          threadId: text('thread'),
          prompt: json.optional<String>('prompt'),
          options: json.objects('options', ReplyOption.fromJson),
        );
      case 'wait':
        return WaitNode(
          id,
          threadId: json.optional<String>('thread'),
          duration: Duration(seconds: json.required<int>('seconds')),
          label: text('label'),
          notification: json.optional<String>('notification'),
          next: text('next'),
        );
      case 'evidence':
        return EvidenceNode(
          id,
          evidenceId: text('evidenceId'),
          next: text('next'),
        );
      case 'set':
        return SetNode(
          id,
          effects: Effects.fromJson(json.object('effects')),
          next: text('next'),
        );
      case 'branch':
        return BranchNode(
          id,
          cases: json.objects('cases', BranchCase.fromJson),
          otherwise: text('else'),
        );
      case 'puzzle':
        return PuzzleNode(
          id,
          puzzleId: text('puzzleId'),
          onSolved: text('onSolved'),
          onSkipped: text('onSkipped'),
        );
      case 'jump':
        return JumpNode(id, to: text('to'));
      case 'end':
        return EndNode(
          id,
          cliffhanger: text('cliffhanger'),
          nextEpisode: json.optional<String>('nextEpisode'),
        );
      default:
        throw DataFormatException('${json.where}: unknown node type "$type"');
    }
  }

  /// The node's id, unique in its episode and permanent once shipped.
  final String id;

  /// Every node this one can lead to.
  List<String> get targets;
}

/// A node that puts a line into a chat thread.
sealed class LineNode extends StoryNode {
  const LineNode(super.id, {required this.threadId, required this.next});

  /// The thread the line appears in.
  final String threadId;

  /// The node that follows.
  final String next;

  @override
  List<String> get targets => [next];
}

/// A line that comes from a character.
sealed class SpokenNode extends LineNode {
  const SpokenNode(
    super.id, {
    required this.from,
    required super.threadId,
    required super.next,
  });

  /// The character's id.
  final String from;
}

/// A centred line, such as a timestamp.
final class SystemNode extends LineNode {
  /// Creates the node.
  const SystemNode(
    super.id, {
    required super.threadId,
    required this.text,
    required super.next,
  });

  /// What the line says.
  final String text;
}

/// A text message.
final class MessageNode extends SpokenNode {
  /// Creates the node.
  const MessageNode(
    super.id, {
    required super.from,
    required super.threadId,
    required this.text,
    this.typingMs,
    required super.next,
  });

  /// What the message says.
  final String text;

  /// How long the typing indicator shows, when the writer set it by hand.
  final int? typingMs;
}

/// A voice note.
final class VoiceNode extends SpokenNode {
  /// Creates the node.
  const VoiceNode(
    super.id, {
    required super.from,
    required super.threadId,
    required this.clip,
    required this.duration,
    required this.transcript,
    required super.next,
  });

  /// The id of the audio file, which may not exist yet.
  final String clip;

  /// How long the recording is.
  final Duration duration;

  /// Everything that is said.
  final String transcript;
}

/// A photo or a file preview.
final class ImageNode extends SpokenNode {
  /// Creates the node.
  const ImageNode(
    super.id, {
    required super.from,
    required super.threadId,
    required this.asset,
    required this.alt,
    this.caption,
    required super.next,
  });

  /// The id of the image file, which may not exist yet.
  final String asset;

  /// A description of everything that matters in the picture.
  final String alt;

  /// What the sender wrote under it.
  final String? caption;
}

/// An incoming voice or video call.
final class CallNode extends SpokenNode {
  /// Creates the node.
  const CallNode(
    super.id, {
    required super.from,
    required super.threadId,
    required this.isVideo,
    required this.clip,
    required this.duration,
    required this.lines,
    required super.next,
  });

  /// A video call when true, a voice call when false.
  final bool isVideo;

  /// The id of the media file, which may not exist yet.
  final String clip;

  /// How long the call is.
  final Duration duration;

  /// Captions, in order.
  final List<String> lines;
}

/// The player picks a reply.
final class ChoiceNode extends StoryNode {
  /// Creates the node.
  const ChoiceNode(
    super.id, {
    required this.threadId,
    this.prompt,
    required this.options,
  });

  /// The thread the reply is sent in.
  final String threadId;

  /// A line above the replies that sets the scene.
  final String? prompt;

  /// The replies.
  final List<ReplyOption> options;

  @override
  List<String> get targets => [for (final option in options) option.next];
}

/// One reply the player can send.
final class ReplyOption {
  /// Creates the option.
  const ReplyOption({
    required this.text,
    required this.next,
    this.gemCost = 0,
    this.requires,
    this.lockedHint,
    this.effects = Effects.none,
  });

  /// Reads an option from a story file.
  factory ReplyOption.fromJson(JsonReader json) => ReplyOption(
    text: json.required<String>('text'),
    next: json.required<String>('next'),
    gemCost: json.optional<int>('gemCost') ?? 0,
    requires: json.has('requires')
        ? Condition.fromJson(json.object('requires'))
        : null,
    lockedHint: json.optional<String>('lockedHint'),
    effects: json.has('effects')
        ? Effects.fromJson(json.object('effects'))
        : Effects.none,
  );

  /// What the player says.
  final String text;

  /// The node that follows.
  final String next;

  /// What the reply costs. 0 means free.
  final int gemCost;

  /// What must be true before the reply can be sent.
  final Condition? requires;

  /// Why the reply is locked.
  final String? lockedHint;

  /// What the reply changes.
  final Effects effects;

  /// Whether the reply can always be sent, by everyone.
  bool get isFree => gemCost == 0 && requires == null;
}

/// A pause in real time.
final class WaitNode extends StoryNode {
  /// Creates the node.
  const WaitNode(
    super.id, {
    this.threadId,
    required this.duration,
    required this.label,
    this.notification,
    required this.next,
  });

  /// The thread the wait belongs to, if the writer named one.
  final String? threadId;

  /// How long it lasts.
  final Duration duration;

  /// What is going on meanwhile.
  final String label;

  /// The text of the notification when it is over.
  final String? notification;

  /// The node that follows.
  final String next;

  @override
  List<String> get targets => [next];
}

/// Adds a clue to the Evidence Board.
final class EvidenceNode extends StoryNode {
  /// Creates the node.
  const EvidenceNode(super.id, {required this.evidenceId, required this.next});

  /// The clue's id.
  final String evidenceId;

  /// The node that follows.
  final String next;

  @override
  List<String> get targets => [next];
}

/// Changes the game state without showing anything.
final class SetNode extends StoryNode {
  /// Creates the node.
  const SetNode(super.id, {required this.effects, required this.next});

  /// The changes.
  final Effects effects;

  /// The node that follows.
  final String next;

  @override
  List<String> get targets => [next];
}

/// Picks a path from the game state.
final class BranchNode extends StoryNode {
  /// Creates the node.
  const BranchNode(super.id, {required this.cases, required this.otherwise});

  /// The cases, checked in order.
  final List<BranchCase> cases;

  /// The node to take when no case is true.
  final String otherwise;

  @override
  List<String> get targets => [
    for (final branch in cases) branch.next,
    otherwise,
  ];
}

/// One case of a [BranchNode].
final class BranchCase {
  /// Creates the case.
  const BranchCase({required this.condition, required this.next});

  /// Reads a case from a story file.
  factory BranchCase.fromJson(JsonReader json) => BranchCase(
    condition: Condition.fromJson(json.object('if')),
    next: json.required<String>('next'),
  );

  /// What must be true.
  final Condition condition;

  /// The node to take when it is.
  final String next;
}

/// Opens a puzzle.
final class PuzzleNode extends StoryNode {
  /// Creates the node.
  const PuzzleNode(
    super.id, {
    required this.puzzleId,
    required this.onSolved,
    required this.onSkipped,
  });

  /// The id of a puzzle in the same episode.
  final String puzzleId;

  /// The node after the right answer.
  final String onSolved;

  /// The node after skipping.
  final String onSkipped;

  @override
  List<String> get targets => [onSolved, onSkipped];
}

/// Joins branches.
final class JumpNode extends StoryNode {
  /// Creates the node.
  const JumpNode(super.id, {required this.to});

  /// The node to go to.
  final String to;

  @override
  List<String> get targets => [to];
}

/// Ends the episode.
final class EndNode extends StoryNode {
  /// Creates the node.
  const EndNode(super.id, {required this.cliffhanger, this.nextEpisode});

  /// The last thing the player reads.
  final String cliffhanger;

  /// The id of the episode that follows, which may not be written yet.
  final String? nextEpisode;

  @override
  List<String> get targets => const [];
}
