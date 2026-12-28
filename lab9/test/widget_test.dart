import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

import 'package:lab9/main.dart';

Position _fakePosition(double lat, double lng) {
  return Position(
    latitude: lat,
    longitude: lng,
    timestamp: DateTime(2026, 12, 28),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
}

void main() {
  test('metersBetween computes distance between two coordinates', () {
    final a = _fakePosition(0.0, 0.0);
    final b = _fakePosition(0.0, 0.001);
    final distance = metersBetween(a, b);
    expect(distance, greaterThan(100));
    expect(distance, lessThan(120));
  });

  testWidgets('Photo journal captures photo and location and saves entry', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MyApp(
        onTakePhoto: () async => File('mock_photo.jpg'),
        onGetLocation: () async => _fakePosition(30.04442, 31.23571),
      ),
    );

    expect(find.text('No photos yet'), findsOneWidget);

    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();

    expect(find.text('Lat: 30.04442, Lng: 31.23571'), findsOneWidget);
    expect(find.text('Saved entries (1)'), findsOneWidget);
    expect(find.text('mock_photo.jpg'), findsOneWidget);
  });

  testWidgets('Photo journal shows message when location permission is denied', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MyApp(
        onTakePhoto: () async => File('mock_photo.jpg'),
        onGetLocation: () async => throw 'Permission denied',
      ),
    );

    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();

    expect(find.text('Permission denied'), findsWidgets);
    expect(find.text('Location unavailable'), findsWidgets);
    expect(find.text('Saved entries (1)'), findsOneWidget);
  });

  testWidgets('Fitness tab accumulates distance with tracking stream', (
    WidgetTester tester,
  ) async {
    final controller = StreamController<Position>();
    addTearDown(controller.close);

    await tester.pumpWidget(
      MyApp(
        onEnsurePermission: () async {},
        onTrackLocation: () => controller.stream,
      ),
    );

    await tester.tap(find.text('Fitness'));
    await tester.pumpAndSettle();

    expect(find.text('0.0 m'), findsOneWidget);

    await tester.tap(find.text('Start tracking'));
    await tester.pumpAndSettle();

    final p1 = _fakePosition(0.0, 0.0);
    final p2 = _fakePosition(0.0, 0.001);
    controller.add(p1);
    await tester.pumpAndSettle();
    controller.add(p2);
    await tester.pumpAndSettle();

    final expected = metersBetween(p1, p2).toStringAsFixed(1);
    expect(find.text('$expected m'), findsOneWidget);
    expect(find.text('Points recorded: 2'), findsOneWidget);

    await tester.tap(find.text('Stop tracking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('0.0 m'), findsOneWidget);
  });

  testWidgets('Fitness tab shows message when permission is denied', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MyApp(
        onEnsurePermission: () async => throw 'Permission denied',
      ),
    );

    await tester.tap(find.text('Fitness'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start tracking'));
    await tester.pumpAndSettle();

    expect(find.text('Permission denied'), findsWidgets);
    expect(find.text('Start tracking'), findsOneWidget);
  });
}
