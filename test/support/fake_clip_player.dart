import 'package:flutter/widgets.dart';
import 'package:last_seen_207/data/clip_player.dart';

/// A recording of ten seconds that only moves when a test moves it.
class FakeClipPlayer extends ClipPlayer {
  /// Creates the player.
  FakeClipPlayer({this.isBroken = false});

  /// Whether loading fails.
  final bool isBroken;

  /// Whether it was freed.
  bool isDisposed = false;

  bool _isLoaded = false;
  Duration _position = Duration.zero;
  bool _isPlaying = false;

  @override
  Duration get duration => const Duration(seconds: 10);

  @override
  Duration get position => _position;

  @override
  bool get isReady => _isLoaded && !isBroken;

  @override
  bool get hasFailed => _isLoaded && isBroken;

  @override
  bool get isPlaying => _isPlaying;

  @override
  bool get isFinished => _position >= duration;

  @override
  Widget? get picture => null;

  @override
  Future<void> load() async {
    await null;
    if (isDisposed) return;
    _isLoaded = true;
    notifyListeners();
  }

  @override
  Future<void> play() async {
    if (isFinished) _position = Duration.zero;
    _isPlaying = true;
    notifyListeners();
  }

  @override
  Future<void> pause() async {
    _isPlaying = false;
    notifyListeners();
  }

  /// Jumps to [position]. At the end it stops by itself.
  void moveTo(Duration position) {
    _position = position;
    if (isFinished) _isPlaying = false;
    notifyListeners();
  }

  @override
  void dispose() {
    isDisposed = true;
    super.dispose();
  }
}
