import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../controllers/home_controller.dart';

class SideBar extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 160.h, 
      right: 0,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 15.h, horizontal: 8.w),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.85),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20.r),
            bottomLeft: Radius.circular(20.r),
          ),
          border: Border.all(color: Colors.white24, width: 1),
          boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 10)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. QR CODE (New) - Placing it first or second is good for access
            _buildBtn(Icons.qr_code_2_rounded, () => controller.showQrCode()),
            SizedBox(height: 15.h),
            
            // 2. LEADERBOARD
            _buildBtn(Icons.leaderboard_rounded, () => controller.showLeaderboard()),
            SizedBox(height: 15.h),
            
            // 3. POWERUPS
            _buildBtn(Icons.bolt_rounded, () => controller.showPowerUps()),
            SizedBox(height: 15.h),
            
            // 4. TIMERS
            _buildBtn(Icons.timer_rounded, () => controller.showDurations()),
            SizedBox(height: 15.h),
            
            // 5. CONTACT
            _buildBtn(Icons.info_rounded, () => controller.showContact()),
          ],
        ),
      ),
    );
  }

  Widget _buildBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40.w,
        height: 40.w,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white12, 
          border: Border.all(color: Colors.white10),
        ),
        child: Icon(icon, color: Colors.white, size: 22.sp),
      ),
    );
  }
}