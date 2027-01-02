import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_navigator.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/director.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/shared/dates.dart';

/// Says which day it is, how far it is to 2:07, and where the story goes on.
class TonightCard extends StatelessWidget {
  /// Creates the card.
  const TonightCard({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final director = services.director;
    final day = director.day;
    if (day == null) return const SizedBox.shrink();
    final colors = context.colors;
    final isOver = director.waiting == Waiting.finished;
    final next = director.nextDay;
    final shown = isOver && !day.isSide && next != null
        ? director.story.days[next]!
        : day;
    final (label, onPressed) = _wayOn(context, services, isOver ? next : null);
    return Container(
      margin: const EdgeInsets.fromLTRB(
        Space.x2,
        Space.half,
        Space.x2,
        Space.x1,
      ),
      padding: const EdgeInsets.all(Space.x2),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: colors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            day.isSide
                ? 'Side story  ·  ${formatDay(day.date)}'
                : formatDay(shown.date),
            style: AppText.small.tint(colors.soft),
          ),
          const SizedBox(height: Space.half),
          Text(
            shown.isSide
                ? shown.title
                : isOver && next == null
                ? 'The story is told'
                : 'Day ${shown.number}: ${shown.title}',
            style: AppText.heading,
          ),
          if (!day.isSide && !isOver) ...[
            const SizedBox(height: Space.x1),
            TonightSteps(
              solved: director.solvedTonight,
              isOver: director.hadWindow,
            ),
          ],
          if (label != null) ...[
            const SizedBox(height: Space.x2),
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: onPressed, child: Text(label)),
            ),
          ],
        ],
      ),
    );
  }

  static (String?, VoidCallback?) _wayOn(
    BuildContext context,
    AppServices services,
    String? next,
  ) {
    final director = services.director;
    final navigator = services.navigator;
    if (director.waiting == Waiting.finished) {
      if (director.day!.isSide) {
        return ('Back to the story', () => navigator.openHome(HomeTab.story));
      }
      if (next == null) {
        return ('See all days', () => navigator.openHome(HomeTab.story));
      }
      final number = director.story.days[next]!.number;
      return ('Start day $number', () => director.begin(next));
    }
    final chat = director.storyChat;
    if (chat == null) return (null, null);
    final title =
        director.transcript.chats[chat]?.title ??
        director.story.words.fill(
          director.story.chats[chat]!.title,
          director.state,
        );
    return ('Open $title', () => navigator.openChat(chat));
  }
}

/// Three pins, one for each puzzle that stands before 2:07.
class TonightSteps extends StatelessWidget {
  /// Creates the steps.
  const TonightSteps({super.key, required this.solved, required this.isOver});

  /// How many puzzles are solved.
  final int solved;

  /// Whether it was 2:07 already.
  final bool isOver;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final left = 3 - solved;
    final text = isOver
        ? 'Last seen 2:07'
        : left <= 0
        ? 'All puzzles solved. It opens at 2:07.'
        : left == 1
        ? 'One more puzzle until 2:07'
        : '$left puzzles until 2:07';
    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          AnimatedContainer(
            duration: Motion.of(context, Motion.medium),
            width: Space.x2,
            height: Space.x1,
            decoration: BoxDecoration(
              color: i < solved ? colors.accent : colors.line,
              borderRadius: BorderRadius.circular(Radii.tail),
            ),
          ),
          const SizedBox(width: Space.half),
        ],
        const SizedBox(width: Space.half),
        Expanded(child: Text(text, style: AppText.small.tint(colors.soft))),
      ],
    );
  }
}
