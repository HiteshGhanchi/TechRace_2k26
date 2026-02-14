import 'package:get/get.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'dart:async'; // Required for StreamSubscription
import 'package:circular_countdown_timer/circular_countdown_timer.dart'; 
import 'package:geolocator/geolocator.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/services/location_handler.dart';
import '../../home/views/home_view.dart';
import '../../auth/views/login_view.dart';
import '../../../core/services/auth_service.dart';

class WaitingController extends GetxController {
  // Observable State
  var currentState = "WaitingForReg".obs; 
  
  // UI Observables
  var statusTitle = "VERIFICATION PENDING".obs;
  var statusMessage = "PLEASE HEAD TO THE REGISTRATION DESK\nAND SCAN THIS QR CODE.".obs;
  
  // Timer Controller
  final CountDownController timerController = CountDownController();
  var isTimerFinished = false.obs;
  
  // Timer State
  var duration = 0.obs; 
  
  // Database References
  late DatabaseReference _teamStateRef;
  StreamSubscription? _timerSubscription; // To listen to time changes

  @override
  void onInit() {
    super.onInit();
    _startListeningToState();
  }

  @override
  void onClose() {
    _timerSubscription?.cancel(); // Clean up listener
    super.onClose();
  }

  // --- NEW: Listen to Realtime DB for Time Changes ---
  void _listenToTimerChanges() {
    // Cancel existing listener if any to avoid duplicates
    _timerSubscription?.cancel();

    print("⏳ Listening for Game Start Time updates...");
    
    DatabaseReference timeRef = FirebaseDatabase.instance.ref("start_datetime");

    _timerSubscription = timeRef.onValue.listen((event) {
      if (!event.snapshot.exists) return;

      String timeStr = event.snapshot.value.toString();
      print("🔄 Timer Update Received: $timeStr");

      // 1. Calculate Remaining Seconds
      int secondsLeft = _calculateSecondsLeft(timeStr);
      
      // 2. Update Observable
      duration.value = secondsLeft;

      // 3. RESTART UI TIMER
      // If seconds > 0, we restart the visual timer
      if (secondsLeft > 0) {
        isTimerFinished.value = false;
        try {
          // Restart allows the UI to jump to the new time immediately
          timerController.restart(duration: secondsLeft);
        } catch (e) {
          print("UI Timer not ready yet: $e");
        }
      } else {
        isTimerFinished.value = true;
      }
    });
  }

  int _calculateSecondsLeft(String isoTime) {
    try {
      // Handle potential timezone formats
      if (!isoTime.endsWith('Z') && !isoTime.contains('+')) {
         // Assume IST if no timezone provided, or append Z
         // But best to parse as is if format is standard
      }
      
      DateTime target = DateTime.parse(isoTime);
      DateTime now = DateTime.now(); // Local time on phone
      
      // Note: If you want strict server time syncing, you'd need the offset
      // But for a countdown, phone time is usually sufficient unless user time is wrong.
      // To be safer, we assume target is UTC ('Z') and use now.toUtc()
      
      if (isoTime.endsWith('Z')) {
        now = DateTime.now().toUtc();
      }

      int diff = target.difference(now).inSeconds;
      return diff > 0 ? diff : 0;
    } catch (e) {
      print("❌ Error parsing time: $e");
      return 0;
    }
  }

  void onTimerComplete() {
    isTimerFinished.value = true;
  }

  void _startListeningToState() {
    String tid = StorageService.to.getTeamId();
    if (tid.isEmpty) {
      Get.offAll(() => LoginView());
      return;
    }

    _teamStateRef = FirebaseDatabase.instance.ref("teams/$tid/state");

    _teamStateRef.onValue.listen((event) {
      if (!event.snapshot.exists) return;

      String state = event.snapshot.value.toString();
      
      // Avoid refreshing if state hasn't actually changed
      if (currentState.value != state) {
        currentState.value = state;
        _handleStateChange(state);
      }
    });
  }

  void _handleStateChange(String state) {
    switch (state) {
      case "Playing": 
        Get.offAll(() => HomeView()); 
        break;

      case "WaitingForGameStart":
        statusTitle.value = "GAME STARTING SOON";
        statusMessage.value = "GET READY! THE RACE IS ABOUT TO BEGIN.";
        
        // START LISTENING TO TIME NOW
        _listenToTimerChanges();
        break;

      case "Banned":
        statusTitle.value = "ACCESS DENIED";
        statusMessage.value = "YOUR TEAM HAS BEEN DISQUALIFIED.";
        break;

      case "GameOver":
        statusTitle.value = "GAME OVER";
        statusMessage.value = "THANKS FOR PLAYING TECHRACE 2026";
        break;

      case "WaitingForReg":
      default:
        statusTitle.value = "VERIFICATION PENDING";
        statusMessage.value = "PLEASE HEAD TO THE REGISTRATION DESK\nAND SCAN THIS QR CODE.";
        break;
    }
  }

  Future<void> logout() async {
    Get.dialog(Center(child: CircularProgressIndicator()), barrierDismissible: false);
    double lat = 0.0, lng = 0.0;
    try {
      Position? pos = await LocationHandler.getCurrentPosition();
      if (pos != null) { lat = pos.latitude; lng = pos.longitude; }
    } catch (e) {
      Get.back();
      return; 
    }

    final tid = StorageService.to.getTeamId();
    try {
      final status = await AuthService.logout(tid: tid, lat: lat, lng: lng);
      Get.back();
      if (status == 200 || status == 401) {
        StorageService.to.clearSession();
        Get.offAll(() => LoginView());
      } else {
        Get.snackbar("Logout Failed", "Try again", backgroundColor: Colors.red, colorText: Colors.white);
      }
    } catch (e) {
      Get.back();
      Get.snackbar("Network Error", "Could not contact server", backgroundColor: Colors.red, colorText: Colors.white);
    }
  }
}