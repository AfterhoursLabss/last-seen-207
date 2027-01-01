import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'tap_targets.dart';

/// Checks the checker: it must still find targets that are too small.
void main() {
  Widget screen(double height, {double scroll = 0}) => MaterialApp(
    home: Scaffold(
      appBar: AppBar(),
      body: SingleChildScrollView(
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
            const SizedBox(height: 2000),
          ],
        ),
      ),
    ),
  );

  testWidgets('a small target fails', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(screen(40));
    await expectLater(tester, doesNotMeetGuideline(const VisibleTapTargets()));
    semantics.dispose();
  });

  testWidgets('a large target passes, also when half of it is scrolled away', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(screen(48));
    await expectLater(tester, meetsGuideline(const VisibleTapTargets()));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(screen(48, scroll: 50));
    await expectLater(tester, meetsGuideline(const VisibleTapTargets()));
    semantics.dispose();
  });
}
