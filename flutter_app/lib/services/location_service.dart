import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

class LocationService {
  Timer? _locationTimer;
  String? _activeOrderId;
  Position? _lastPosition;

  Position? get lastPosition => _lastPosition;

  Future<bool> requestPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  Future<Position?> getCurrentPosition() async {
    final hasPermission = await requestPermission();
    if (!hasPermission) return null;

    try {
      _lastPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
        timeLimit: const Duration(seconds: 10),
      );
      return _lastPosition;
    } catch (_) {
      return null;
    }
  }

  /// Start broadcasting driver location every 5 seconds
  void startLocationBroadcast(String orderId) {
    _activeOrderId = orderId;
    _locationTimer?.cancel();

    _locationTimer = Timer.periodic(
      const Duration(seconds: AppConstants.locationUpdateIntervalSeconds),
      (_) async {
        final position = await getCurrentPosition();
        if (position != null) {
          try {
            await ApiService.updateLocation(
              lat: position.latitude,
              lng: position.longitude,
              orderId: _activeOrderId,
            );
          } catch (e) {
            // Silent fail for location updates
          }
        }
      },
    );
  }

  void stopLocationBroadcast() {
    _locationTimer?.cancel();
    _locationTimer = null;
    _activeOrderId = null;
  }

  Stream<Position> getPositionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        distanceFilter: 10, // meters
      ),
    );
  }

  void dispose() {
    stopLocationBroadcast();
  }
}
