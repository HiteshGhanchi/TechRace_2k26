import 'dart:async'; // Required for StreamSubscription
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_database/firebase_database.dart';

class DeskController extends GetxController {
  final manualInputController = TextEditingController();
  final searchController = TextEditingController();
  
  var isLoading = false.obs;
  var statusMessage = "READY TO REGISTER".obs;
  var statusColor = Colors.white.obs;
  
  var isManualMode = false.obs;

  // RxLists for GetX (Use assignAll to update them)
  var allTeams = <Map<String, dynamic>>[].obs;      
  var filteredTeams = <Map<String, dynamic>>[].obs; 

  StreamSubscription? _teamListener; // Store the listener to manage it

  @override
  void onInit() {
    super.onInit();
    _startListening(); // Start listening ONCE when controller is created
  }

  @override
  void onClose() {
    _teamListener?.cancel(); // Stop listening when controller is destroyed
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
    // Cancel any existing listener first to avoid duplicates
    _teamListener?.cancel();

    DatabaseReference ref = FirebaseDatabase.instance.ref("teams");
    
    // Listen to changes continuously
    _teamListener = ref.onValue.listen((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      
      if (data != null) {
        List<Map<String, dynamic>> tempList = [];
        
        data.forEach((key, value) {
          // Check Frozen Status
          bool isFrozen = false;
          if (value['freezed_on'] != null) {
             String freezeStr = value['freezed_on'].toString();
             if (freezeStr.isNotEmpty && freezeStr != "null") {
                DateTime freezeTime = DateTime.parse(freezeStr);
                // 7.5 mins freeze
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

        // Sort Highest Score First
        tempList.sort((a, b) => b['balance'].compareTo(a['balance']));

        // CRITICAL: Use assignAll to ensure UI updates
        allTeams.assignAll(tempList);
        
        // Re-apply filter immediately so user sees changes
        filterTeams(searchController.text); 
      }
    });
  }

  // --- SEARCH LOGIC ---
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

  // --- REGISTER LOGIC ---
  Future<void> registerTeam(String teamId) async {
    if (teamId.isEmpty || isLoading.value) return;

    isLoading.value = true;
    _setStatus("Checking Team $teamId...", Colors.blue);

    try {
      DatabaseReference teamRef = FirebaseDatabase.instance.ref("teams/$teamId");
      
      final snapshot = await teamRef.get();
      if (!snapshot.exists) {
        _setStatus("TEAM NOT FOUND: $teamId", Colors.red);
        return;
      }

      String currentState = snapshot.child("state").value?.toString() ?? "";
      
      if (currentState == "WaitingForGameStart" || currentState == "Active") {
        _setStatus("ALREADY REGISTERED!", Colors.orange);
        return;
      }

      await teamRef.update({
        "state": "WaitingForGameStart",
        "registered_at": DateTime.now().toIso8601String(),
      });

      _setStatus("TEAM $teamId CHECKED-IN ✅", Colors.green);

    } catch (e) {
      _setStatus("Error: $e", Colors.red);
    } finally {
      isLoading.value = false;
      manualInputController.clear();
    }
  }

  void _setStatus(String msg, Color color) {
    statusMessage.value = msg;
    statusColor.value = color;
    
    if (color == Colors.red || color == Colors.green) {
       Get.snackbar(
         color == Colors.green ? "Success" : "Error", 
         msg, 
         backgroundColor: color, 
         colorText: Colors.white,
         snackPosition: SnackPosition.BOTTOM
       );
    }
  }
}