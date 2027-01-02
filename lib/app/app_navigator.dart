import 'package:flutter/material.dart';
import 'package:last_seen_207/features/chat/chat_screen.dart';

/// The tabs at the bottom of the home screen.
enum HomeTab {
  /// The inbox.
  messages,

  /// The Evidence Board.
  evidence,

  /// The episode list.
  episodes,

  /// The settings.
  settings,
}

/// Moves between screens from anywhere, including from a notification.
class AppNavigator {
  /// The key of the app's navigator.
  final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();

  /// The tab that shows on the home screen.
  final ValueNotifier<HomeTab> tab = ValueNotifier(HomeTab.messages);

  /// Goes to the home screen, on [tab].
  void openHome(HomeTab tab) {
    this.tab.value = tab;
    key.currentState?.popUntil((route) => route.isFirst);
  }

  /// Stops listening. Called when the app goes away.
  void dispose() => tab.dispose();

  /// Opens a chat on top of the inbox, and closes whatever was open.
  void openThread(String threadId) {
    tab.value = HomeTab.messages;
    key.currentState?.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: _threadRoute(threadId)),
        builder: (context) => ChatScreen(threadId: threadId),
      ),
      (route) => route.isFirst,
    );
  }

  /// Closes what is on top of a chat that is already open.
  void backToThread(String threadId) => key.currentState?.popUntil(
    (route) => route.isFirst || route.settings.name == _threadRoute(threadId),
  );

  static String _threadRoute(String threadId) => 'thread/$threadId';

  /// Opens [screen] on top of the current one.
  void open(Widget screen) {
    key.currentState?.push(
      MaterialPageRoute<void>(builder: (context) => screen),
    );
  }
}
