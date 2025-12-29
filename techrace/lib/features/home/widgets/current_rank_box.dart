import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import '../controllers/home_controller.dart';

class CurrentRankBox extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 130.h, 
      right: 15.w,
      child: GestureDetector( // WRAP IN GESTURE DETECTOR
        onTap: () => controller.showLeaderboard(), // CALL THE FUNCTION
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.9),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: Color(0xFF66fcf1), width: 1.5), 
            boxShadow: [
              BoxShadow(
                color: Color(0xFF66fcf1).withOpacity(0.3),
                blurRadius: 10,
                spreadRadius: 1,
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "RANK",
                style: GoogleFonts.rajdhani(
                  color: Colors.white70,
                  fontSize: 10.sp,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              Obx(() => Text(
                "#${controller.currentRank.value}",
                style: GoogleFonts.orbitron(
                  color: Colors.white,
                  fontSize: 22.sp,
                  fontWeight: FontWeight.bold,
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }
}