import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

/// Plays one sound or film. It tells its listeners when anything changes.
abstract class ClipPlayer extends ChangeNotifier {
  /// Whether it can be played.
  bool get isReady;

  /// Whether the file turned out to be unplayable.
  bool get hasFailed;

  /// Whether it is playing now.
  bool get isPlaying;

  /// Whether it played to the end.
  bool get isFinished;

  /// How far it is.
  Duration get position;

  /// How long it is.
  Duration get duration;

  /// The moving picture, or null when there is only sound.
  Widget? get picture;

  /// Opens the file.
  Future<void> load();

  /// Plays on, or from the start after the end.
  Future<void> play();

  /// Stops, and keeps the position.
  Future<void> pause();
}

/// Makes a [ClipPlayer] for an asset. Tests use their own.
typedef ClipPlayerFactory = ClipPlayer Function(String asset);

/// Plays clips one at a time: starting one pauses the one before it.
class ClipDeck {
  /// Creates a deck that makes its players with [_create].
  ClipDeck([this._create = AssetClipPlayer.new]);

  final ClipPlayerFactory _create;
  ClipPlayer? _current;

  /// Makes a player. The caller disposes it with [release].
  ClipPlayer open(String asset) => _create(asset);

  /// Plays [player] and pauses whatever played before.
  Future<void> play(ClipPlayer player) async {
    final previous = _current;
    _current = player;
    if (previous != null && previous != player) await previous.pause();
    // Another clip was started, or this one was closed, in the meantime.
    if (_current != player) return;
    await player.play();
  }

  /// Stops and frees [player].
  void release(ClipPlayer player) {
    if (_current == player) _current = null;
    player.dispose();
  }
}

/// Plays a file from the app's assets.
///
/// video_player plays sound files as well, with a picture size of zero, so
/// voice notes and calls need only one package.
class AssetClipPlayer extends ClipPlayer {
  /// Creates a player for [asset].
  AssetClipPlayer(String asset)
    : _controller = VideoPlayerController.asset(asset);

  final VideoPlayerController _controller;
  bool _hasFailed = false;
  bool _isDisposed = false;

  VideoPlayerValue get _value => _controller.value;

  @override
  bool get isReady => _value.isInitialized && !hasFailed;

  @override
  bool get hasFailed => _hasFailed || _value.hasError;

  @override
  bool get isPlaying => _value.isPlaying;

  @override
  bool get isFinished => _value.isCompleted;

  @override
  Duration get position => _value.position;

  @override
  Duration get duration => _value.duration;

  @override
  Widget? get picture => isReady && !_value.size.isEmpty
      ? AspectRatio(
          aspectRatio: _value.aspectRatio,
          child: VideoPlayer(_controller),
        )
      : null;

  @override
  Future<void> load() async {
    _controller.addListener(_tell);
    try {
      await _controller.initialize();
    } on Object {
      _hasFailed = true;
    }
    _tell();
  }

  @override
  Future<void> play() async {
    if (isFinished) await _controller.seekTo(Duration.zero);
    await _controller.play();
  }

  @override
  Future<void> pause() => _controller.pause();

  @override
  void dispose() {
    _isDisposed = true;
    _controller.removeListener(_tell);
    unawaited(_controller.dispose());
    super.dispose();
  }

  void _tell() {
    if (!_isDisposed) notifyListeners();
  }
}
