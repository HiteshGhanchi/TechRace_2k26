import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_database/firebase_database.dart';
import 'package:geolocator/geolocator.dart'; // Import this
import 'dart:convert';
import '../../../core/services/storage_service.dart';
import '../../../core/services/location_handler.dart'; // Import this
import '../../home/views/home_view.dart';
import '../../game/views/waiting_view.dart';

class LoginController extends GetxController {
  final teamIdController = TextEditingController();
  final passwordController = TextEditingController();

  var isLoading = false.obs;
  var isPasswordHidden = true.obs;

  void togglePasswordView() => isPasswordHidden.value = !isPasswordHidden.value;

  // Helper: Emergency URL Fetch
  Future<bool> _forceFetchUrl() async {
    try {
      print("🚨 Forcing Server Link Fetch");
      final snapshot = await FirebaseDatabase.instance.ref("base_url").get();
      if (snapshot.exists) {
        String url = snapshot.value.toString();
        print("🔗 Server Link Updated: $url");
        StorageService.to.writeBaseUrl(url);
        return true;
      }
    } catch (e) {
      print("❌ Firebase unreachable: $e");
    }
    return false;
  }

  Future<void> login() async {
    if (teamIdController.text.isEmpty || passwordController.text.isEmpty) {
      Get.snackbar("Error", "Credentials Required", 
        backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    isLoading.value = true;
    
    // --- 1. GET REAL GPS LOCATION ---
    double lat = 0.0;
    double lng = 0.0;
    
    try {
      // This will ask for permissions if missing, or get the position
      Position? pos = await LocationHandler.getCurrentPosition();
      if (pos != null) {
        lat = pos.latitude;
        lng = pos.longitude;
      }
    } catch (e) {
      print("⚠️ GPS Error during login: $e");
      // Optional: You can choose to STOP login here if GPS is mandatory
      // isLoading.value = false;
      // Get.snackbar("GPS Error", "Location required to login.");
      // return;
    }
    // --------------------------------

    String baseUrl = StorageService.to.getBaseUrl();

    // 2. Safety Net: If URL is missing, try to fetch it one last time
    if (baseUrl.isEmpty) {
      bool recovered = await _forceFetchUrl();
      if (!recovered) {
        isLoading.value = false;
        Get.snackbar("System Failure", "Cannot connect to Server. Check Internet.", 
           backgroundColor: Colors.red, colorText: Colors.white);
        return;
      }
      baseUrl = StorageService.to.getBaseUrl(); 
    }

    try {
      // 3. Hit the API with REAL COORDINATES
      print("🚀 Connecting to: $baseUrl/auth/login");
      
      var response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "tid": teamIdController.text.trim(),
          "password": passwordController.text.trim(),
          "curr_lat": lat, // Sending real Latitude
          "curr_lng": lng  // Sending real Longitude
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['status'] == "1") {
        StorageService.to.writeToken(data['token']);
        StorageService.to.writeTeamId(teamIdController.text.trim());
        
        Get.snackbar("Access Granted", "Welcome, ${data['p1']} & ${data['p2']}",
          backgroundColor: Color.fromARGB(255, 2, 25, 42), colorText: Colors.white);
          
        String tid = teamIdController.text.trim();
        await _checkGameState(tid);
      } else {
        Get.snackbar("Access Denied", data['message'] ?? "Unknown Error",
          backgroundColor: Colors.red, colorText: Colors.white);
      }

    } catch (e) {
      Get.snackbar("Error", "Network Error: $e",
        backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      isLoading.value = false;
    }
  }
  
  Future<void> _checkGameState(String tid) async {
    try {
      final snapshot = await FirebaseDatabase.instance.ref("teams/$tid/state").get();
      String state = snapshot.value.toString();

      if (state == "Playing") {
        Get.offAll(() => HomeView());
      } else {
        Get.offAll(() => WaitingView());
      }
    } catch (e) {
      Get.offAll(() => WaitingView());
    }
  }
}