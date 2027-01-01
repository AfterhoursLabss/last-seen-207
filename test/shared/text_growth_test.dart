import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/shared/text_growth.dart';

/// Makes small text twice as large and leaves big text alone, like Android.
class _AndroidScaler extends TextScaler {
  const _AndroidScaler();

  @override
  double scale(double fontSize) => fontSize >= 100 ? fontSize : fontSize * 2;

  @override
  double get textScaleFactor => 2;
}

void main() {
  testWidgets('sizes grow with reading text, however large they are', (
    tester,
  ) async {
    Future<double> growth(TextScaler scaler) async {
      late double result;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: scaler),
          child: Builder(
            builder: (context) {
              result = textGrowth(context);
              return const SizedBox();
            },
          ),
        ),
      );
      return result;
    }

    expect(await growth(TextScaler.noScaling), 1);
    expect(await growth(const TextScaler.linear(1.3)), closeTo(1.3, 0.001));
    expect(await growth(const _AndroidScaler()), 2);
  });
}
