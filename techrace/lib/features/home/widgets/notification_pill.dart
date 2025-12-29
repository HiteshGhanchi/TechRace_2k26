import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:circular_countdown_timer/circular_countdown_timer.dart';
import '../controllers/home_controller.dart';

class NotificationPill extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  // EXACT BRAND COLOR
  final Color brandBlue = Color(0xff2e92da);

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      // EXACT OLD APP POSITION
      top: 100.h, 
      child: Align(
        alignment: Alignment.topCenter,
        child: Obx(() {
          if (controller.notificationText.isEmpty && !controller.isFrozen.value) {
            return SizedBox.shrink();
          }

          return AnimatedContainer(
            duration: Duration(milliseconds: 300),
            curve: Curves.easeOut,
            
            // Matches the "Dynamic Island" feel but with old app placement
            constraints: BoxConstraints(
              maxWidth: 1.sw - 40.w, // Slightly wider to match old feel
              minHeight: 50.h,
            ),
            
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
            decoration: BoxDecoration(
              // EXACT BRAND BLUE
              color: brandBlue, 
              borderRadius: BorderRadius.circular(50.r),
              border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                )
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  controller.isFrozen.value ? Icons.ac_unit : Icons.info_outline,
                  color: Colors.white,
                  size: 20.sp,
                ),
                SizedBox(width: 12.w),

                Flexible(
                  child: Text(
                    controller.notificationText.value.toUpperCase(),
                    style: GoogleFonts.orbitron(
                      color: Colors.white,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                ),

                if (controller.isFrozen.value) ...[
                  SizedBox(width: 10.w),
                  Container(width: 1, height: 25.h, color: Colors.white30),
                  SizedBox(width: 10.w),
                  
                  CircularCountDownTimer(
                    width: 28.w,
                    height: 28.w,
                    duration: controller.freezeDuration.value,
                    initialDuration: 0,
                    fillColor: Colors.white,
                    ringColor: Colors.white24,
                    isReverse: true,
                    isTimerTextShown: false,
                    strokeWidth: 3.0,
                    onComplete: () => controller.unfreeze(),
                  ),
                  
                  SizedBox(width: 10.w),
                  
                  GestureDetector(
                    onTap: () => controller.reverseFreeze(),
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        "FIX",
                        style: GoogleFonts.orbitron(
                          color: brandBlue, 
                          fontWeight: FontWeight.bold,
                          fontSize: 10.sp
                        ),
                      ),
                    ),
                  )
                ]
              ],
            ),
          );
        }),
      ),
    );
  }
}