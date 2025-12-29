import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

class LocationHandler {
  
  /// Tries to get location. If fails, it throws an error or opens settings.
  static Future<Position?> getCurrentPosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    // 1. Check if GPS is On
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Force user to turn on GPS
      await Geolocator.openLocationSettings();
      return Future.error('Location services are disabled.');
    }

    // 2. Check Permissions
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        Get.snackbar("Permission Denied", "We need GPS to track your team.");
        return Future.error('Location permissions are denied');
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      Get.snackbar("Permission Blocked", "Please enable GPS in Phone Settings.");
      return Future.error('Location permissions are permanently denied');
    }

    // 3. Get Position (High Accuracy)
    return await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high, // Force High Accuracy
      ),
    );
  }
}