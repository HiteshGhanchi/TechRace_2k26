import 'dart:async'; 
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../../core/services/storage_service.dart';

class DeskController extends GetxController {
  final manualInputController = TextEditingController();
  final searchController = TextEditingController();
  
  var isLoading = false.obs;
  var statusMessage = "READY TO REGISTER".obs;
  var statusColor = Colors.white.obs;
  
  var isManualMode = false.obs;

  var allTeams = <Map<String, dynamic>>[].obs;      
  var filteredTeams = <Map<String, dynamic>>[].obs; 

  StreamSubscription? _teamListener;

  @override
  void onInit() {
    super.onInit();
    _startListening(); 
  }

  @override
  void onClose() {
    _teamListener?.cancel(); 
    super.onClose();
  }

  void toggleManualMode() {
    isManualMode.value = !isManualMode.value;
    if (!isManualMode.value) {
      statusMessage.value = "READY TO REGISTER";
      statusColor.value = Colors.white;
    }
  }

  // --- REAL-TIME LISTENER ---
  void _startListening() {
    _teamListener?.cancel();
    DatabaseReference ref = FirebaseDatabase.instance.ref("teams");
    
    _teamListener = ref.onValue.listen((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      
      if (data != null) {
        List<Map<String, dynamic>> tempList = [];
        
        data.forEach((key, value) {
          bool isFrozen = false;
          // ... (Existing freeze logic check) ...
          if (value['freezed_on'] != null) {
             String freezeStr = value['freezed_on'].toString();
             if (freezeStr.isNotEmpty && freezeStr != "null") {
                DateTime freezeTime = DateTime.parse(freezeStr);
                if (DateTime.now().isBefore(freezeTime.add(Duration(minutes: 7, seconds: 30)))) {
                  isFrozen = true;
                }
             }
          }

          tempList.add({
            "id": key,
            "name": value['name'] ?? "Unknown",
            "balance": int.tryParse(value['balance'].toString()) ?? 0,
            "state": value['state'] ?? "Unknown",
            "isFrozen": isFrozen,
            "isInvisible": value['is_invisible'] == true || value['is_invisible'] == "true", 
            "isMeterOff": value['is_meter_off'] == true || value['is_meter_off'] == "true",
          });
        });

        tempList.sort((a, b) => b['balance'].compareTo(a['balance']));
        allTeams.assignAll(tempList);
        filterTeams(searchController.text); 
      }
    });
  }

  void filterTeams(String query) {
    if (query.isEmpty) {
      filteredTeams.assignAll(allTeams);
    } else {
      String lowerQuery = query.toLowerCase();
      var results = allTeams.where((team) {
        final name = team['name'].toString().toLowerCase();
        final id = team['id'].toString().toLowerCase();
        return name.contains(lowerQuery) || id.contains(lowerQuery);
      }).toList();
      filteredTeams.assignAll(results);
    }
  }

  Future<void> registerTeam(String teamId) async {
    if (teamId.isEmpty || isLoading.value) return;

    isLoading.value = true;
    _setStatus("Contacting Server...", Colors.blue);

    try {
      String baseUrl = StorageService.to.getBaseUrl();
      String? token = StorageService.to.getToken();

      if (token == null) {
        _setStatus("Auth Error: Re-login", Colors.red);
        return;
      }

      // FIX: Base URL already has '/api', so we just add '/admin/check-in'
      final url = '$baseUrl/admin/check-in';
      print("🚀 CHECK-IN: $url");

      var response = await http.post(
        Uri.parse(url),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token"
        },
        body: jsonEncode({ "tid": teamId }),
      );

      // SAFETY: Handle Non-JSON response
      var data;
      try {
        data = jsonDecode(response.body);
      } catch (e) {
        _setStatus("Server Error: Bad Response", Colors.red);
        return;
      }

      // --- LOGIC FIX: Handle Status 2 (Already Registered) ---
      if (response.statusCode == 200) {
        if (data['status'] == "1") {
          // Success
          _setStatus("SUCCESS: ${data['message']}", Colors.green);
        } else if (data['status'] == "2") {
          // Already Registered - Show Blue/Neutral message, NOT failure
          _setStatus("ALREADY REGISTERED", Colors.cyan); 
        } else {
          // Actual Logic Failure
          _setStatus("FAILED: ${data['message']}", Colors.orange);
        }
      } else {
        _setStatus("Server Error: ${response.statusCode}", Colors.red);
      }

    } catch (e) {
      _setStatus("Connection Error", Colors.red);
    } finally {
      isLoading.value = false;
      manualInputController.clear();
    }
  }

  Future<void> startGame() async {
    bool confirm = await Get.dialog(
      AlertDialog(
        title: Text("START GAME?", style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text("This will activate ALL teams currently in the Waiting Area."),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: Text("CANCEL")),
          ElevatedButton(
            onPressed: () => Get.back(result: true), 
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text("START NOW", style: TextStyle(color: Colors.white)),
          ),
        ],
      )
    ) ?? false;

    if (!confirm) return;

    isLoading.value = true;
    _setStatus("INITIALIZING LAUNCH...", Colors.orange);

    try {
      String baseUrl = StorageService.to.getBaseUrl();
      String? token = StorageService.to.getToken();

      // FIX: Base URL already has '/api'
      final url = '$baseUrl/admin/start-game';

      var response = await http.post(
        Uri.parse(url),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token"
        },
      );

      var data;
      try {
        data = jsonDecode(response.body);
      } catch (e) {
        _setStatus("Server Error: Bad Response", Colors.red);
        return;
      }

      if (response.statusCode == 200 && data['status'] == "1") {
        _setStatus("🚀 ${data['message']}", Colors.green);
      } else {
        _setStatus("FAILED: ${data['message']}", Colors.red);
      }

    } catch (e) {
      _setStatus("Network Error", Colors.red);
    } finally {
      isLoading.value = false;
    }
  }

  void _setStatus(String msg, Color color) {
    statusMessage.value = msg;
    statusColor.value = color;
  }
}