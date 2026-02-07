import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:circular_countdown_timer/circular_countdown_timer.dart';
import '../controllers/home_controller.dart';

class TimersView extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  final Color brandBlue = Color(0xff2e92da);
  final Color darkBg = Color(0xFF050B14);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: darkBg.withOpacity(0.95),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: Column(
            children: [
              SizedBox(height: 20.h),

              // --- HEADER ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("ACTIVE EFFECTS", style: GoogleFonts.orbitron(color: brandBlue, fontSize: 24.sp, fontWeight: FontWeight.bold, letterSpacing: 2)),
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Icon(Icons.close, color: Colors.white, size: 28.sp),
                  ),
                ],
              ),

              SizedBox(height: 30.h),

              // --- TIMER LIST ---
              Expanded(
                child: ListView(
                  children: [
                    // 1. FREEZE (Critical)
                    Obx(() => controller.isFrozen.value 
                      ? _buildTimerCard("SYSTEM FROZEN", controller.freezeDuration.value, Colors.redAccent, Icons.ac_unit, isCritical: true)
                      : SizedBox.shrink()
                    ),

                    // 2. METER JAMMED (Warning)
                    Obx(() => controller.isMeterOff.value 
                      ? _buildTimerCard("METER JAMMED", controller.meterOffDuration.value, Colors.orangeAccent, Icons.signal_wifi_off)
                      : SizedBox.shrink()
                    ),

                    // 3. INVISIBILITY (Buff)
                    Obx(() => controller.isInvisible.value
                      ? _buildTimerCard("GHOST PROTOCOL", controller.invisibilityDuration.value, Colors.purpleAccent, Icons.visibility_off)
                      : SizedBox.shrink()
                    ),

                    // 4. IMMUNITY (Buff)
                    Obx(() => controller.isImmune.value
                      ? _buildTimerCard("SHIELD ACTIVE", controller.immunityDuration.value, Colors.greenAccent, Icons.shield)
                      : SizedBox.shrink()
                    ),

                    Divider(color: Colors.white24, height: 30),
                    Text("HINT UNLOCKS", style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 14.sp)),
                    SizedBox(height: 10),

                    // 5. HINTS
                    Obx(() => controller.isHint1Locked.value
                      ? _buildTimerCard("HINT 1 UNLOCK", controller.hint1UnlockTime.value, Colors.white54, Icons.lock_clock, isSimple: true)
                      : _buildUnlockedCard("HINT 1 AVAILABLE")
                    ),
                    
                    SizedBox(height: 10.h),
                    
                    Obx(() => controller.isHint2Locked.value
                      ? _buildTimerCard("HINT 2 UNLOCK", controller.hint2UnlockTime.value, Colors.white54, Icons.lock_clock, isSimple: true)
                      : _buildUnlockedCard("HINT 2 AVAILABLE")
                    ),

                  ].animate(interval: 100.ms).fadeIn().slideY(begin: 0.2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimerCard(String title, int duration, Color color, IconData icon, {bool isCritical = false, bool isSimple = false}) {
    return Container(
      margin: EdgeInsets.only(bottom: 15.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: isCritical ? Colors.red.withOpacity(0.1) : Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(15.r),
        border: Border.all(color: color.withOpacity(0.5), width: isCritical ? 2 : 1),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(color: color.withOpacity(0.2), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 24.sp),
          ),
          SizedBox(width: 15.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.orbitron(color: color, fontSize: 16.sp, fontWeight: FontWeight.bold)),
                if (!isSimple) Text(isCritical ? "HALTED" : "ACTIVE", style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 12.sp)),
              ],
            ),
          ),
          CircularCountDownTimer(
            width: 50.w,
            height: 50.w,
            duration: duration > 0 ? duration : 0,
            initialDuration: 0,
            fillColor: color,
            ringColor: Colors.white10,
            strokeWidth: 5.0,
            textStyle: GoogleFonts.rajdhani(fontSize: 14.sp, color: Colors.white, fontWeight: FontWeight.bold),
            isReverse: true,
            isReverseAnimation: true,
            autoStart: true,
          ),
        ],
      ),
    );
  }

  Widget _buildUnlockedCard(String title) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15.r),
        border: Border.all(color: Colors.green, width: 1),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green),
          SizedBox(width: 15.w),
          Text(title, style: GoogleFonts.orbitron(color: Colors.green, fontSize: 16.sp, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}