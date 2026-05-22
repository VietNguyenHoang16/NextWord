import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nextword/main.dart';

void main() {
  testWidgets('App renders error when no API configured', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;

    await tester.pumpWidget(const NextWordApp());

    expect(find.text('NextWord'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });
}
