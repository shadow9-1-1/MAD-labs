import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lab6/main.dart';

void main() {
  testWidgets('Shopping cart add, remove, clear, and empty state', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      CartProvider(
        store: CartStore(),
        child: const MaterialApp(home: CartScreen()),
      ),
    );

    // Starts empty
    expect(find.text('0 items'), findsOneWidget);
    expect(find.text('Cart is empty'), findsOneWidget);

    // Add Apple and Banana
    await tester.tap(find.text('Add Apple'));
    await tester.pump();
    await tester.tap(find.text('Add Banana'));
    await tester.pump();

    expect(find.text('2 items'), findsOneWidget);
    expect(find.text('Apple'), findsOneWidget);
    expect(find.text('Banana'), findsOneWidget);
    expect(find.text('Cart is empty'), findsNothing);

    // Remove Apple
    await tester.tap(find.text('Remove').first);
    await tester.pump();

    expect(find.text('1 items'), findsOneWidget);
    expect(find.text('Apple'), findsNothing);
    expect(find.text('Banana'), findsOneWidget);

    // Clear cart
    await tester.tap(find.text('Clear'));
    await tester.pump();

    expect(find.text('0 items'), findsOneWidget);
    expect(find.text('Cart is empty'), findsOneWidget);
  });
}
