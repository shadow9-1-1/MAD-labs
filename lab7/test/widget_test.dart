import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lab7/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('storage, CRUD, backup, and restore helpers work', () async {
    expect(await loadEntries(), isEmpty);

    await createEntry('First');
    await createEntry('Second');
    expect(await loadEntries(), ['First', 'Second']);

    await updateEntry(1, 'Second edited');
    expect(await loadEntries(), ['First', 'Second edited']);

    final backup = await backupEntries();
    expect(backup, '["First","Second edited"]');

    await deleteEntry(0);
    expect(await loadEntries(), ['Second edited']);

    await restoreEntries(backup);
    expect(await loadEntries(), ['First', 'Second edited']);
  });

  testWidgets('Journal screen add, edit, delete, backup, and persistence', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('No entries yet'), findsOneWidget);

    // Add two entries
    await tester.enterText(find.byType(TextField), 'Day 1');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Day 2');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Day 1'), findsOneWidget);
    expect(find.text('Day 2'), findsOneWidget);
    expect(find.text('No entries yet'), findsNothing);

    // Edit first entry
    await tester.tap(find.byTooltip('Edit').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Day 1 updated',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Day 1 updated'), findsOneWidget);
    expect(find.text('Day 1'), findsNothing);

    // Backup prints and shows JSON snapshot
    await tester.tap(find.text('Backup'));
    await tester.pumpAndSettle();
    expect(find.text('Backup: ["Day 1 updated","Day 2"]'), findsOneWidget);

    // Delete first entry
    await tester.tap(find.text('Delete').first);
    await tester.pumpAndSettle();
    expect(find.text('Day 1 updated'), findsNothing);
    expect(find.text('Day 2'), findsOneWidget);

    // Persistence check: rebuild app and verify entry is reloaded
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('Day 2'), findsOneWidget);
  });
}
