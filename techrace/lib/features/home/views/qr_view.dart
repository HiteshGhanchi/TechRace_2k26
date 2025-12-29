import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/services/storage_service.dart';

class QrView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // Get Team ID from storage
    String teamId = StorageService.to.getTeamId();

    return Scaffold(
      backgroundColor: Color(0xFF050B14).withOpacity(0.98), // Solid dark bg for scanning contrast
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
                    "TEAM ID",
                    style: GoogleFonts.orbitron(
                      color: Color(0xff2e92da),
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

              SizedBox(height: 60.h),

              // --- QR CARD ---
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Color(0xff2e92da).withOpacity(0.3), blurRadius: 20, spreadRadius: 2)
                  ],
                ),
                child: Column(
                  children: [
                    QrImageView(
                      data: teamId,
                      version: QrVersions.auto,
                      size: 220.w,
                      backgroundColor: Colors.white,
                    ),
                    SizedBox(height: 15.h),
                    Text(
                      "SCAN TO VERIFY",
                      style: GoogleFonts.rajdhani(
                        color: Colors.black54, 
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5
                      ),
                    ),
                  ],
                ),
              ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),

              SizedBox(height: 40.h),

              // --- TEAM ID TEXT ---
              Text(
                "ID CODE",
                style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 14.sp),
              ),
              SizedBox(height: 5.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Color(0xff2e92da).withOpacity(0.5))
                ),
                child: Text(
                  teamId,
                  style: GoogleFonts.orbitron(
                    color: Colors.white, 
                    fontSize: 24.sp, 
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2
                  ),
                ),
              ).animate().fadeIn(delay: 300.ms).moveY(begin: 20),
            ],
          ),
        ),
      ),
    );
  }
}