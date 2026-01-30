import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:circular_countdown_timer/circular_countdown_timer.dart';
import '../controllers/home_controller.dart';

class TimersView extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  // Theme Colors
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
                  Text(
                    "SYSTEM TIMERS",
                    style: GoogleFonts.orbitron(
                      color: brandBlue, // Blue Theme
                      fontSize: 24.sp,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ).animate().fadeIn().moveX(begin: -20),
                  
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white24),
                        color: Colors.white10
                      ),
                      child: Icon(Icons.close, color: Colors.white, size: 24.sp),
                    ),
                  ).animate().fadeIn().moveX(begin: 20),
                ],
              ),

              SizedBox(height: 30.h),

              // --- TIMER LIST ---
              Expanded(
                child: ListView(
                  children: [
                    // 1. CRITICAL (Frozen)
                    Obx(() => controller.isFrozen.value 
                      ? _buildTimerCard(
                          title: "SYSTEM FROZEN",
                          duration: controller.freezeDuration.value,
                          color: Colors.redAccent,
                          icon: Icons.ac_unit,
                          isCritical: true,
                        )
                      : SizedBox.shrink()
                    ),

                    // 2. ACTIVE POWERS (Invisibility, etc.)
                    Obx(() => controller.isInvisible.value
                      ? _buildTimerCard(
                          title: "CLOAKING ACTIVE",
                          duration: controller.invisibilityDuration.value,
                          color: brandBlue,
                          icon: Icons.visibility_off,
                        )
                      : SizedBox.shrink()
                    ),

                    // 3. PASSIVE UNLOCKS (Hints)
                    // Showing them always (or conditionally)
                    // Note: accessing .value here means it reads ONCE on build. 
                    // The CircularCountDownTimer handles the countdown itself.
                    _buildTimerCard(
                      title: "HINT 1 UNLOCK",
                      duration: controller.hint1UnlockTime.value,
                      color: Colors.white54,
                      icon: Icons.lock_clock,
                      isSimple: true,
                    ),
                    
                    SizedBox(height: 10.h),
                    
                    _buildTimerCard(
                      title: "HINT 2 UNLOCK",
                      duration: controller.hint2UnlockTime.value,
                      color: Colors.white54,
                      icon: Icons.lock_clock,
                      isSimple: true,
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

  Widget _buildTimerCard({
    required String title,
    required int duration,
    required Color color,
    required IconData icon,
    bool isCritical = false,
    bool isSimple = false,
  }) {
    // If duration is 0, we can adjust logic (timer finishes instantly)
    return Container(
      margin: EdgeInsets.only(bottom: 15.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: isCritical ? Colors.red.withOpacity(0.1) : Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(15.r),
        border: Border.all(
          color: color.withOpacity(0.5),
          width: isCritical ? 2 : 1
        ),
      ),
      child: Row(
        children: [
          // Icon Box
          Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24.sp),
          ),
          
          SizedBox(width: 15.w),

          // Text Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.orbitron(
                    color: color,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (!isSimple) 
                  Text(
                    isCritical ? "HALTED" : "RUNNING...",
                    style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 12.sp),
                  ),
              ],
            ),
          ),

          // The Timer Ring
          CircularCountDownTimer(
            width: 50.w,
            height: 50.w,
            duration: duration,
            initialDuration: 0,
            fillColor: color,
            ringColor: Colors.white10,
            strokeWidth: 5.0,
            textStyle: GoogleFonts.rajdhani(
              fontSize: 14.sp,
              color: Colors.white,
              fontWeight: FontWeight.bold
            ),
            isReverse: true,
            isReverseAnimation: true,
            autoStart: true,
            // Optional: Handle what happens when timer ends
            onComplete: () {
               // You can add a callback here if you want UI to change
            },
          ),
        ],
      ),
    );
  }
}