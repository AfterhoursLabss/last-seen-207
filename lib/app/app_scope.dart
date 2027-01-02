import 'package:flutter/widgets.dart';
import 'package:last_seen_207/app/app_navigator.dart';
import 'package:last_seen_207/app/director.dart';
import 'package:last_seen_207/data/app_settings.dart';
import 'package:last_seen_207/data/clip_player.dart';
import 'package:last_seen_207/data/media_library.dart';
import 'package:last_seen_207/data/sound_effects.dart';

/// The objects the whole app shares, from when it has loaded until it closes.
final class AppServices {
  /// Collects the services.
  AppServices({
    required this.director,
    required this.settings,
    required this.navigator,
    required this.media,
    required this.clips,
    required this.sounds,
  });

  /// Plays the story.
  final Director director;

  /// The settings.
  final SettingsController settings;

  /// Moves between screens.
  final AppNavigator navigator;

  /// Knows the pictures and recordings.
  final MediaLibrary media;

  /// Plays recordings.
  final ClipDeck clips;

  /// Plays the sounds of the app.
  final SoundEffects sounds;

  late final Listenable _changes = Listenable.merge([director, settings]);
}

/// Hands the app's shared objects to every screen.
///
/// [AppScope.of] rebuilds the caller whenever the story moves or a setting
/// changes. [AppScope.read] does not, and is meant for button handlers.
class AppScope extends InheritedNotifier<Listenable> {
  /// Creates the scope.
  AppScope({super.key, required this.services, required super.child})
    : super(notifier: services._changes);

  /// The shared objects.
  final AppServices services;

  /// The shared objects, and a rebuild whenever something changes.
  static AppServices of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.services;

  /// The shared objects, without rebuilding.
  static AppServices read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.services;
}
