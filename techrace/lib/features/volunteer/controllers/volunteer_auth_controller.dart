import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_database/firebase_database.dart'; 
import 'dart:convert';
import '../../../core/services/storage_service.dart';
import '../views/clue_validator_view.dart';
import '../views/desk_view.dart'; 

class VolunteerAuthController extends GetxController {
  final idController = TextEditingController();
  final passwordController = TextEditingController();

  var isLoading = false.obs;
  var isPasswordHidden = true.obs;

  @override
  void onInit() {
    super.onInit();
    _fetchBaseUrl(); 
  }

  void togglePasswordView() => isPasswordHidden.value = !isPasswordHidden.value;

  Future<void> _fetchBaseUrl() async {
    try {
      final ref = FirebaseDatabase.instance.ref("base_url");
      final snapshot = await ref.get();
      if (snapshot.exists) {
        String url = snapshot.value.toString();
        if (url.endsWith("/")) url = url.substring(0, url.length - 1);
        StorageService.to.writeBaseUrl(url);
        print("🌍 VOLUNTEER: Base URL set to $url");
      }
    } catch (e) {
      print("⚠️ VOLUNTEER: Firebase URL fetch failed, using fallback.");
    }
  }

  void login() async {
    String id = idController.text.trim();
    String password = passwordController.text.trim();

    if (id.isEmpty || password.isEmpty) {
      Get.snackbar("Error", "Enter ID & Password", backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    isLoading.value = true;
    
    // 1. GET URL
    String baseUrl = StorageService.to.getBaseUrl();
    String fullUrl = '$baseUrl/admin/login';
    
    print("🚀 CONNECTING TO: $fullUrl"); // DEBUG LOG

    try {
      var response = await http.post(
        Uri.parse(fullUrl), 
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({ "cid": id, "password": password }),
      );

      print("📥 STATUS: ${response.statusCode}"); // DEBUG LOG
      print("📥 BODY: ${response.body}");         // DEBUG LOG

      // 2. CHECK STATUS FIRST
      if (response.statusCode != 200 && response.statusCode != 401) {
        throw "Server Error: ${response.statusCode}";
      }

      // 3. SAFE DECODE
      var data;
      try {
        data = jsonDecode(response.body);
      } catch (e) {
        throw "Bad Response (Not JSON). Server sent: ${response.body}";
      }

      if (response.statusCode == 200 && data['status'] == "1") {
        String token = data['token'];
        String role = data['role'] ?? "volunteer";
        
        StorageService.to.writeToken(token); 
        
        final box = GetStorage();
        box.write('isVolunteer', true);
        box.write('role', role);

        if (role == 'admin') {
          Get.offAll(() => DeskView());
        } else {
          int clueId = int.tryParse(id) ?? 0;
          box.write('clueNo', clueId); 
          Get.offAll(() => ClueValidatorView());
        }
      } else {
        Get.snackbar("Failed", data['message'] ?? "Unknown Error", backgroundColor: Colors.red, colorText: Colors.white);
      }

    } catch (e) {
      print("❌ CRITICAL ERROR: $e");
      Get.snackbar("Connection Error", e.toString(), backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      isLoading.value = false;
    }
  }
}