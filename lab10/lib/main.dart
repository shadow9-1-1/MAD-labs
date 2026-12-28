import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// 1. Meals API & model
Future<List<dynamic>> fetchMeals([String query = 'chicken']) async {
  final url = Uri.https(
    'www.themealdb.com',
    '/api/json/v1/1/search.php',
    {'s': query},
  );
  final res = await http.get(url);
  if (res.statusCode != 200) throw 'Server error';
  final decoded = jsonDecode(res.body) as Map<String, dynamic>;
  return (decoded['meals'] as List<dynamic>?) ?? [];
}

class Meal {
  const Meal({required this.name, required this.image});

  final String name;
  final String image;

  factory Meal.fromJson(Map<String, dynamic> json) {
    return Meal(
      name: json['strMeal'] as String,
      image: json['strMealThumb'] as String,
    );
  }
}

Future<List<Meal>> getMeals([String query = 'chicken']) async {
  final data = await fetchMeals(query);
  return data.map((m) => Meal.fromJson(m as Map<String, dynamic>)).toList();
}

// 2. Weather API & model (open-meteo.com)
class Weather {
  const Weather({
    required this.temperature,
    required this.windSpeed,
    required this.latitude,
    required this.longitude,
  });

  final double temperature;
  final double windSpeed;
  final double latitude;
  final double longitude;

  factory Weather.fromJson(Map<String, dynamic> json) {
    final current = json['current_weather'] as Map<String, dynamic>;
    return Weather(
      temperature: (current['temperature'] as num).toDouble(),
      windSpeed: (current['windspeed'] as num).toDouble(),
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }
}

Future<Weather> getWeather({
  required double latitude,
  required double longitude,
}) async {
  final url = Uri.https(
    'api.open-meteo.com',
    '/v1/forecast',
    {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current_weather': 'true',
    },
  );
  final res = await http.get(url);
  if (res.statusCode != 200) throw 'Server error';
  return Weather.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
}

// 3. Connectivity helpers (connectivity_plus v6+)
Future<bool> isOnline() async {
  final result = await Connectivity().checkConnectivity();
  return !result.contains(ConnectivityResult.none);
}

Stream<List<ConnectivityResult>> defaultConnectivityStream() {
  return Connectivity().onConnectivityChanged;
}

// 4. App entry point
void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    this.onFetchMeals = getMeals,
    this.onFetchWeather = getWeather,
    this.onCheckOnline = isOnline,
    this.onConnectivityChanged = defaultConnectivityStream,
  });

  final Future<List<Meal>> Function(String query) onFetchMeals;
  final Future<Weather> Function({
    required double latitude,
    required double longitude,
  }) onFetchWeather;
  final Future<bool> Function() onCheckOnline;
  final Stream<List<ConnectivityResult>> Function() onConnectivityChanged;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomeScreen(
        onFetchMeals: onFetchMeals,
        onFetchWeather: onFetchWeather,
        onCheckOnline: onCheckOnline,
        onConnectivityChanged: onConnectivityChanged,
      ),
    );
  }
}

// 5. Home screen with shared offline banner, tabs, and refresh button
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onFetchMeals,
    required this.onFetchWeather,
    required this.onCheckOnline,
    required this.onConnectivityChanged,
  });

  final Future<List<Meal>> Function(String query) onFetchMeals;
  final Future<Weather> Function({
    required double latitude,
    required double longitude,
  }) onFetchWeather;
  final Future<bool> Function() onCheckOnline;
  final Stream<List<ConnectivityResult>> Function() onConnectivityChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchController = TextEditingController(text: 'chicken');
  final _latController = TextEditingController(text: '30.0444');
  final _lngController = TextEditingController(text: '31.2357');

  late Future<List<Meal>> _mealsFuture;
  late Future<Weather> _weatherFuture;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _online = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _mealsFuture = widget.onFetchMeals(_searchController.text.trim())..ignore();
    _weatherFuture = _fetchWeatherFromInputs()..ignore();
    _initConnectivity();
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _tabController.dispose();
    _searchController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  Future<void> _initConnectivity() async {
    final online = await widget.onCheckOnline();
    if (!mounted) return;
    setState(() => _online = online);

    _connectivitySubscription = widget.onConnectivityChanged().listen((result) {
      if (!mounted) return;
      setState(() {
        _online = !result.contains(ConnectivityResult.none);
      });
    });
  }

  Future<Weather> _fetchWeatherFromInputs() {
    final lat = double.tryParse(_latController.text.trim()) ?? 30.0444;
    final lng = double.tryParse(_lngController.text.trim()) ?? 31.2357;
    return widget.onFetchWeather(latitude: lat, longitude: lng);
  }

  void _refreshMeals() {
    final query = _searchController.text.trim();
    setState(() {
      _mealsFuture = widget.onFetchMeals(query)..ignore();
    });
  }

  void _refreshWeather() {
    setState(() {
      _weatherFuture = _fetchWeatherFromInputs()..ignore();
    });
  }

  void _refreshCurrentTab() {
    if (_tabController.index == 0) {
      _refreshMeals();
    } else {
      _refreshWeather();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meals & Weather'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.restaurant), text: 'Meals'),
            Tab(icon: Icon(Icons.wb_sunny), text: 'Weather'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (!_online)
            Container(
              width: double.infinity,
              color: Colors.red.shade700,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              child: const Text(
                'You are offline',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                MealsTab(
                  searchController: _searchController,
                  future: _mealsFuture,
                  onSearch: _refreshMeals,
                ),
                WeatherTab(
                  latController: _latController,
                  lngController: _lngController,
                  future: _weatherFuture,
                  onRefresh: _refreshWeather,
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _refreshCurrentTab,
        tooltip: 'Refresh',
        child: const Icon(Icons.refresh),
      ),
    );
  }
}

// 6. Meals tab
class MealsTab extends StatelessWidget {
  const MealsTab({
    super.key,
    required this.searchController,
    required this.future,
    required this.onSearch,
  });

  final TextEditingController searchController;
  final Future<List<Meal>> future;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: searchController,
                  decoration: const InputDecoration(
                    labelText: 'Search meal',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => onSearch(),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: onSearch,
                child: const Text('Search'),
              ),
            ],
          ),
        ),
        Expanded(
          child: MealList(future: future, onRetry: onSearch),
        ),
      ],
    );
  }
}

class MealList extends StatelessWidget {
  const MealList({
    super.key,
    required this.future,
    required this.onRetry,
  });

  final Future<List<Meal>> future;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Meal>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _ErrorView(
            message: 'Error: ${snapshot.error}',
            onRetry: onRetry,
          );
        }
        final meals = snapshot.data ?? [];
        if (meals.isEmpty) {
          return const Center(child: Text('No meals found'));
        }
        return ListView.builder(
          itemCount: meals.length,
          itemBuilder: (context, i) {
            final meal = meals[i];
            return ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.network(
                  meal.image,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 56,
                    height: 56,
                    color: Colors.grey.shade200,
                    alignment: Alignment.center,
                    child: const Icon(Icons.restaurant, color: Colors.grey),
                  ),
                ),
              ),
              title: Text(meal.name),
            );
          },
        );
      },
    );
  }
}

// 7. Weather tab
class WeatherTab extends StatelessWidget {
  const WeatherTab({
    super.key,
    required this.latController,
    required this.lngController,
    required this.future,
    required this.onRefresh,
  });

  final TextEditingController latController;
  final TextEditingController lngController;
  final Future<Weather> future;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: latController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Latitude',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: lngController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Longitude',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: onRefresh,
            child: const Text('Get weather'),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: FutureBuilder<Weather>(
              future: future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _ErrorView(
                    message: 'Error: ${snapshot.error}',
                    onRetry: onRefresh,
                  );
                }
                final weather = snapshot.data!;
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.thermostat, size: 48),
                      const SizedBox(height: 8),
                      Text(
                        '${weather.temperature.toStringAsFixed(1)} °C',
                        style: Theme.of(context).textTheme.displayMedium,
                      ),
                      const SizedBox(height: 8),
                      Text('Wind: ${weather.windSpeed} km/h'),
                      const SizedBox(height: 4),
                      Text(
                        'Lat: ${weather.latitude}, Lng: ${weather.longitude}',
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red.shade800),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
