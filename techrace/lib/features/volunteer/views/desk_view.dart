import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../controllers/desk_controller.dart';
import 'volunteer_login_view.dart';
import 'desk_leaderboard_view.dart';

class DeskView extends StatelessWidget {
  final DeskController controller = Get.put(DeskController());
  
  // Distinct Color for Desk (Tech Green)
  final Color techGreen = Color(0xff2e92da); 

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF050B14),
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(
          "REGISTRATION DESK", 
          style: GoogleFonts.orbitron(color: Colors.white, fontWeight: FontWeight.bold)
        ),
        backgroundColor: Colors.transparent,
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
          // 1. SEARCH / LEADERBOARD
          IconButton(
            icon: Icon(Icons.leaderboard, color: techGreen),
            tooltip: "Search Teams",
            onPressed: () {
              // Refresh data before showing
              Get.to(() => DeskLeaderboardView());
            }, 
          ),

          SizedBox(width: 5.w), // Small Spacer

          // 2. START GAME BUTTON (The "Big Red Button")
          // Added here to be accessible but distinct
          IconButton(
            icon: Icon(Icons.rocket_launch, color: Colors.deepOrangeAccent),
            tooltip: "START GAME (ALL TEAMS)",
            onPressed: () => controller.startGame(), 
          ),
          
          SizedBox(width: 10.w), // Spacer

          // 3. LOGOUT
          IconButton(
            icon: Icon(Icons.logout, color: Colors.redAccent),
            onPressed: () => Get.offAll(() => VolunteerLoginView()), 
          )
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          children: [
            // --- 1. STATUS DISPLAY ---
            Obx(() => Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 15.h, horizontal: 10.w),
              margin: EdgeInsets.only(bottom: 20.h),
              decoration: BoxDecoration(
                color: controller.statusColor.value.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: controller.statusColor.value),
              ),
              child: Text(
                controller.statusMessage.value,
                textAlign: TextAlign.center,
                style: GoogleFonts.orbitron(
                  color: controller.statusColor.value,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )),

            // --- 2. MAIN CONTENT (Scanner vs Input) ---
            Expanded(
              child: Obx(() {
                if (controller.isManualMode.value) {
                  return _buildManualInputUI();
                } else {
                  return _buildScannerUI();
                }
              }),
            ),

            // --- 3. TOGGLE BUTTON ---
            SizedBox(height: 20.h),
            Obx(() => SizedBox(
              width: double.infinity,
              height: 50.h,
              child: OutlinedButton.icon(
                onPressed: controller.toggleManualMode,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.white24),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  backgroundColor: Colors.black, 
                ),
                icon: Icon(
                  controller.isManualMode.value ? Icons.qr_code_scanner : Icons.keyboard,
                  color: Colors.white,
                ),
                label: Text(
                  controller.isManualMode.value ? "BACK TO SCANNER" : "MANUAL CHECK-IN",
                  style: GoogleFonts.rajdhani(
                    color: Colors.white, 
                    fontWeight: FontWeight.bold, 
                    fontSize: 16.sp
                  ),
                ),
              ),
            )),
            SizedBox(height: 20.h),
          ],
        ),
      ),
    );
  }

  // --- WIDGET: SCANNER UI ---
  Widget _buildScannerUI() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        border: Border.all(color: techGreen, width: 2),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: techGreen.withOpacity(0.2), blurRadius: 20)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          alignment: Alignment.center,
          children: [
            MobileScanner(
              onDetect: (capture) {
                final List<Barcode> barcodes = capture.barcodes;
                for (final barcode in barcodes) {
                  if (barcode.rawValue != null) {
                    controller.registerTeam(barcode.rawValue!);
                  }
                }
              },
            ),
            // Overlay
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: techGreen.withOpacity(0.5), width: 40.w),
              ),
            ),
            // Animated Line
            Container(
              width: double.infinity,
              height: 2.h,
              color: techGreen,
            ).animate(onPlay: (c) => c.repeat()).moveY(begin: -150.h, end: 150.h, duration: 2000.ms),
            
            Positioned(
              bottom: 20,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                color: Colors.black54,
                child: Text("SCAN TEAM ID", style: GoogleFonts.rajdhani(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    ).animate().fadeIn();
  }

  // --- WIDGET: MANUAL INPUT UI ---
  Widget _buildManualInputUI() {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.how_to_reg, size: 60.sp, color: Colors.white24),
            SizedBox(height: 20.h),
            TextField(
              controller: controller.manualInputController,
              style: TextStyle(color: Colors.white, fontFamily: 'Rajdhani', fontSize: 24.sp),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white.withOpacity(0.05),
                hintText: "ENTER TEAM ID",
                hintStyle: TextStyle(color: Colors.white30),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide(color: Colors.white24),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide(color: techGreen, width: 2),
                ),
              ),
            ),
            SizedBox(height: 20.h),
            SizedBox(
              width: 200.w,
              height: 55.h,
              child: ElevatedButton(
                onPressed: () => controller.registerTeam(controller.manualInputController.text),
                style: ElevatedButton.styleFrom(
                  backgroundColor: techGreen,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  elevation: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("CHECK-IN", style: GoogleFonts.orbitron(fontSize: 16.sp, fontWeight: FontWeight.bold, color: Colors.black)),
                    SizedBox(width: 10.w),
                    Icon(Icons.check_circle, color: Colors.black),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ).animate().slideY(begin: 0.1, end: 0, duration: 300.ms).fadeIn();
  }
}