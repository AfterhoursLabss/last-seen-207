import 'package:flutter/widgets.dart';
import 'package:last_seen_207/app/app_navigator.dart';
import 'package:last_seen_207/app/story_player.dart';
import 'package:last_seen_207/data/clip_player.dart';
import 'package:last_seen_207/data/media_resolver.dart';

/// Hands the app's shared objects to every screen.
///
/// [AppScope.of] rebuilds the caller whenever the story moves. [AppScope.read]
/// does not, and is meant for button handlers.
class AppScope extends InheritedNotifier<StoryPlayer> {
  /// Creates the scope.
  const AppScope({
    super.key,
    required StoryPlayer player,
    required this.navigator,
    required this.media,
    required this.clips,
    required super.child,
  }) : super(notifier: player);

  /// Moves between screens.
  final AppNavigator navigator;

  /// Knows which media files exist.
  final MediaResolver media;

  /// Plays them.
  final ClipDeck clips;

  /// The story player.
  StoryPlayer get player => notifier!;

  /// The scope, and a rebuild whenever the story moves.
  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  /// The scope, without rebuilding.
  static AppScope read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!;
}
