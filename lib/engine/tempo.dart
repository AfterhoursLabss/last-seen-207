import 'dart:math' as math;

import 'package:last_seen_207/engine/node.dart';

/// What somebody is doing before a message arrives.
enum Doing {
  /// Nothing one can see.
  waiting,

  /// Typing a text.
  typing,

  /// Recording a voice note.
  recording,

  /// Sending a picture or a file.
  sending,
}

/// A part of the time before a message arrives.
final class Phase {
  /// Creates a phase.
  const Phase(this.doing, this.length);

  /// What one sees.
  final Doing doing;

  /// How long it takes.
  final Duration length;
}

/// How fast the story goes.
enum TextSpeed {
  /// In the time that people really need.
  calm(1),

  /// A bit faster than in life.
  normal(0.7),

  /// For people who read fast.
  quick(0.4);

  const TextSpeed(this.factor);

  /// What times are multiplied with.
  final double factor;
}

/// Works out how long everything takes: a long message takes longer than a
/// short one, and Amma takes longer than a script that is pasted.
final class Tempo {
  /// Creates a tempo.
  const Tempo([this.speed = TextSpeed.normal]);

  /// The setting.
  final TextSpeed speed;

  /// The longest time anybody types, before the setting counts.
  static const int longestTyping = 7000;

  /// What happens before [node] arrives. [typingSpeed] is the sender's, in
  /// milliseconds for each letter. [lastText] was the text before it, which the
  /// other person has to read first.
  List<Phase> before(
    Node node, {
    required String text,
    required int typingSpeed,
    String lastText = '',
  }) => switch (node) {
    SayNode(isMine: false, :final message) => _typing(
      message.pace,
      text,
      typingSpeed,
      lastText,
    ),
    // The player's own words appear in the field at the bottom.
    SayNode() => [
      Phase(Doing.waiting, _time(_reading(lastText))),
      Phase(Doing.typing, _time(_between(text.length * 32, 500, 2400))),
    ],
    VoiceNode() => [
      Phase(Doing.waiting, _time(_reading(lastText))),
      Phase(Doing.recording, _time(_between(text.length * 28, 1400, 4200))),
    ],
    PhotoNode() || DocNode() || PlaceNode() => [
      Phase(Doing.waiting, _time(_reading(lastText))),
      Phase(Doing.sending, _time(1300)),
    ],
    NoteNode() => [Phase(Doing.waiting, _time(_reading(lastText) + 500))],
    TypingNode() => [
      Phase(Doing.waiting, _time(700)),
      Phase(Doing.typing, _time(1900)),
      Phase(Doing.waiting, _time(1300)),
    ],
    RetractNode() => [Phase(Doing.waiting, _time(_reading(lastText) + 1400))],
    EditNode() => [Phase(Doing.waiting, _time(2600))],
    ReactNode() => [Phase(Doing.waiting, _time(1100))],
    BeatNode(:final seconds) => [Phase(Doing.waiting, _time(seconds * 1000))],
    WindowNode() => [Phase(Doing.waiting, _time(_reading(lastText) + 900))],
    ClueNode() || MissedNode() => [Phase(Doing.waiting, _time(700))],
    CallNode() ||
    PuzzleNode() => [Phase(Doing.waiting, _time(_reading(lastText) + 300))],
    ChoiceNode() || AskNode() => [Phase(Doing.waiting, _time(350))],
    EndNode() => [Phase(Doing.waiting, _time(_reading(lastText) + 1400))],
    _ => const [],
  };

  List<Phase> _typing(Pace pace, String text, int speed, String lastText) {
    if (pace == Pace.instant) return [Phase(Doing.waiting, _time(250))];
    final wait = Phase(Doing.waiting, _time(_reading(lastText)));
    final whole = _between(text.length * speed, 600, longestTyping);
    return switch (pace) {
      Pace.slow => [
        wait,
        Phase(Doing.typing, _time(math.min(whole * 1.8, 9500))),
      ],
      Pace.fast => [wait, Phase(Doing.typing, _time(whole * 0.5))],
      Pace.hesitant => [
        wait,
        Phase(Doing.typing, _time(_between(whole * 0.45, 700, 2600))),
        Phase(Doing.waiting, _time(1100)),
        Phase(Doing.typing, _time(whole * 0.6)),
      ],
      _ => [wait, Phase(Doing.typing, _time(whole))],
    };
  }

  /// How long it takes to read [text], in milliseconds.
  static double _reading(String text) =>
      text.isEmpty ? 350 : _between(450 + text.length * 22, 500, 3600);

  static double _between(num value, num least, num most) =>
      math.max(least, math.min(most, value)).toDouble();

  Duration _time(num milliseconds) =>
      Duration(milliseconds: (milliseconds * speed.factor).round());
}
