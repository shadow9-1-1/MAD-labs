import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

// 1. Camera helper (image_picker)
Future<File?> takePhoto() async {
  final picker = ImagePicker();
  final photo = await picker.pickImage(source: ImageSource.camera);
  if (photo == null) return null;
  return File(photo.path);
}

// 2. Location helpers (geolocator)
Future<void> ensureLocationPermission() async {
  var perm = await Geolocator.checkPermission();
  if (perm == LocationPermission.denied) {
    perm = await Geolocator.requestPermission();
  }
  if (perm == LocationPermission.denied ||
      perm == LocationPermission.deniedForever) {
    throw 'Permission denied';
  }
}

Future<Position> getLocation() async {
  await ensureLocationPermission();
  return Geolocator.getCurrentPosition();
}

// 3. Movement tracking helpers
Stream<Position> trackLocation() {
  return Geolocator.getPositionStream(
    locationSettings: const LocationSettings(distanceFilter: 10),
  );
}

double metersBetween(Position a, Position b) {
  return Geolocator.distanceBetween(
    a.latitude,
    a.longitude,
    b.latitude,
    b.longitude,
  );
}

// 4. Journal entry model
class JournalEntry {
  const JournalEntry({
    required this.photoPath,
    this.latitude,
    this.longitude,
  });

  final String photoPath;
  final double? latitude;
  final double? longitude;
}

// 5. App entry point
void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    this.onTakePhoto = takePhoto,
    this.onGetLocation = getLocation,
    this.onEnsurePermission = ensureLocationPermission,
    this.onTrackLocation = trackLocation,
  });

  final Future<File?> Function() onTakePhoto;
  final Future<Position> Function() onGetLocation;
  final Future<void> Function() onEnsurePermission;
  final Stream<Position> Function() onTrackLocation;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Photo Journal & Fitness'),
            bottom: const TabBar(
              tabs: [
                Tab(icon: Icon(Icons.photo_camera), text: 'Journal'),
                Tab(icon: Icon(Icons.directions_run), text: 'Fitness'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              PhotoJournalTab(
                onTakePhoto: onTakePhoto,
                onGetLocation: onGetLocation,
              ),
              FitnessTab(
                onEnsurePermission: onEnsurePermission,
                onTrackLocation: onTrackLocation,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 6. Photo Journal tab
class PhotoJournalTab extends StatefulWidget {
  const PhotoJournalTab({
    super.key,
    required this.onTakePhoto,
    required this.onGetLocation,
  });

  final Future<File?> Function() onTakePhoto;
  final Future<Position> Function() onGetLocation;

  @override
  State<PhotoJournalTab> createState() => _PhotoJournalTabState();
}

class _PhotoJournalTabState extends State<PhotoJournalTab> {
  final List<JournalEntry> _entries = [];
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _handleTakePhoto() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final photo = await widget.onTakePhoto();
      if (photo == null) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        return;
      }

      double? lat;
      double? lng;
      String? locationError;
      try {
        final pos = await widget.onGetLocation();
        lat = pos.latitude;
        lng = pos.longitude;
      } catch (e) {
        locationError = e.toString();
      }

      if (!mounted) return;
      setState(() {
        _entries.add(
          JournalEntry(
            photoPath: photo.path,
            latitude: lat,
            longitude: lng,
          ),
        );
        _errorMessage = locationError;
        _isLoading = false;
      });

      if (locationError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(locationError)),
        );
      }
    } catch (e) {
      if (!mounted) return;
      final message = e.toString();
      setState(() {
        _errorMessage = message;
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Widget _buildPhotoPreview(String path, {double? height, double? width}) {
    return Image.file(
      File(path),
      height: height,
      width: width,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Container(
        height: height,
        width: width,
        color: Colors.grey.shade200,
        alignment: Alignment.center,
        child: const Icon(Icons.broken_image, color: Colors.grey),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final latest = _entries.isNotEmpty ? _entries.last : null;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton.icon(
            onPressed: _isLoading ? null : _handleTakePhoto,
            icon: const Icon(Icons.camera_alt),
            label: Text(_isLoading ? 'Capturing...' : 'Take photo'),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Card(
              color: Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Colors.red.shade900),
                ),
              ),
            ),
          ],
          if (latest != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: _buildPhotoPreview(latest.photoPath, height: 180),
            ),
            const SizedBox(height: 8),
            Text(
              latest.latitude != null && latest.longitude != null
                  ? 'Lat: ${latest.latitude!.toStringAsFixed(5)}, Lng: ${latest.longitude!.toStringAsFixed(5)}'
                  : 'Location unavailable',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Saved entries (${_entries.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _entries.isEmpty
                ? const Center(child: Text('No photos yet'))
                : ListView.builder(
                    itemCount: _entries.length,
                    itemBuilder: (context, index) {
                      final entry = _entries[index];
                      final coords =
                          entry.latitude != null && entry.longitude != null
                              ? '${entry.latitude!.toStringAsFixed(5)}, ${entry.longitude!.toStringAsFixed(5)}'
                              : 'Location unavailable';
                      return ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: _buildPhotoPreview(
                            entry.photoPath,
                            width: 48,
                            height: 48,
                          ),
                        ),
                        title: Text(entry.photoPath),
                        subtitle: Text(coords),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// 7. Fitness tracking tab
class FitnessTab extends StatefulWidget {
  const FitnessTab({
    super.key,
    required this.onEnsurePermission,
    required this.onTrackLocation,
  });

  final Future<void> Function() onEnsurePermission;
  final Stream<Position> Function() onTrackLocation;

  @override
  State<FitnessTab> createState() => _FitnessTabState();
}

class _FitnessTabState extends State<FitnessTab> {
  StreamSubscription<Position>? _subscription;
  Position? _lastPosition;
  double _totalDistance = 0;
  int _pointCount = 0;
  bool _isTracking = false;
  String? _errorMessage;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _startTracking() async {
    setState(() => _errorMessage = null);

    try {
      await widget.onEnsurePermission();
    } catch (e) {
      if (!mounted) return;
      final message = e.toString();
      setState(() => _errorMessage = message);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      return;
    }

    if (!mounted) return;
    final subscription = widget.onTrackLocation().listen(
      (position) {
        if (!mounted) return;
        setState(() {
          if (_lastPosition != null) {
            _totalDistance += metersBetween(_lastPosition!, position);
          }
          _lastPosition = position;
          _pointCount++;
        });
      },
      onError: (Object error) {
        if (!mounted) return;
        final message = error.toString();
        setState(() {
          _errorMessage = message;
          _isTracking = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      },
    );

    setState(() {
      _subscription = subscription;
      _isTracking = true;
    });
  }

  void _stopTracking() {
    final subscription = _subscription;
    setState(() {
      _subscription = null;
      _isTracking = false;
    });
    subscription?.cancel();
  }

  void _reset() {
    setState(() {
      _lastPosition = null;
      _totalDistance = 0;
      _pointCount = 0;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Total distance'),
          const SizedBox(height: 8),
          Text(
            '${_totalDistance.toStringAsFixed(1)} m',
            style: Theme.of(context).textTheme.displaySmall,
          ),
          const SizedBox(height: 8),
          Text('Points recorded: $_pointCount'),
          if (_lastPosition != null) ...[
            const SizedBox(height: 8),
            Text(
              'Last: ${_lastPosition!.latitude.toStringAsFixed(5)}, ${_lastPosition!.longitude.toStringAsFixed(5)}',
            ),
          ],
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            Card(
              color: Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Colors.red.shade900),
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: _isTracking ? _stopTracking : _startTracking,
                child: Text(_isTracking ? 'Stop tracking' : 'Start tracking'),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: _isTracking ? null : _reset,
                child: const Text('Reset'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
