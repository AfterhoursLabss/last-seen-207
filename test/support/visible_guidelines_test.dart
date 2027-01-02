import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';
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
    await expectLater(
      tester,
      doesNotMeetGuideline(const VisibleTextContrast()),
    );
    await tester.pumpWidget(screen());
    await expectLater(tester, meetsGuideline(const VisibleTextContrast()));
    semantics.dispose();
  });

  testWidgets('thin text is judged by its real colour', (tester) async {
    final semantics = tester.ensureSemantics();
    await usePhone(tester);
    Widget thin(Color color) => MaterialApp(
      home: ColoredBox(
        color: Colors.white,
        child: Center(
          child: Text(
            'Stuck? After 3 wrong tries you can skip it.',
            style: TextStyle(
              fontFamily: 'Figtree',
              fontSize: 14,
              fontWeight: FontWeight.normal,
              decoration: TextDecoration.none,
              color: color,
            ),
          ),
        ),
      ),
    );
    // 4.54:1, and then 4.29:1.
    await tester.pumpWidget(thin(const Color(0xFF767676)));
    await expectLater(tester, meetsGuideline(const VisibleTextContrast()));
    await tester.pumpWidget(thin(const Color(0xFF7A7A7A)));
    await expectLater(
      tester,
      doesNotMeetGuideline(const VisibleTextContrast()),
    );
    semantics.dispose();
  });
}
