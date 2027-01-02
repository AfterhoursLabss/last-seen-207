import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/director.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/features/chat/composer.dart';
import 'package:last_seen_207/features/chat/reply_tray.dart';
import 'package:last_seen_207/features/home/next_step.dart';
import 'package:last_seen_207/shared/avatar.dart';
import 'package:last_seen_207/shared/content_width.dart';

/// The bottom of a chat: replies, the next step, or the field to write in.
class ChatFooter extends StatelessWidget {
  /// Creates the bottom of [chat].
  const ChatFooter({super.key, required this.chat});

  /// The chat.
  final String chat;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final director = services.director;
    final node = director.node;
    final isHere = director.openChat == chat;
    final step = director.call == null ? NextStep.of(services) : null;
    final Widget child;
    if (isHere &&
        director.waiting == Waiting.reply &&
        director.call == null &&
        node is ChoiceNode) {
      child = ReplyTray(key: ValueKey(node.id), node: node);
    } else if (isHere &&
        director.waiting == Waiting.answer &&
        node is AskNode) {
      child = SafeArea(
        top: false,
        child: AskBar(key: ValueKey(node.id), node: node),
      );
    } else if (step != null && step.chat != chat) {
      child = StepCard(key: ValueKey('step ${node?.id}'), step: step);
    } else {
      final activity = director.activity;
      final isMine =
          activity != null && activity.chat == chat && activity.person == null;
      child = SafeArea(
        key: const ValueKey('composer'),
        top: false,
        child: Composer(activity: isMine ? activity : null),
      );
    }
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * Sizes.replyShare,
      ),
      child: AnimatedSize(
        duration: Motion.of(context, Motion.medium),
        curve: Motion.curve,
        alignment: Alignment.topCenter,
        child: child,
      ),
    );
  }
}

/// Says what the player has to do, and leads there.
class StepCard extends StatelessWidget {
  /// Creates the card.
  const StepCard({super.key, required this.step});

  /// What has to be done.
  final NextStep step;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final chat = step.chat;
    final director = AppScope.read(context).director;
    final log = chat == null ? null : director.transcript.chats[chat];
    final face = log == null
        ? CircleAvatar(
            radius: Sizes.avatar / 2,
            backgroundColor: colors.quiet,
            child: Icon(step.icon, color: colors.onQuiet),
          )
        : Avatar.chat(context, chat!, log);
    final words = Row(
      children: [
        face,
        const SizedBox(width: Space.x1 + Space.half),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(step.title, style: AppText.strong),
              Text(
                step.text,
                style: AppText.small.tint(colors.soft),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (chat != null)
          Icon(Icons.chevron_right_rounded, color: colors.accent),
      ],
    );
    const padding = EdgeInsets.fromLTRB(
      Space.x2,
      Space.x1 + Space.half,
      Space.x2,
      Space.x1 + Space.half,
    );
    return Material(
      color: colors.surface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(Radii.large),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: ContentWidth(
          child: chat != null
              // A chat opens like a notification: the whole line leads there.
              ? Semantics(
                  button: true,
                  label: step.action,
                  child: InkWell(
                    onTap: step.onPressed,
                    child: Padding(padding: padding, child: words),
                  ),
                )
              : SingleChildScrollView(
                  padding: padding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      words,
                      const SizedBox(height: Space.x1 + Space.half),
                      FilledButton(
                        onPressed: step.onPressed,
                        child: Text(step.action, textAlign: TextAlign.center),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
