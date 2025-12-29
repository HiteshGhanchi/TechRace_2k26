import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../controllers/volunteer_auth_controller.dart';

class VolunteerLoginView extends StatelessWidget {
  final VolunteerAuthController controller = Get.put(VolunteerAuthController());

  @override
  Widget build(BuildContext context) {
    // Exact Brand Colors
    final techBlue = Color(0xff2e92da);
    final deepDark = Color(0xff121827);

    return Scaffold(
      backgroundColor: deepDark,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false, // 1. Removed Back Button
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          // --- 1. Background Shapes (Subtle Grid or Glow) ---
          Positioned(
            top: -100.h,
            right: -100.w,
            child: Container(
              width: 300.w,
              height: 300.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: techBlue.withOpacity(0.05),
                boxShadow: [BoxShadow(color: techBlue.withOpacity(0.1), blurRadius: 50, spreadRadius: 10)],
              ),
            ),
          ),

          // --- 2. The Form Content ---
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                
                // Security Icon
                Icon(Icons.admin_panel_settings_outlined, size: 80.sp, color: techBlue)
                  .animate().scale(duration: 600.ms, curve: Curves.elasticOut)
                  .then().shimmer(duration: 2000.ms, color: Colors.white54),

                SizedBox(height: 20.h),

                // 2. Forced One Line Text
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    "RESTRICTED ACCESS",
                    style: GoogleFonts.orbitron(
                      fontSize: 24.sp,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                ).animate().fadeIn(delay: 500.ms),

                Text(
                  "AUTHORIZED PERSONNEL ONLY",
                  style: GoogleFonts.rajdhani(
                    fontSize: 14.sp,
                    color: Colors.white54,
                    letterSpacing: 4,
                  ),
                ).animate().fadeIn(delay: 700.ms),

                SizedBox(height: 50.h),

                // Clue Number Field
                _buildCyberField(
                  controller: controller.clueNoController,
                  label: "CLUE ID (Validators Only)",
                  icon: Icons.tag,
                  color: techBlue,
                  isNumber: true,
                ).animate().slideX(begin: -1, end: 0, delay: 600.ms),

                SizedBox(height: 20.h),

                // Password Field
                Obx(() => _buildCyberField(
                  controller: controller.passwordController,
                  label: "ACCESS CODE",
                  icon: Icons.vpn_key_outlined,
                  color: techBlue,
                  isPassword: true,
                  isNumber: true,
                  isObscure: controller.isPasswordHidden.value,
                  onToggle: controller.togglePasswordView,
                )).animate().slideX(begin: 1, end: 0, delay: 700.ms),

                SizedBox(height: 40.h),

                // Action Buttons
                Obx(() => controller.isLoading.value 
                  ? CircularProgressIndicator(color: techBlue)
                  : Column(
                      children: [
                        // 1. Login as Validator
                        SizedBox(
                          width: double.infinity,
                          height: 55.h,
                          child: ElevatedButton(
                            onPressed: controller.loginAsClueValidator,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: techBlue,
                              shape: BeveledRectangleBorder(borderRadius: BorderRadius.circular(10.w)),
                              elevation: 10,
                              shadowColor: techBlue.withOpacity(0.5),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.check_circle_outline, color: Colors.white),
                                SizedBox(width: 10.w),
                                Text(
                                  "LOGIN AS VALIDATOR",
                                  style: GoogleFonts.rajdhani(fontSize: 18.sp, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1),
                                ),
                              ],
                            ),
                          ),
                        ),

                        SizedBox(height: 20.h),

                        // 2. Login as Desk
                        TextButton(
                          onPressed: controller.loginAsDesk,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white54,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.desktop_windows, size: 18.sp),
                              SizedBox(width: 8.w),
                              Text("ACCESS REGISTRATION DESK", style: GoogleFonts.rajdhani(fontSize: 14.sp, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ],
                    )
                ).animate().fadeIn(delay: 900.ms).moveY(begin: 20, end: 0),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCyberField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color color,
    bool isPassword = false,
    bool isObscure = false,
    bool isNumber = false,
    VoidCallback? onToggle,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        border: Border(bottom: BorderSide(color: color.withOpacity(0.5), width: 1.5)),
      ),
      child: TextField(
        controller: controller,
        obscureText: isObscure,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        style: TextStyle(color: Colors.white, fontSize: 16.sp, fontFamily: 'Rajdhani'), 
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.white38, fontSize: 14.sp),
          prefixIcon: Icon(icon, color: color),
          suffixIcon: isPassword 
            ? IconButton(icon: Icon(isObscure ? Icons.visibility_off : Icons.visibility, color: Colors.white30), onPressed: onToggle) 
            : null,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        ),
      ),
    );
  }
}