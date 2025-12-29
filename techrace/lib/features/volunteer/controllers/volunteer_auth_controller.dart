import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../views/clue_validator_view.dart';
import '../views/desk_view.dart'; 

class VolunteerAuthController extends GetxController {
  final clueNoController = TextEditingController();
  final passwordController = TextEditingController();

  var isLoading = false.obs;
  var isPasswordHidden = true.obs;

  void togglePasswordView() => isPasswordHidden.value = !isPasswordHidden.value;

  // --- 1. LOGIN AS CLUE VALIDATOR (BYPASS MODE) ---
  void loginAsClueValidator() async {
    String clueNoStr = clueNoController.text.trim();
    
    // Simple Validation: Just ensure they entered a station number
    if (clueNoStr.isEmpty) {
      Get.snackbar("Error", "Please enter the Station/Clue Number", 
        backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    int clueNo = int.tryParse(clueNoStr) ?? 0;

    isLoading.value = true;
    await Future.delayed(Duration(milliseconds: 500)); // Fake loading
    isLoading.value = false;

    // SAVE SESSION (So the validator knows which station it is)
    final box = GetStorage();
    box.write('isVolunteer', true);
    box.write('clueNo', clueNo); 

    Get.snackbar("Dev Mode", "Logged in as Station #$clueNo (Auth Bypassed)", 
      backgroundColor: Colors.amber, colorText: Colors.black);

    // Navigate
    Get.offAll(() => ClueValidatorView());
  }

  // --- 2. LOGIN AS DESK (BYPASS MODE) ---
  void loginAsDesk() async {
    isLoading.value = true;
    await Future.delayed(Duration(milliseconds: 500));
    isLoading.value = false;

    final box = GetStorage();
    box.write('isVolunteer', true);
    box.write('isDesk', true);

    Get.snackbar("Dev Mode", "Logged in as Desk (Auth Bypassed)", 
      backgroundColor: Colors.amber, colorText: Colors.black);

    Get.offAll(() => DeskView()); 
  }
}