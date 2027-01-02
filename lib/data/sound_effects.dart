import 'dart:async';

import 'package:flutter/services.dart';
import 'package:last_seen_207/data/app_settings.dart';
import 'package:last_seen_207/data/media_library.dart';

/// The short sounds of the app.
enum Effect {
  /// A message of the player leaves.
  sent,

  /// A message arrives in the chat on the screen.
  received,

  /// A message arrives in another chat.
  elsewhere,

  /// A key of a lock, a letter.
  key,

  /// A wrong answer.
  wrong,

  /// A puzzle is solved.
  solved,

  /// Two cards are tied together.
  thread,

  /// A clue goes on the board.
  pin,

  /// Gems arrive.
  gems,
}

/// Sounds that go on until somebody stops them.
enum Loop {
  /// An incoming call.
  ring,

  /// The player calls somebody.
  dial,

  /// The three minutes at 2:07.
  night,
}

/// Plays the sounds of the app.
abstract interface class SoundPlayer {
  /// Gets [assets] ready, by name.
  Future<void> load(Map<String, String> assets);

  /// Plays a short sound.
  Future<void> play(String name);

  /// Plays a sound until [stop]. One at a time.
  Future<void> loop(String name);

  /// Ends the loop.
  Future<void> stop();
}

/// Plays them with Android's SoundPool, which needs a few milliseconds only. See
/// `SoundBoard.kt`.
final class AndroidSoundPlayer implements SoundPlayer {
  /// Creates the player.
  const AndroidSoundPlayer();

  static const MethodChannel _channel = MethodChannel(
    'space.afterhourslabs.lastseen207/sounds',
  );

  @override
  Future<void> load(Map<String, String> assets) =>
      _channel.invokeMethod('load', assets);

  @override
  Future<void> play(String name) => _channel.invokeMethod('play', name);

  @override
  Future<void> loop(String name) => _channel.invokeMethod('loop', name);

  @override
  Future<void> stop() => _channel.invokeMethod('stop');
}

/// Sounds and vibration, as the player wants them.
final class SoundEffects {
  /// Creates the effects.
  SoundEffects(this._player, this._media, this._settings);

  final SoundPlayer _player;
  final MediaLibrary _media;
  final SettingsController _settings;

  Loop? _loop;

  /// Gets every sound ready.
  Future<void> load() => _quietly(
    _player.load({
      for (final name in [
        for (final effect in Effect.values) effect.name,
        for (final loop in Loop.values) loop.name,
      ])
        name: ?_media.sounds[name],
    }),
  );

  /// Plays [effect], if the player wants sounds.
  void play(Effect effect) {
    if (!_settings.value.sounds || !_media.sounds.containsKey(effect.name)) {
      return;
    }
    unawaited(_quietly(_player.play(effect.name)));
  }

  /// Plays [loop] until [stop]. Calls ring even when messages are silent.
  void start(Loop loop) {
    if (_loop == loop) return;
    _loop = loop;
    if (!_media.sounds.containsKey(loop.name)) return;
    if (loop == Loop.night && !_settings.value.sounds) return;
    unawaited(_quietly(_player.loop(loop.name)));
  }

  /// Ends [loop], if it is the one that is playing.
  void stop(Loop loop) {
    if (_loop != loop) return;
    _loop = null;
    unawaited(_quietly(_player.stop()));
  }

  /// A short tap of the phone.
  void tap() {
    if (_settings.value.vibration) unawaited(HapticFeedback.selectionClick());
  }

  /// A stronger one.
  void bump() {
    if (_settings.value.vibration) unawaited(HapticFeedback.mediumImpact());
  }

  /// The phone buzzes, as for a call.
  void buzz() {
    if (_settings.value.vibration) unawaited(HapticFeedback.vibrate());
  }

  /// A phone that cannot play a sound is no reason to stop the story.
  static Future<void> _quietly(Future<void> work) =>
      work.then<void>((_) {}, onError: (Object _) {});
}
