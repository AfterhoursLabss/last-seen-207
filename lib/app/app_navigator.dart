import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/page_transition.dart';
import 'package:last_seen_207/features/chat/chat_screen.dart';

/// The tabs at the bottom of the home screen.
enum HomeTab {
  /// The list of chats.
  chats,

  /// The evidence board.
  board,

  /// The days and side stories.
  story,

  /// The player, the shop and the settings.
  you,
}

/// Moves between screens from anywhere.
class AppNavigator {
  /// The key of the app's navigator.
  final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();

  /// Tells a chat when a page covers it. A call or the night does not count:
  /// they lie on top of the chat, and the story goes on in it.
  final RouteObserver<MaterialPageRoute<void>> observer = RouteObserver();

  /// The tab that shows on the home screen.
  final ValueNotifier<HomeTab> tab = ValueNotifier(HomeTab.chats);

  /// Goes to the home screen, on [tab].
  void openHome(HomeTab tab) {
    this.tab.value = tab;
    key.currentState?.popUntil((route) => route.isFirst);
  }

  /// Opens a chat on top of the home screen, and closes whatever was open.
  void openChat(String chat) {
    tab.value = HomeTab.chats;
    key.currentState?.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: chatRoute(chat)),
        builder: (context) => ChatScreen(chat: chat),
      ),
      (route) => route.isFirst,
    );
  }

  /// The name of a chat's route.
  static String chatRoute(String chat) => 'chat/$chat';

  /// Opens [screen] on top of the current one.
  Future<void> open(Widget screen) async => key.currentState?.push(
    MaterialPageRoute<void>(builder: (context) => screen),
  );

  /// Opens [screen] on top of everything, like a call.
  Future<void> present(Widget screen) async =>
      key.currentState?.push(StageRoute((context) => screen));

  /// Stops listening. Called when the app goes away.
  void dispose() => tab.dispose();
}
