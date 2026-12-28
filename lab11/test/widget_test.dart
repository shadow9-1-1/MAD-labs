import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lab11/main.dart';

void main() {
  testWidgets(
    'Custom page transition opens dashboard with stats, bars, like, refresh, and swipe undo',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());

      expect(find.text('Open dashboard'), findsOneWidget);

      // 1. Open dashboard via custom PageRouteBuilder + Hero transition
      await tester.tap(find.text('Open dashboard'));
      await tester.pumpAndSettle();

      // 2. Stat cards finished counting up
      expect(find.text('8420'), findsOneWidget);
      expect(find.text('18'), findsOneWidget);
      expect(find.text('540'), findsOneWidget);

      // 3. Reusable AnimatedLikeButton toggles state
      await tester.tap(find.byTooltip('Like').first);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Unlike'), findsOneWidget);

      // 4. Tap a bar to highlight it
      expect(find.text('Tap a bar'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('bar-Thu')));
      await tester.pumpAndSettle();
      expect(find.text('Thu: 95'), findsOneWidget);

      // 5. Refresh clears bar highlight and re-animates values back to targets
      await tester.tap(find.byTooltip('Refresh'));
      await tester.pump();
      expect(find.text('Tap a bar'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('8420'), findsOneWidget);

      // 6. Swipe a task to dismiss and tap UNDO to restore it
      final firstTask = find.text('Finish lab 11 animations');
      await tester.scrollUntilVisible(firstTask, 100);
      await tester.drag(firstTask, const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(firstTask, findsNothing);
      expect(find.text('UNDO'), findsOneWidget);

      await tester.tap(find.text('UNDO'));
      await tester.pumpAndSettle();
      expect(firstTask, findsOneWidget);
    },
  );
}
