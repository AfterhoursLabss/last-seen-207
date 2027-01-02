import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/effects.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/story.dart';

/// Something the player tried that is not possible.
final class IllegalMove extends Error {
  /// Creates the error.
  IllegalMove(this.message);

  /// What was not possible.
  final String message;

  @override
  String toString() => 'IllegalMove: $message';
}

/// Why a reply is open, or why not.
enum OptionAccess {
  /// It can be taken.
  open,

  /// It costs gems, and there are enough.
  forGems,

  /// It costs more gems than there are.
  tooExpensive,

  /// Only players with the pass can take it.
  forPass,

  /// Something has to happen first.
  locked,
}

/// A reply as the player sees it.
final class OpenOption {
  /// Creates a reply.
  const OpenOption({
    required this.index,
    required this.option,
    required this.access,
  });

  /// Its number in the node.
  final int index;

  /// What it says and does.
  final Option option;

  /// Whether it can be taken.
  final OptionAccess access;
}

/// What the event of a puzzle says when the answer was shown.
const String answerShown = 'shown';

/// Plays the story: it says what comes next, and changes the state.
///
/// It knows no screens and no time. Every method gets a state and returns a new
/// one.
final class StoryEngine {
  /// Creates an engine for [story].
  const StoryEngine(this.story);

  /// The story.
  final Story story;

  /// A game at the beginning of the first day.
  GameState newGame({Wallet wallet = const Wallet()}) =>
      begin(GameState(wallet: wallet), story.mainDays.first);

  /// Begins the day or side story [id], or goes on with it.
  GameState begin(GameState state, String id) {
    final day = story.days[id];
    if (day == null) throw IllegalMove('there is no day "$id"');
    if (state.logs.containsKey(id)) return state.copyWith(current: id);
    if (!canBegin(state, id)) throw IllegalMove('"$id" is not open yet');
    return state.copyWith(
      current: id,
      logs: Map.unmodifiable({
        ...state.logs,
        id: DayLog(day: id, start: state.memory, at: day.nodes.first.id),
      }),
    );
  }

  /// Whether the day or side story [id] can be played.
  bool canBegin(GameState state, String id) {
    if (state.logs.containsKey(id)) return true;
    final day = story.days[id];
    if (day == null) return false;
    if (day.isSide) {
      final last = story.episodeOf(day).days.last;
      return state.wallet.hasPass && (state.logs[last]?.isFinished ?? false);
    }
    final order = story.mainDays;
    final place = order.indexOf(id);
    return place == 0 || (state.logs[order[place - 1]]?.isFinished ?? false);
  }

  /// Forgets the day [id] and begins it again. On a main day, everything after
  /// it is forgotten too. Gems, paid replies and side stories stay.
  GameState replay(GameState state, String id) {
    final log = state.logs[id];
    if (log == null) throw IllegalMove('"$id" was never played');
    final day = story.days[id]!;
    final order = story.mainDays;
    final gone = day.isSide ? {id} : order.skip(order.indexOf(id)).toSet();
    final cleared = state.copyWith(
      memory: day.isSide ? state.memory : log.start,
      logs: Map.unmodifiable({
        for (final MapEntry(:key, :value) in state.logs.entries)
          if (!gone.contains(key)) key: value,
      }),
      reactions: Map.unmodifiable({
        for (final MapEntry(:key, :value) in state.reactions.entries)
          if (!gone.contains(key.split('/').first)) key: value,
      }),
    );
    return begin(cleared, id);
  }

  /// The node that comes next, or null when the day is over. Nodes that do not
  /// fit are skipped, and branches are followed.
  Node? next(GameState state) {
    final log = state.log;
    if (log == null) return null;
    final day = story.days[log.day]!;
    var id = log.at;
    while (id != null) {
      final node = day.node(id);
      if (node == null) {
        throw DataFormatException('${day.id} has no node "$id"');
      }
      if (!(node.frame.rule?.holds(state) ?? true)) {
        id = node.frame.next;
      } else if (node is BranchNode) {
        id = _wayOf(node, state);
      } else {
        return node;
      }
    }
    return null;
  }

  String? _wayOf(BranchNode node, GameState state) {
    for (final way in node.cases) {
      if (way.rule.holds(state)) return way.next;
    }
    return node.frame.next;
  }

  /// Plays [node], which needs nothing from the player.
  GameState play(GameState state, Node node) {
    _expect(state, node);
    return switch (node) {
      ChoiceNode() ||
      AskNode() ||
      PuzzleNode() => throw IllegalMove('${node.id} waits for the player'),
      EndNode(:final ending) =>
        state
            .withLog(state.log!.after(Event(node.id), null))
            .copyWith(endings: {...state.endings, ?ending}),
      ClueNode(:final clue) => _advance(
        state.copyWith(
          memory: state.memory.copyWith(clues: {...state.clues, clue}),
        ),
        node,
      ),
      SetNode(:final effects) => _advance(_apply(effects, state), node),
      MessageNode(:final message) => _advance(
        _apply(message.effects, state),
        node,
      ),
      _ => _advance(state, node),
    };
  }

  /// The replies the player can see. Hidden ones are left out.
  List<OpenOption> optionsOf(GameState state, ChoiceNode node) {
    final day = state.current;
    return [
      for (final (index, option) in node.options.indexed)
        if ((option.rule?.holds(state) ?? true) || option.lockedHint != null)
          OpenOption(
            index: index,
            option: option,
            access: _accessOf(state, option, '$day/${node.id}:$index'),
          ),
    ];
  }

  OptionAccess _accessOf(GameState state, Option option, String key) {
    if (!(option.rule?.holds(state) ?? true)) return OptionAccess.locked;
    final wallet = state.wallet;
    if (option.isForPass && !wallet.hasPass) return OptionAccess.forPass;
    if (option.cost == 0 || wallet.hasPass || wallet.paid.contains(key)) {
      return OptionAccess.open;
    }
    return option.cost <= wallet.gems
        ? OptionAccess.forGems
        : OptionAccess.tooExpensive;
  }

  /// Takes the reply with the number [index].
  GameState choose(GameState state, ChoiceNode node, int index) {
    _expect(state, node);
    final key = '${state.current}/${node.id}:$index';
    final option = node.options[index];
    final access = _accessOf(state, option, key);
    var wallet = state.wallet;
    switch (access) {
      case OptionAccess.open:
        break;
      case OptionAccess.forGems:
        wallet = wallet.copyWith(
          gems: wallet.gems - option.cost,
          paid: {...wallet.paid, key},
        );
      case OptionAccess.tooExpensive ||
          OptionAccess.forPass ||
          OptionAccess.locked:
        throw IllegalMove('$key is not open: ${access.name}');
    }
    final changed = _apply(option.effects, state.copyWith(wallet: wallet));
    return changed.withLog(
      changed.log!.after(
        Event(node.id, '$index'),
        option.next ?? node.frame.next,
      ),
    );
  }

  /// Gives the answer [text] to a question.
  GameState answer(GameState state, AskNode node, String text) {
    _expect(state, node);
    final value = text.trim();
    if (value.isEmpty || value.length > node.maxLength) {
      throw IllegalMove('"$value" is no answer for ${node.id}');
    }
    final changed = state.copyWith(
      memory: state.memory.copyWith(
        values: {...state.values, node.value: value},
      ),
    );
    return _advance(changed, node, value: value);
  }

  /// Notes a wrong attempt at the open puzzle.
  GameState miss(GameState state) =>
      state.withLog(state.log!.withHelp(attempts: state.log!.attempts + 1));

  /// Notes that one more hint was read.
  GameState readHint(GameState state) =>
      state.withLog(state.log!.withHelp(hints: state.log!.hints + 1));

  /// Whether the answer of the open puzzle can be shown.
  bool canShowAnswer(GameState state, PuzzleNode node) =>
      state.log!.attempts >= node.puzzle.text.tries;

  /// The puzzle is solved. It gives its gems the first time, but not when the
  /// answer was [shown].
  GameState solve(GameState state, PuzzleNode node, {bool shown = false}) {
    _expect(state, node);
    if (shown && !canShowAnswer(state, node)) {
      throw IllegalMove('the answer of ${node.id} cannot be shown yet');
    }
    final key = '${state.current}/${node.id}';
    final earns = !shown && !state.wallet.rewarded.contains(key);
    final changed = earns
        ? state.copyWith(
            wallet: state.wallet.copyWith(
              gems: state.wallet.gems + node.puzzle.text.reward,
              rewarded: {...state.wallet.rewarded, key},
            ),
          )
        : state;
    return _advance(changed, node, value: shown ? answerShown : 'solved');
  }

  /// Gems from the shop.
  GameState addGems(GameState state, int gems) => state.copyWith(
    wallet: state.wallet.copyWith(gems: state.wallet.gems + gems),
  );

  /// Switches the premium pass on or off.
  GameState setPass(GameState state, {required bool isActive}) =>
      state.copyWith(wallet: state.wallet.copyWith(hasPass: isActive));

  /// Puts [emoji] on an entry, or takes it away when it is there already.
  GameState react(GameState state, String entry, String emoji) {
    final reactions = {...state.reactions};
    if (reactions[entry] == emoji) {
      reactions.remove(entry);
    } else {
      reactions[entry] = emoji;
    }
    return state.copyWith(reactions: Map.unmodifiable(reactions));
  }

  /// Notes that the player has seen [count] entries of a chat.
  GameState markSeen(GameState state, String chat, int count) =>
      state.seen[chat] == count
      ? state
      : state.copyWith(seen: Map.unmodifiable({...state.seen, chat: count}));

  /// A state that fits this story. When a day has changed since the game was
  /// saved and something in its log is gone, that day begins again.
  GameState repair(GameState state) {
    for (final id in [...story.mainDays, ..._sides]) {
      final log = state.logs[id];
      if (log == null) continue;
      final day = story.days[id]!;
      final fits =
          (log.at == null || day.node(log.at!) != null) &&
          log.events.every((event) => _fits(day.node(event.node), event));
      if (!fits) return repair(replay(state, id));
    }
    final current = state.current;
    if (current != null && story.days[current] == null) return newGame();
    return state;
  }

  Iterable<String> get _sides => [
    for (final episode in story.episodes) ...episode.sides,
  ];

  bool _fits(Node? node, Event event) {
    if (node == null) return false;
    if (node is! ChoiceNode) return true;
    final index = int.tryParse(event.value ?? '');
    return index != null && index >= 0 && index < node.options.length;
  }

  void _expect(GameState state, Node node) {
    final expected = next(state);
    if (expected?.id != node.id) {
      throw IllegalMove('${node.id} is not next, ${expected?.id} is');
    }
  }

  GameState _advance(GameState state, Node node, {String? value}) =>
      state.withLog(state.log!.after(Event(node.id, value), node.frame.next));

  GameState _apply(Effects effects, GameState state) {
    if (identical(effects, Effects.none)) return state;
    final memory = state.memory;
    return state.copyWith(
      memory: memory.copyWith(
        values: {...memory.values, ...effects.values},
        flags: {
          for (final flag in memory.flags)
            if (effects.flags[flag] ?? true) flag,
          for (final MapEntry(:key, :value) in effects.flags.entries)
            if (value) key,
        },
        trust: {
          ...memory.trust,
          for (final MapEntry(:key, :value) in effects.trust.entries)
            key: (memory.trust[key] ?? 0) + value,
        },
        clues: {...memory.clues, ...effects.clues},
      ),
      wallet: effects.gems == 0
          ? null
          : state.wallet.copyWith(gems: state.wallet.gems + effects.gems),
    );
  }
}
