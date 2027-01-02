import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/engine/transcript.dart';
import 'package:last_seen_207/features/chat/chat_feed.dart';
import 'package:last_seen_207/features/chat/chat_footer.dart';
import 'package:last_seen_207/features/chat/chat_header.dart';
import 'package:last_seen_207/features/chat/chat_wall.dart';

/// A chat. The story goes on in it for as long as it is on the screen.
class ChatScreen extends StatefulWidget {
  /// Creates the screen of [chat].
  const ChatScreen({super.key, required this.chat});

  /// The chat.
  final String chat;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with RouteAware {
  late final AppServices _services = AppScope.read(context);

  /// How many entries were new when the screen was opened.
  late final int _unseen = _services.director.unseen(widget.chat);

  /// An empty chat, for one in which nobody has written yet.
  ChatLog? _empty;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is MaterialPageRoute<void>) {
      _services.navigator.observer.subscribe(this, route);
    }
  }

  @override
  void initState() {
    super.initState();
    // The count is taken before the chat counts as read.
    _unseen;
  }

  @override
  void didPush() => _later(() => _services.director.enter(widget.chat));

  @override
  void didPopNext() => _later(() => _services.director.enter(widget.chat));

  @override
  void didPushNext() => _later(() => _services.director.leave(widget.chat));

  @override
  void didPop() => _later(() => _services.director.leave(widget.chat));

  /// Routes change while widgets are built, and the director makes them build
  /// again. So it hears of it a moment later.
  void _later(VoidCallback tell) =>
      WidgetsBinding.instance.addPostFrameCallback((_) => tell());

  @override
  void dispose() {
    _services.navigator.observer.unsubscribe(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final director = AppScope.of(context).director;
    final log =
        director.transcript.chats[widget.chat] ??
        (_empty ??= director.transcript.emptyChat(widget.chat, director.state));
    return Scaffold(
      body: Column(
        children: [
          ChatHeader(chat: widget.chat, log: log),
          if (director.isWindowOpen) const NightBar(),
          Expanded(
            child: ChatWall(
              child: Column(
                children: [
                  Expanded(
                    child: ChatFeed(
                      key: ObjectKey(log),
                      chat: widget.chat,
                      log: log,
                      unseen: _unseen,
                    ),
                  ),
                  ChatFooter(chat: widget.chat),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
