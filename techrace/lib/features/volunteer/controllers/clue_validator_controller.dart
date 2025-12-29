import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:get_storage/get_storage.dart';

class ClueValidatorController extends GetxController {
  final manualInputController = TextEditingController();
  
  var isLoading = false.obs;
  var statusMessage = "WAITING FOR SCAN...".obs;
  var statusColor = Colors.white.obs;
  
  // NEW: To toggle between Scanner and Text Input
  var isManualMode = false.obs; 

  int assignedClueNo = 0;

  @override
  void onInit() {
    super.onInit();
    assignedClueNo = GetStorage().read('clueNo') ?? 1; 
  }

  void toggleManualMode() {
    isManualMode.value = !isManualMode.value;
    // Reset status when switching modes
    if (!isManualMode.value) {
      statusMessage.value = "WAITING FOR SCAN...";
      statusColor.value = Colors.white;
    }
  }

  // ... (Keep existing validateTeam and _calculatePoints logic exactly as before) ...
  
  // --- MAIN VALIDATION FUNCTION ---
  Future<void> validateTeam(String teamId) async {
    // ... [Copy your existing validateTeam logic here] ...
    // Just ensure you add this line at the start:
    if (teamId.isEmpty || isLoading.value) return;

    isLoading.value = true;
    _setStatus("Processing Team $teamId...", Colors.blue);

    try {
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

      int currentClue = int.tryParse(snapshot.child("current_clue_no").value.toString()) ?? 0;
      
      if (currentClue != assignedClueNo) {
        if (currentClue > assignedClueNo) {
           _setStatus("Team already passed this station!", Colors.orange);
        } else {
           _setStatus("Team is at Clue #$currentClue (Not here!)", Colors.red);
        }
        return;
      }

      int currentBalance = int.tryParse(snapshot.child("balance").value.toString()) ?? 0;
      int pointsToAdd = await _calculatePoints(teamId);

      int nextClueNo = assignedClueNo + 1;
      int randomRoute = Random().nextInt(2) + 1; 

      await teamRef.update({
        "cid": "$nextClueNo$randomRoute",
        "balance": currentBalance + pointsToAdd,
        "current_clue_no": nextClueNo,
        "prev_clue_solved_timestamp": DateTime.now().toIso8601String(),
        "hint_1": "-999", 
        "hint_2": "-999",
      });

      _setStatus("SUCCESS! Team $teamId Advanced (+ $pointsToAdd Pts)", Colors.green);

    } catch (e) {
      _setStatus("Error: ${e.toString()}", Colors.red);
    } finally {
      isLoading.value = false;
      manualInputController.clear();
    }
  }

  Future<int> _calculatePoints(String teamId) async {
    int basePoints = 30;
    int maxTimeBonus = 60; 

    DateTime now = DateTime.now();
    DateTime startTime;

    if (assignedClueNo == 1) {
      final startRef = await FirebaseDatabase.instance.ref("start_datetime").get();
      if (startRef.exists) {
        startTime = DateTime.parse(startRef.value.toString());
      } else {
        startTime = now.subtract(Duration(minutes: 60)); 
      }
    } else {
      final prevRef = await FirebaseDatabase.instance.ref("teams/$teamId/prev_clue_solved_timestamp").get();
      if (prevRef.exists) {
        startTime = DateTime.parse(prevRef.value.toString());
      } else {
        startTime = now.subtract(Duration(minutes: 60)); 
      }
    }

    int minutesTaken = now.difference(startTime).inMinutes;
    int timeBonus = maxTimeBonus - minutesTaken;
    if (timeBonus < 0) timeBonus = 0;

    return basePoints + timeBonus;
  }

  void _setStatus(String msg, Color color) {
    statusMessage.value = msg;
    statusColor.value = color;
    
    if (color == Colors.red || color == Colors.orange) {
       Get.snackbar("Alert", msg, backgroundColor: color, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
    } else if (color == Colors.green) {
       Get.snackbar("Success", msg, backgroundColor: color, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
    }
  }
}