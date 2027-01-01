import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/data/notification_service.dart';

void main() {
  test('the release build keeps the notification icon', () {
    const resources = 'android/app/src/main/res';
    const icon = AndroidNotificationService.icon;
    expect(File('$resources/drawable/$icon.xml').existsSync(), isTrue);
    expect(
      File('$resources/raw/keep.xml').readAsStringSync(),
      contains('@drawable/$icon'),
    );
  });
}
