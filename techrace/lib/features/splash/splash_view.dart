import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lottie/lottie.dart'; 
import '../../core/services/storage_service.dart';
import '../game/views/waiting_view.dart';
import '../home/views/home_view.dart';
import '../auth/views/login_view.dart';
import '../../core/services/location_handler.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class SplashController extends GetxController {
  @override
  void onInit() {
    super.onInit();
    _bootSequence();
  }

  Future<void> _bootSequence() async {

    try {
      await LocationHandler.getCurrentPosition(); 
    } catch (e) {
      // We continue anyway, but the app might prompt again later
    }

    await Future.delayed(Duration(seconds: 2));

    // 1. Fetch URL
    try {
      final ref = FirebaseDatabase.instance.ref("base_url");
      final snapshot = await ref.get();
      if (snapshot.exists) {
        StorageService.to.writeBaseUrl(snapshot.value.toString());
      }
    } catch (e) {
      print("⚠️ Offline Mode");
    }

    // 2. SMART NAVIGATION
    if (StorageService.to.hasToken) {
      String tid = StorageService.to.getTeamId();
      await _checkGameState(tid);
    } else {
      Get.offAll(() => LoginView());
    }
  }

  Future<void> _checkGameState(String tid) async {
    try {
      final snapshot = await FirebaseDatabase.instance.ref("teams/$tid/state").get();
      
      if (snapshot.exists) {
        String state = snapshot.value.toString();
        if (state == "Active" || state == "Playing") {
          Get.offAll(() => HomeView());
        } else {
          Get.offAll(() => WaitingView());
        }
      } else {
        // Edge case: Team deleted from DB but token exists on phone
        Get.offAll(() => LoginView());
      }
    } catch (e) {
      // Offline fallback: Default to Waiting to be safe, or Home if you prefer
      Get.offAll(() => WaitingView());
    }
  }
}
class SplashView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // We don't need to store the controller in a variable if we don't use it in UI
    Get.put(SplashController());
    
    return Scaffold(
      backgroundColor: const Color(0xFF121827), // Deep Navy
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 1. The Main Logo (Text Removed)
            Image.asset(
              "assets/images/logo.png", 
              width: 250.w // Made it slightly bigger since text is gone
            )
            .animate()
            .scale(duration: 800.ms, curve: Curves.elasticOut)
            .fadeIn(duration: 500.ms),

            SizedBox(height: 40),

            // 2. The "Running" Animation (Replaces Circular Loader)
            // If you don't have the JSON yet, this container is a placeholder
            SizedBox(
              height: 300.h,
              width: 300.w,
              child: Lottie.asset(
                'assets/animations/running.json', // Your downloaded file
                errorBuilder: (context, error, stackTrace) {
                  // Fallback if you haven't downloaded the file yet
                  return CircularProgressIndicator(color: Color(0xFF66fcf1));
                },
              ),
            ),

            SizedBox(height: 20),

            // 3. Status Text (Blinking effect)
            Text(
              "ESTABLISHING UPLINK...",
              style: GoogleFonts.rajdhani(
                color: const Color(0xFF66fcf1), // Neon Cyan
                fontSize: 16,
                letterSpacing: 2,
                fontWeight: FontWeight.bold
              ),
            ).animate(onPlay: (controller) => controller.repeat(reverse: true))
             .fadeIn(duration: 600.ms)
             .then(delay: 500.ms)
             .fadeOut(duration: 600.ms), // Blinking effect
          ],
        ),
      ),
    );
  }
}