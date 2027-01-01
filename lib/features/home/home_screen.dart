import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_navigator.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/features/episodes/episodes_page.dart';
import 'package:last_seen_207/features/evidence/evidence_page.dart';
import 'package:last_seen_207/features/inbox/inbox_page.dart';
import 'package:last_seen_207/features/settings/settings_page.dart';

/// The tabs at the bottom, and the page behind each.
class HomeScreen extends StatelessWidget {
  /// Creates the screen.
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final navigator = scope.navigator;
    final newClues = scope.player.newEvidence;
    return ValueListenableBuilder(
      valueListenable: navigator.tab,
      builder: (context, tab, _) => PopScope(
        // Back goes to the inbox first, and then out of the app.
        canPop: tab == HomeTab.messages,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) navigator.tab.value = HomeTab.messages;
        },
        child: Scaffold(
          body: AnimatedSwitcher(
            duration: Motion.of(context, Motion.short),
            child: KeyedSubtree(
              key: ValueKey(tab),
              child: switch (tab) {
                HomeTab.messages => const InboxPage(),
                HomeTab.evidence => const EvidencePage(),
                HomeTab.episodes => const EpisodesPage(),
                HomeTab.settings => const SettingsPage(),
              },
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab.index,
            onDestinationSelected: (index) =>
                navigator.tab.value = HomeTab.values[index],
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.chat_bubble_outline_rounded),
                selectedIcon: Icon(Icons.chat_bubble_rounded),
                label: 'Messages',
              ),
              NavigationDestination(
                icon: _NewBadge(
                  count: newClues,
                  child: const Icon(Icons.push_pin_outlined),
                ),
                selectedIcon: const Icon(Icons.push_pin_rounded),
                label: 'Evidence',
              ),
              const NavigationDestination(
                icon: Icon(Icons.bedtime_outlined),
                selectedIcon: Icon(Icons.bedtime_rounded),
                label: 'Episodes',
              ),
              const NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: 'Settings',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A dot on a tab icon while there are new clues.
class _NewBadge extends StatelessWidget {
  const _NewBadge({required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: switch (count) {
      0 => null,
      1 => '1 new clue',
      _ => '$count new clues',
    },
    child: Badge(
      isLabelVisible: count > 0,
      smallSize: Sizes.dot,
      backgroundColor: AppColors.moon,
      child: child,
    ),
  );
}
