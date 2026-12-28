import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lab10/main.dart';

void main() {
  test('Meal.fromJson and Weather.fromJson parse API responses', () {
    final meal = Meal.fromJson({
      'strMeal': 'Chicken Alfredo',
      'strMealThumb': 'https://example.com/alfredo.jpg',
    });
    expect(meal.name, 'Chicken Alfredo');
    expect(meal.image, 'https://example.com/alfredo.jpg');

    final weather = Weather.fromJson({
      'latitude': 30.0,
      'longitude': 31.25,
      'current_weather': {
        'temperature': 24.5,
        'windspeed': 12.3,
      },
    });
    expect(weather.temperature, 24.5);
    expect(weather.windSpeed, 12.3);
    expect(weather.latitude, 30.0);
    expect(weather.longitude, 31.25);
  });

  testWidgets('Meals tab shows spinner, results, search, and retry on error', (
    WidgetTester tester,
  ) async {
    final queries = <String>[];
    var shouldFail = false;
    final completer = Completer<List<Meal>>();

    await tester.pumpWidget(
      MyApp(
        onCheckOnline: () async => true,
        onConnectivityChanged: () => const Stream.empty(),
        onFetchWeather: ({required latitude, required longitude}) async =>
            Weather(
          temperature: 22.0,
          windSpeed: 10.0,
          latitude: latitude,
          longitude: longitude,
        ),
        onFetchMeals: (query) {
          queries.add(query);
          if (queries.length == 1) return completer.future;
          if (shouldFail) return Future.error('Server error');
          return Future.value([
            Meal(name: 'Result for $query', image: 'https://example.com/1.jpg'),
          ]);
        },
      ),
    );

    // Loading state
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Success state
    completer.complete([
      const Meal(name: 'Chicken Curry', image: 'https://example.com/curry.jpg'),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Chicken Curry'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(queries, ['chicken']);

    // Search triggers new request with entered query
    await tester.enterText(find.byType(TextField), 'pasta');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Result for pasta'), findsOneWidget);
    expect(queries.last, 'pasta');

    // Error state with Retry button
    shouldFail = true;
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Error: Server error'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Result for pasta'), findsOneWidget);
  });

  testWidgets('Offline banner reacts to connectivity changes', (
    WidgetTester tester,
  ) async {
    final controller = StreamController<List<ConnectivityResult>>();
    addTearDown(controller.close);

    await tester.pumpWidget(
      MyApp(
        onCheckOnline: () async => true,
        onConnectivityChanged: () => controller.stream,
        onFetchMeals: (_) async => const [],
        onFetchWeather: ({required latitude, required longitude}) async =>
            Weather(
          temperature: 22.0,
          windSpeed: 10.0,
          latitude: latitude,
          longitude: longitude,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('You are offline'), findsNothing);

    controller.add([ConnectivityResult.none]);
    await tester.pumpAndSettle();
    expect(find.text('You are offline'), findsOneWidget);

    controller.add([ConnectivityResult.wifi]);
    await tester.pumpAndSettle();
    expect(find.text('You are offline'), findsNothing);
  });

  testWidgets('Weather tab shows temperature and supports retry on error', (
    WidgetTester tester,
  ) async {
    var shouldFail = true;

    await tester.pumpWidget(
      MyApp(
        onCheckOnline: () async => true,
        onConnectivityChanged: () => const Stream.empty(),
        onFetchMeals: (_) async => const [],
        onFetchWeather: ({required latitude, required longitude}) async {
          if (shouldFail) throw 'Network down';
          return Weather(
            temperature: 25.4,
            windSpeed: 9.0,
            latitude: latitude,
            longitude: longitude,
          );
        },
      ),
    );

    await tester.tap(find.text('Weather'));
    await tester.pumpAndSettle();

    expect(find.text('Error: Network down'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('25.4 °C'), findsOneWidget);
  });
}
