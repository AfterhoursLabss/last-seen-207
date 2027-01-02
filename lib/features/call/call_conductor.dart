import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/director.dart';
import 'package:last_seen_207/data/clip_player.dart';
import 'package:last_seen_207/data/media_library.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/transcript.dart';

/// The words that are on the screen during a call.
final class Caption {
  /// Creates a caption.
  const Caption(this.text, {this.person, this.isMine = false});

  /// The words.
  final String text;

  /// Who says them. Null for the player, and for what one only sees or hears.
  final String? person;

  /// Whether the player says or does it.
  final bool isMine;
}

/// Performs a call: it plays every line, or leaves it on the screen for as long
/// as it takes to read it, and then lets the story go on.
class CallConductor extends ChangeNotifier {
  /// Creates a conductor with the app's [_services].
  CallConductor(this._services);

  final AppServices _services;

  Director get _director => _services.director;

  Node? _node;
  Timer? _timer;
  ClipPlayer? _player;
  Recording? _recording;
  Caption? _caption;
  String? _ownSheet;
  bool _isSilent = false;
  bool _isRunning = false;
  bool _isOver = false;
  bool _isDisposed = false;

  /// What is being said.
  Caption? get caption => _caption;

  /// What the player holds up, when they have written something.
  String? get ownSheet => _ownSheet;

  /// Whether the player reads the call instead of listening to it.
  bool get isSilent => _isSilent;

  /// Whether somebody has hung up.
  bool get isOver => _isOver;

  /// What is performed now.
  Node? get node => _node;

  /// Who is speaking, with a voice.
  String? get speaker => _player?.isPlaying ?? false ? _caption?.person : null;

  /// How loud the voice is right now, from 0 to 1.
  double get loudness {
    final player = _player;
    final recording = _recording;
    if (player == null || recording == null || !player.isPlaying) return 0;
    return recording.loudnessAt(player.position);
  }

  /// Begins, or goes on after [stop] with the line that was cut off.
  void start() {
    if (_isRunning) return;
    _isRunning = true;
    _director.addListener(_onStory);
    _node = null;
    _onStory();
  }

  /// Holds the call, for example while the app is in the background.
  void stop() {
    if (!_isRunning) return;
    _isRunning = false;
    _director.removeListener(_onStory);
    _endPart();
  }

  @override
  void dispose() {
    stop();
    _isDisposed = true;
    super.dispose();
  }

  /// Goes to the next line.
  void skip() {
    if (_node is CallPartNode || _node is BeatNode) _finish();
  }

  /// Goes to the next thing the player has to say, or to the end. What was said
  /// can be read in the chat.
  void skipAll() {
    stop();
    while (_director.call != null &&
        _director.waiting == Waiting.call &&
        _director.node is! HangupNode) {
      _director.finishCallPart();
    }
    start();
  }

  /// Switches between listening and reading.
  void setSilent({required bool isSilent}) {
    if (_isSilent == isSilent) return;
    _isSilent = isSilent;
    final node = _node;
    if (node is LineNode) {
      _endPart();
      _perform(node);
    }
    notifyListeners();
  }

  void _onStory() {
    final call = _director.call;
    final next = _director.node;
    if (call == null) {
      _isOver = true;
      _endPart();
      notifyListeners();
      return;
    }
    if (next == null || next.id == _node?.id) return;
    final wasReply = _node is ChoiceNode;
    _endPart();
    _node = next;
    final own = wasReply ? _lastOwnWords(call) : null;
    if (own == null) {
      _perform(next);
      return;
    }
    // The player's own words stay for a moment before somebody answers.
    _caption = Caption(own, isMine: true);
    if (own.startsWith(_holdUp)) _ownSheet = own.substring(_holdUp.length);
    _timer = Timer(_reading(own) * 0.6, () => _perform(next));
    notifyListeners();
  }

  static const String _holdUp = 'Hold up: ';

  String? _lastOwnWords(CallNode call) {
    final lines = _entryOf(call)?.lines;
    if (lines == null || lines.isEmpty) return null;
    final last = lines.last;
    return last.node == null && last.text.isNotEmpty ? last.text : null;
  }

  CallEntry? _entryOf(CallNode call) {
    for (final entry
        in _director.transcript.chats[call.chat]!.entries.reversed) {
      if (entry is CallEntry) return entry;
    }
    return null;
  }

  void _perform(Node node) {
    _timer?.cancel();
    switch (node) {
      case LineNode(:final from, :final voice):
        final words = _director.fill(node.text);
        final state = _director.state;
        final person = from == 'me'
            ? null
            : _director.story.words.personOf(from, state);
        _caption = Caption(words, person: person, isMine: from == 'me');
        final speaker = voice == null
            ? person
            : _director.story.words.personOf(voice, state);
        final recording = _services.media.recording(node.audio, speaker);
        if (recording == null || _isSilent) {
          _finishAfter(_reading(words));
        } else {
          unawaited(_play(node, recording, words));
        }
      case SheetNode(:final text):
        _caption = null;
        _finishAfter(_reading(_director.fill(text)) * 1.6);
      case SoundNode(:final text):
        final words = _director.fill(text);
        _caption = Caption(words);
        _finishAfter(_reading(words) * 1.2);
      case BeatNode(:final seconds):
        _caption = null;
        _finishAfter(Duration(seconds: seconds));
      case HangupNode():
        _caption = null;
        _isOver = true;
        _finishAfter(const Duration(milliseconds: 1200));
      default:
        // A reply. The last words stay on the screen.
        break;
    }
    notifyListeners();
  }

  Future<void> _play(LineNode node, Recording recording, String words) async {
    final player = await _services.clips.open(recording.asset, speed: 1);
    if (_isDisposed || !_isRunning || _node != node || _isSilent) return;
    if (!player.isReady) {
      _finishAfter(_reading(words));
      return;
    }
    _player = player;
    _recording = recording;
    void onChange() {
      if (_player != player) {
        player.removeListener(onChange);
        return;
      }
      if (player.hasFailed || player.isFinished) {
        player.removeListener(onChange);
        _finishAfter(const Duration(milliseconds: 350));
      }
    }

    player.addListener(onChange);
    onChange();
    notifyListeners();
  }

  void _finishAfter(Duration time) {
    _timer?.cancel();
    _timer = Timer(time, _finish);
  }

  void _finish() {
    _endPart();
    _director.finishCallPart();
  }

  void _endPart() {
    _timer?.cancel();
    _timer = null;
    if (_player != null) {
      _player = null;
      _recording = null;
      _services.clips.close();
    }
  }

  /// How long it takes to read [words].
  Duration _reading(String words) => Duration(
    milliseconds:
        (math.max(1500, 700 + words.length * 55) *
                (_services.settings.value.speed.factor / 0.7))
            .round(),
  );
}
