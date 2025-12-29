import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../controllers/login_controller.dart';

// ignore: use_key_in_widget_constructors
class LoginView extends StatelessWidget {
  final LoginController controller = Get.put(LoginController());

  @override
  Widget build(BuildContext context) {
    // Colors from your old app
    final techBlue = Color(0xff2e92da);
    final deepDark = Color(0xff121827);

    return Scaffold(
      backgroundColor: deepDark,
      resizeToAvoidBottomInset: false,
      body: Stack(
        alignment: Alignment.center,
        children: [
          // --- 1. Background Shapes (The Cyberpunk Geometry) ---
          
          // The Blue Top Shape
          Positioned(
            top: -150.h,
            left: 0,
            right: 0,
            child: Material(
              elevation: 10,
              shape: BeveledRectangleBorder(
                borderRadius: BorderRadius.only(
                  bottomRight: Radius.circular(150.w),
                  bottomLeft: Radius.circular(150.w),
                ),
              ),
              color: techBlue.withValues(alpha: 0.8),
              child: Container(height: 400.h),
            ),
          ).animate().slideY(begin: -1, end: 0, duration: 800.ms, curve: Curves.easeOutExpo),

          // The Dark Shape Overlay
          Positioned(
            top: -160.h, // Slightly higher to create the layered effect
            left: 0,
            right: 0,
            child: Material(
              elevation: 10,
              shape: BeveledRectangleBorder(
                borderRadius: BorderRadius.only(
                  bottomRight: Radius.circular(160.w),
                  bottomLeft: Radius.circular(160.w),
                ),
              ),
              color: deepDark, // Matches background to cut into the blue
              child: Container(height: 400.h),
            ),
          ).animate().slideY(begin: -1, end: 0, duration: 1000.ms, delay: 200.ms, curve: Curves.easeOutExpo),


          // --- 2. The Form Content ---
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(height: 100.h), // Spacing for the top shapes
                
                // Logo
                Image.asset(
                  "assets/images/logo.png",
                  height: 120.w,
                  errorBuilder: (c, o, s) => Icon(Icons.token, size: 100, color: techBlue), // Fallback if image missing
                )
                .animate()
                .scale(duration: 600.ms, curve: Curves.elasticOut)
                .shimmer(delay: 1000.ms, duration: 1500.ms),

                SizedBox(height: 20.h),

                Text(
                  "LOGIN",
                  style: GoogleFonts.orbitron(
                    fontSize: 24.sp,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ).animate().fadeIn(delay: 500.ms),

                SizedBox(height: 40.h),

                // Team ID Field
                _buildCyberField(
                  controller: controller.teamIdController,
                  label: "Team ID",
                  icon: Icons.groups_3_rounded,
                  color: techBlue,
                ).animate().slideX(begin: -1, end: 0, delay: 600.ms),

                SizedBox(height: 20.h),

                // Password Field
                Obx(() => _buildCyberField(
                  controller: controller.passwordController,
                  label: "Password",
                  icon: Icons.lock_outline_rounded,
                  color: techBlue,
                  isPassword: true,
                  isObscure: controller.isPasswordHidden.value,
                  onToggle: controller.togglePasswordView,
                )).animate().slideX(begin: 1, end: 0, delay: 700.ms),

                SizedBox(height: 40.h),

                // Login Button
                Obx(() => controller.isLoading.value 
                  ? CircularProgressIndicator(color: techBlue)
                  : SizedBox(
                      width: double.infinity,
                      height: 55.h,
                      child: ElevatedButton(
                        onPressed: controller.login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: techBlue,
                          shape: BeveledRectangleBorder(
                            borderRadius: BorderRadius.circular(10.w),
                          ),
                          elevation: 10,
                          shadowColor: techBlue.withValues(alpha: 0.6),
                        ),
                        child: Text(
                          "START THE GAME",
                          style: GoogleFonts.rajdhani(
                            fontSize: 22.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    )
                ).animate().fadeIn(delay: 900.ms).moveY(begin: 20, end: 0),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper Widget for Cyberpunk TextFields
  Widget _buildCyberField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color color,
    bool isPassword = false,
    bool isObscure = false,
    VoidCallback? onToggle,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        border: Border(bottom: BorderSide(color: color, width: 2)),
      ),
      child: TextField(
        controller: controller,
        obscureText: isObscure,
        style: TextStyle(color: Colors.white, fontSize: 16.sp),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.white60),
          prefixIcon: Icon(icon, color: color),
          suffixIcon: isPassword 
            ? IconButton(
                icon: Icon(isObscure ? Icons.visibility_off : Icons.visibility, color: Colors.white30),
                onPressed: onToggle,
              ) 
            : null,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        ),
      ),
    );
  }
}