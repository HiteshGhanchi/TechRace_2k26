import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart'; 
import 'package:firebase_database/firebase_database.dart';
import 'package:get_storage/get_storage.dart'; 

import '../../../core/services/storage_service.dart';
import '../../../core/services/location_handler.dart';

class ClueValidatorController extends GetxController {
  
  final manualInputController = TextEditingController();
  
  var isLoading = false.obs;
  var statusMessage = "WAITING FOR SCAN...".obs;
  var statusColor = Colors.white.obs;
  
  var isManualMode = false.obs; 
  
  int assignedClueNo = 0; 

  @override
  void onInit() {
    super.onInit();
    assignedClueNo = GetStorage().read('clueNo') ?? 1;
  }

  void toggleManualMode() {
    isManualMode.value = !isManualMode.value;
    if (!isManualMode.value) {
      statusMessage.value = "WAITING FOR SCAN...";
      statusColor.value = Colors.white;
    }
  }

  // --- MAIN VALIDATION FUNCTION ---
  Future<void> validateTeam(String teamId) async {
    if (teamId.isEmpty || isLoading.value) return;

    isLoading.value = true;
    _setStatus("Processing Team $teamId...", Colors.blue);

    try {
      // 1. FRONTEND PRE-CHECK (Freeze Status)
      DatabaseReference teamRef = FirebaseDatabase.instance.ref("teams/$teamId");
      final snapshot = await teamRef.get();
      
      if (!snapshot.exists) {
        _setStatus("INVALID TEAM ID: $teamId", Colors.red);
        return;
      }

      String freezeTimeStr = snapshot.child("freezed_on").value?.toString() ?? "";
      if (freezeTimeStr.isNotEmpty) {
        DateTime freezeTime = DateTime.parse(freezeTimeStr);
        DateTime unfreezeTime = freezeTime.add(Duration(minutes: 7, seconds: 30)); 
        
        if (DateTime.now().isBefore(unfreezeTime)) {
          int remaining = unfreezeTime.difference(DateTime.now()).inSeconds;
          _setStatus("TEAM FROZEN! Wait ${remaining}s", Colors.orange);
          return;
        }
      }

      // 2. GET VALIDATOR LOCATION
      Position? position = await LocationHandler.getCurrentPosition();
      double lat = position?.latitude ?? 0.0;
      double lng = position?.longitude ?? 0.0;

      String baseUrl = StorageService.to.getBaseUrl();
      String? token = StorageService.to.getToken();

      // 3. CALL BACKEND API
      var response = await http.post(
        Uri.parse('$baseUrl/admin/validate-team'),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token"
        },
        body: jsonEncode({
          "tid": teamId,
          "lat": lat,
          "lng": lng
        }),
      );

      var data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['status'] == "1") {
        _setStatus("SUCCESS! +${data['points']} PTS\nMoved to Level ${data['next_clue']}", Colors.green);
        manualInputController.clear();
      } else {
        _setStatus("FAILED: ${data['message']}", Colors.red);
      }

    } catch (e) {
      _setStatus("Error: $e", Colors.red);
    } finally {
      isLoading.value = false;
    }
  }

  void _setStatus(String msg, Color color) {
    statusMessage.value = msg;
    statusColor.value = color;
  }
}