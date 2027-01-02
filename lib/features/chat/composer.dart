import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/director.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/tempo.dart';
import 'package:last_seen_207/shared/content_width.dart';
import 'package:last_seen_207/shared/typing_dots.dart';

/// The field at the bottom while the story writes: empty, or with the words of
/// the player, letter by letter. A tap skips the wait.
class Composer extends StatelessWidget {
  /// Creates the field. [activity] is what the player is doing, if anything.
  const Composer({super.key, this.activity});

  /// What the player is doing.
  final Activity? activity;

  @override
  Widget build(BuildContext context) {
    final director = AppScope.read(context).director;
    final colors = context.colors;
    final activity = this.activity;
    final draft = activity?.draft;
    final Widget inside;
    if (draft != null) {
      inside = _Draft(
        key: ValueKey(draft),
        text: draft,
        length: activity!.length,
      );
    } else if (activity != null) {
      inside = Row(
        children: [
          Expanded(
            child: Text(
              activity.doing == Doing.recording ? 'Recording' : 'Sending',
              style: AppText.body.tint(colors.soft),
            ),
          ),
          TypingDots(color: colors.accent),
        ],
      );
    } else {
      inside = Text('Message', style: AppText.body.tint(colors.soft));
    }
    return Semantics(
      button: true,
      label: draft == null ? 'Skip the wait' : 'You are writing: $draft',
      excludeSemantics: true,
      onTap: director.hurry,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: director.hurry,
        child: ComposerFrame(
          isReady: draft != null,
          icon: switch (activity?.doing) {
            Doing.typing => Icons.send_rounded,
            Doing.sending => Icons.attach_file_rounded,
            _ => Icons.mic_rounded,
          },
          child: inside,
        ),
      ),
    );
  }
}

/// The shape of the field and of the round button next to it.
class ComposerFrame extends StatelessWidget {
  /// Creates the frame.
  const ComposerFrame({
    super.key,
    required this.isReady,
    required this.icon,
    required this.child,
    this.onSend,
    this.padding = const EdgeInsets.symmetric(
      horizontal: Space.x2,
      vertical: Space.x1 + Space.half,
    ),
  });

  /// Whether there is something to send.
  final bool isReady;

  /// The picture on the round button.
  final IconData icon;

  /// What the round button does. Null when it only shows what happens.
  final VoidCallback? onSend;

  /// The space around [child].
  final EdgeInsets padding;

  /// What is in the field.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final button = AnimatedContainer(
      duration: Motion.of(context, Motion.short),
      width: Sizes.tapTarget,
      height: Sizes.tapTarget,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isReady ? colors.mine : colors.surface,
      ),
      child: Icon(
        icon,
        size: Sizes.icon,
        color: isReady ? colors.onMine : colors.soft,
      ),
    );
    return ContentWidth(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.x1,
          Space.half,
          Space.x1,
          Space.x1,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
                alignment: Alignment.centerLeft,
                padding: padding,
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(Radii.large),
                ),
                child: child,
              ),
            ),
            const SizedBox(width: Space.x1),
            if (onSend == null)
              button
            else
              Semantics(
                button: true,
                label: 'Send',
                enabled: isReady,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: isReady ? onSend : null,
                  child: button,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The player's words, as they type them.
class _Draft extends StatelessWidget {
  const _Draft({super.key, required this.text, required this.length});

  final String text;
  final Duration length;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final letters = text.characters;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      // The last moment is for reading it once before it goes.
      duration: Motion.of(context, length * 0.85),
      builder: (context, part, _) => Text.rich(
        TextSpan(
          text: letters.take((letters.length * part).ceil()).string,
          children: [
            TextSpan(
              text: '|',
              style: TextStyle(color: colors.accent),
            ),
          ],
        ),
        style: AppText.body.tint(colors.text),
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// The field when the player really has to type something.
class AskBar extends StatefulWidget {
  /// Creates the field for [node].
  const AskBar({super.key, required this.node});

  /// What is asked.
  final AskNode node;

  @override
  State<AskBar> createState() => _AskBarState();
}

class _AskBarState extends State<AskBar> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _isReady => _text.text.trim().isNotEmpty;

  void _send() {
    if (!_isReady) return;
    FocusScope.of(context).unfocus();
    AppScope.read(context).director.answer(_text.text.trim());
  }

  @override
  Widget build(BuildContext context) => ComposerFrame(
    isReady: _isReady,
    icon: Icons.send_rounded,
    onSend: _send,
    padding: const EdgeInsets.symmetric(horizontal: Space.x2),
    child: TextField(
      controller: _text,
      autofocus: true,
      maxLength: widget.node.maxLength,
      style: AppText.body.tint(context.colors.text),
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.send,
      autocorrect: false,
      enableSuggestions: false,
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => _send(),
      decoration: InputDecoration(
        hintText: widget.node.hint,
        hintStyle: AppText.body.tint(context.colors.soft),
        counterText: '',
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(
          vertical: Space.x1 + Space.half,
        ),
        isDense: true,
      ),
    ),
  );
}
