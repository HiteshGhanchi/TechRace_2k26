import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart'; // Added animation for consistency
import '../controllers/home_controller.dart';
import 'team_selection_view.dart';

class PowerUpView extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF050B14).withOpacity(0.95), // Glassy Dark Background
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: Column(
            children: [
              SizedBox(height: 20.h),

              // --- 1. HEADER & CLOSE BUTTON (Consistent Style) ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Title
                  Text(
                    "BLACK MARKET",
                    style: GoogleFonts.orbitron(
                      color: Color(0xff2e92da), // Brand Blue
                      fontSize: 24.sp,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ).animate().fadeIn().moveX(begin: -20),
                  
                  // Cross Button (Top Right)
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

              // --- 2. POINTS BALANCE ---
              Container(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                decoration: BoxDecoration(
                  border: Border.all(color: Color(0xff2e92da)),
                  borderRadius: BorderRadius.circular(10),
                  color: Color(0xff2e92da).withOpacity(0.1)
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("AVAILABLE FUNDS", style: GoogleFonts.rajdhani(color: Colors.white70, fontWeight: FontWeight.bold)),
                    Obx(() => Text("${controller.points.value} PTS", style: GoogleFonts.orbitron(color: Colors.white, fontSize: 22.sp, fontWeight: FontWeight.bold))),
                  ],
                ),
              ).animate().fadeIn(delay: 200.ms),

              SizedBox(height: 20.h),

              // --- 3. GRID CONTENT ---
              Expanded(
                child: GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: controller.powerUps.length,
                  itemBuilder: (context, index) {
                    var power = controller.powerUps[index];
                    Color color = power['color'];
                    
                    return GestureDetector(
                      onTap: () => controller.selectPowerUp(power),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: color.withOpacity(0.5), width: 1),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.bolt, color: color, size: 40.sp),
                            SizedBox(height: 10.h),
                            Text(power['name'], style: GoogleFonts.orbitron(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold)),
                            SizedBox(height: 5.h),
                            Text(power['desc'], textAlign: TextAlign.center, style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 12.sp)),
                            Spacer(),
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: color.withOpacity(0.2),
                                borderRadius: BorderRadius.vertical(bottom: Radius.circular(15))
                              ),
                              child: Center(child: Text("${power['cost']} PTS", style: GoogleFonts.orbitron(color: color, fontWeight: FontWeight.bold))),
                            )
                          ],
                        ),
                      ),
                    ).animate().fadeIn(delay: (100 * index).ms).scale();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}