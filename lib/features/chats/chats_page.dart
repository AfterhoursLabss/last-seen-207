import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/features/chats/chat_row.dart';
import 'package:last_seen_207/features/chats/tonight_card.dart';
import 'package:last_seen_207/features/home/page_header.dart';
import 'package:last_seen_207/shared/content_width.dart';

/// Every chat, with the newest at the top.
class ChatsPage extends StatelessWidget {
  /// Creates the page.
  const ChatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final transcript = AppScope.of(context).director.transcript;
    final order = transcript.order.reversed.toList();
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(child: PageHeader(title: 'Chats')),
        const SliverToBoxAdapter(child: ContentWidth(child: TonightCard())),
        SliverList.builder(
          itemCount: order.length,
          itemBuilder: (context, index) => ContentWidth(
            child: ChatRow(
              key: ValueKey(order[index]),
              chat: order[index],
              log: transcript.chats[order[index]]!,
            ),
          ),
        ),
      ],
    );
  }
}
