// Basic smoke test for نمکی پلاس.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:namaki_plus/main.dart';
import 'package:namaki_plus/screens/splash_screen.dart';

void main() {
  testWidgets('NamakiApp builds splash without crashing',
      (WidgetTester tester) async {
    await tester.pumpWidget(const NamakiApp());
    // First frame renders the splash screen.
    await tester.pump();
    expect(find.byType(NamakiApp), findsOneWidget);
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('نمکی پلاس'), findsOneWidget);

    // Let the splash animation + navigation timer settle so no timers
    // remain pending at the end of the test.
    await tester.pump(const Duration(milliseconds: 1200)); // animation
    await tester.pump(const Duration(milliseconds: 1800)); // navigation delay
    await tester.pumpAndSettle();
  });
}
