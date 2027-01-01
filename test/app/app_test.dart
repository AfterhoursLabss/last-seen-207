import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/app/app.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

void main() {
  testWidgets('the app opens on a dark screen', (tester) async {
    await tester.pumpWidget(const LastSeenApp());
    final context = tester.element(find.byType(Scaffold));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(Theme.of(context).scaffoldBackgroundColor, AppColors.ink);
  });
}
