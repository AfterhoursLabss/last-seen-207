import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

/// Plays one recording. It tells its listeners when anything changes.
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

  /// Opens the file.
  Future<void> load();

  /// Plays on, or from the start after the end.
  Future<void> play();

  /// Stops, and keeps the position.
  Future<void> pause();

  /// Jumps to [position].
  Future<void> seek(Duration position);

  /// Plays faster than it was recorded, without a higher voice.
  Future<void> setSpeed(double speed);
}

/// Makes a [ClipPlayer] for an asset. Tests use their own.
typedef ClipPlayerFactory = ClipPlayer Function(String asset);

/// Plays recordings one at a time: starting one stops the one before it.
///
/// Only the recording that is playing is open. A chat can have hundreds of voice
/// notes, so none of them is opened before somebody wants to hear it.
class ClipDeck extends ChangeNotifier {
  /// Creates a deck that makes its players with [_create].
  ClipDeck([this._create = AssetClipPlayer.new]);

  final ClipPlayerFactory _create;
  ClipPlayer? _player;
  String? _asset;
  double _speed = 1;

  /// The recording that is open.
  String? get asset => _asset;

  /// Its player.
  ClipPlayer? get player => _player;

  /// How fast voice notes are played.
  double get speed => _speed;

  /// Opens [asset] and plays it. The returned player is freed by [close], or by
  /// the next [open].
  Future<ClipPlayer> open(String asset, {double? speed}) async {
    close();
    final player = _create(asset)..addListener(notifyListeners);
    _player = player;
    _asset = asset;
    notifyListeners();
    await player.load();
    if (_player == player && player.isReady) {
      if ((speed ?? _speed) != 1) await player.setSpeed(speed ?? _speed);
      if (_player == player) await player.play();
    }
    return player;
  }

  /// Plays voice notes faster or slower from now on.
  Future<void> setSpeed(double speed) async {
    _speed = speed;
    notifyListeners();
    await _player?.setSpeed(speed);
  }

  /// Ends what is playing.
  void close() {
    final player = _player;
    if (player == null) return;
    _player = null;
    _asset = null;
    player
      ..removeListener(notifyListeners)
      ..dispose();
    notifyListeners();
  }

  @override
  void dispose() {
    _player?.dispose();
    _player = null;
    super.dispose();
  }
}

/// Plays a file from the app's assets.
///
/// video_player plays sound files as well, with a picture size of zero.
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
  Future<void> seek(Duration position) => _controller.seekTo(position);

  @override
  Future<void> setSpeed(double speed) => _controller.setPlaybackSpeed(speed);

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
