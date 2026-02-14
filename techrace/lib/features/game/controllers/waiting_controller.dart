import 'package:get/get.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http; 
import 'dart:convert'; 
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
  
  // Helper checks
  bool get isBanned => currentState.value == "Banned";
  bool get isGameOver => currentState.value == "GameOver";

  // Timer Controller
  final CountDownController timerController = CountDownController();
  var isTimerFinished = false.obs;
  
  // ✅ FIX 1: Make duration an Observable (RxInt) so the UI listens to it
  var duration = 0.obs; 
  var targetTimeIso = "".obs;
  var hasStarted = false.obs;

  late DatabaseReference _teamStateRef;

  @override
  void onInit() {
    super.onInit();
    // We do NOT fetch timer here. We wait for state to change to 'WaitingForGameStart'
    _startListeningToState();
  }

  Future<void> _fetchExactTimer() async {
    try {
      String baseUrl = StorageService.to.getBaseUrl();
      String? token = StorageService.to.getToken();

      if (baseUrl.isEmpty || token == null) return;

      print("⏳ Fetching Game Timer...");

      // ✅ FIX 2: Removed extra '/api' because your baseUrl already has it
      // Old: '$baseUrl/api/game/sync-time' -> Wrong (.../api/api/game/...)
      // New: '$baseUrl/game/sync-time'     -> Correct (.../api/game/...)
      var response = await http.get(
        Uri.parse('$baseUrl/game/sync-time'),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token"
        },
      );

      var body = jsonDecode(response.body);

      if (response.statusCode == 200 && body['status'] == "1") {
        targetTimeIso.value = body['data']['target_time_iso'] ?? "";
        DateTime now = DateTime.now();
        int secondsLeft = 0;
        try {
          final target = DateTime.parse(targetTimeIso.value);
          secondsLeft = target.isAfter(now) ? target.difference(now).inSeconds : 0;
        } catch (e) {
          secondsLeft = int.tryParse(body['data']['remaining_seconds'].toString()) ?? 0;
        }
        print("✅ Timer Received: $secondsLeft seconds");

        duration.value = secondsLeft;
        if (secondsLeft <= 0) {
          _handleTimerComplete(); 
        } else if (!hasStarted.value) {
          Future.delayed(Duration(milliseconds: 500), () {
            try {
              timerController.start();
              hasStarted.value = true;
            } catch (e) {
              print("⚠️ Timer start failed: $e");
            }
          });
        }
      }
    } catch (e) {
      print("❌ Time Sync Failed: $e");
    }
  }

  void onTimerComplete() {
    isTimerFinished.value = true;
  }

  void _handleTimerComplete() {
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
      currentState.value = state;
      _handleStateChange(state);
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
        // Fetch timer ONLY when we enter this screen
        _fetchExactTimer(); 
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
      print("⚠️ GPS Failed: $e");
      return; 
    }

    final tid = StorageService.to.getTeamId();
    final token = StorageService.to.getToken();
    if (token == null) {
      Get.back();
      Get.snackbar("Session Missing", "Please login again", backgroundColor: Colors.red, colorText: Colors.white);
      StorageService.to.clearSession();
      Get.offAll(() => LoginView());
      return;
    }

    try {
      final status = await AuthService.logout(tid: tid, lat: lat, lng: lng);
      Get.back();
      if (status == 200) {
        StorageService.to.clearSession();
        Get.offAll(() => LoginView());
      } else if (status == 401) {
        Get.snackbar("Session Expired", "Please login again", backgroundColor: Colors.orange, colorText: Colors.white);
        StorageService.to.clearSession();
        Get.offAll(() => LoginView());
      } else {
        Get.snackbar("Logout Failed", "Please try again", backgroundColor: Colors.red, colorText: Colors.white);
      }
    } catch (e) {
      Get.back();
      Get.snackbar("Network Error", "Could not contact server", backgroundColor: Colors.red, colorText: Colors.white);
    }
  }
}
