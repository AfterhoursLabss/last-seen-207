import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'visible_guidelines.dart';

/// Checks the checkers: they must still find what is wrong.
void main() {
  Widget screen({
    double height = 48,
    Color color = Colors.black,
    double scroll = 0,
  }) => MaterialApp(
    home: Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(),
      body: SingleChildScrollView(
        key: UniqueKey(),
        controller: ScrollController(initialScrollOffset: scroll),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Semantics(
              button: true,
              label: 'button',
              child: GestureDetector(
                onTap: () {},
                child: SizedBox(width: 100, height: height),
              ),
            ),
            const SizedBox(height: 40),
            Text('Some text to read', style: TextStyle(color: color)),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    ),
  );

  testWidgets('a small target fails', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(screen(height: 40));
    await expectLater(tester, doesNotMeetGuideline(const VisibleTapTargets()));
    semantics.dispose();
  });

  testWidgets('a large target passes, also when half of it is scrolled away', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    for (final scroll in [0.0, 50.0]) {
      await tester.pumpWidget(screen(scroll: scroll));
      await expectLater(tester, meetsGuideline(const VisibleTapTargets()));
    }
    semantics.dispose();
  });

  testWidgets('pale text fails, and dark text passes', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(screen(color: const Color(0xFFBBBBBB)));
    await expectLater(tester, doesNotMeetGuideline(VisibleTextContrast()));
    await tester.pumpWidget(screen());
    await expectLater(tester, meetsGuideline(VisibleTextContrast()));
    semantics.dispose();
  });
}
