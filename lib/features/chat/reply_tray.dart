import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/features/premium/premium_screen.dart';
import 'package:last_seen_207/shared/content_width.dart';
import 'package:last_seen_207/shared/gem_icon.dart';

/// What the player can say or do now.
class ReplyTray extends StatelessWidget {
  /// Creates the tray for [node].
  const ReplyTray({super.key, required this.node, this.isInCall = false});

  /// The replies.
  final ChoiceNode node;

  /// Whether they are said in a call.
  final bool isInCall;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final director = services.director;
    final options = director.engine.optionsOf(director.state, node);
    final onlyActions = options.every((open) => open.option.text.isEmpty);
    return Material(
      color: context.colors.surface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(Radii.large),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Space.x2,
            Space.x1 + Space.half,
            Space.x2,
            Space.x2,
          ),
          child: ContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    onlyActions
                        ? 'What do you do?'
                        : isInCall
                        ? 'What do you say?'
                        : 'Your reply',
                    style: AppText.smallStrong.tint(context.colors.soft),
                  ),
                ),
                for (final open in options) ...[
                  const SizedBox(height: Space.x1),
                  ReplyCard(
                    key: ValueKey('${node.id}-${open.index}'),
                    open: open,
                    text: director.fill(open.option.text),
                    label: open.option.label == null
                        ? null
                        : director.fill(open.option.label!),
                    lockedHint: open.option.lockedHint == null
                        ? null
                        : director.fill(open.option.lockedHint!),
                    onTap: switch (open.access) {
                      OptionAccess.open || OptionAccess.forGems => () {
                        services.sounds.tap();
                        director.choose(open.index);
                      },
                      OptionAccess.tooExpensive || OptionAccess.forPass =>
                        () => services.navigator.open(const PremiumScreen()),
                      OptionAccess.locked => null,
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One reply.
class ReplyCard extends StatelessWidget {
  /// Creates the card.
  const ReplyCard({
    super.key,
    required this.open,
    required this.text,
    required this.onTap,
    this.label,
    this.lockedHint,
  });

  /// The option, and whether it can be taken.
  final OpenOption open;

  /// The words that will be sent. Empty for something the player does.
  final String text;

  /// What the player does, or a short form of a long message.
  final String? label;

  /// What is missing for a locked reply.
  final String? lockedHint;

  /// Takes it.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isLocked = open.access == OptionAccess.locked;
    final isAction = text.isEmpty;
    final cost = open.option.cost;
    final premium = switch (open.access) {
      OptionAccess.forGems => '$cost gems',
      OptionAccess.tooExpensive => '$cost gems. You need more.',
      OptionAccess.forPass => 'Premium',
      OptionAccess.open || OptionAccess.locked => null,
    };
    return Semantics(
      button: true,
      enabled: !isLocked,
      child: Material(
        color: isLocked
            ? colors.sunken
            : isAction
            ? colors.surface
            : colors.quiet,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card),
          side: isAction && !isLocked
              ? BorderSide(color: colors.accent, width: Sizes.hairline)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.x2,
                vertical: Space.x1 + Space.half,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label ?? text,
                          style: AppText.body.tint(
                            isLocked
                                ? colors.soft
                                : isAction
                                ? colors.accent
                                : colors.onQuiet,
                          ),
                        ),
                        if (isLocked && lockedHint != null)
                          Text(
                            lockedHint!,
                            style: AppText.small.tint(colors.soft),
                          ),
                        if (premium != null)
                          Padding(
                            padding: const EdgeInsets.only(top: Space.half),
                            child: Row(
                              children: [
                                GemIcon(color: colors.moonText),
                                const SizedBox(width: Space.half),
                                Flexible(
                                  child: Text(
                                    premium,
                                    style: AppText.smallStrong.tint(
                                      colors.moonText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (isLocked) ...[
                    const SizedBox(width: Space.x1),
                    Icon(
                      Icons.lock_outline_rounded,
                      size: Sizes.iconSmall,
                      color: colors.soft,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
