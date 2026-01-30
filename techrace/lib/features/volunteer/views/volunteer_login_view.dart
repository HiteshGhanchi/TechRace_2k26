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
    final techBlue = Color(0xff2e92da);
    final deepDark = Color(0xff121827);

    return Scaffold(
      backgroundColor: deepDark,
      // 1. Allow the screen to resize when keyboard opens
      resizeToAvoidBottomInset: true, 
      body: Stack(
        alignment: Alignment.center,
        children: [
          // --- Background Shapes ---
          Positioned(
            top: -100.h,
            right: -100.w,
            child: Container(
              width: 300.w,
              height: 300.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: techBlue.withValues(alpha: 0.05),
                boxShadow: [BoxShadow(color: techBlue.withValues(alpha: 0.1), blurRadius: 50, spreadRadius: 10)],
              ),
            ),
          ),

          // --- The Form Content (Scrollable) ---
          Center(
            child: SingleChildScrollView(
              // 2. Add padding to ensure content isn't flush against the keyboard
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 40.h),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min, // Shrink wrap the content
                children: [
                  Icon(Icons.security, size: 80.sp, color: techBlue)
                      .animate().scale(duration: 600.ms),
                  SizedBox(height: 20.h),
                  
                  Text("AUTHORIZED ACCESS", 
                      style: GoogleFonts.orbitron(fontSize: 24.sp, color: Colors.white, fontWeight: FontWeight.bold)),
                  Text("ENTER CREDENTIALS", 
                      style: GoogleFonts.rajdhani(fontSize: 14.sp, color: Colors.white54, letterSpacing: 3)),

                  SizedBox(height: 50.h),

                  // ID Field
                  _buildCyberField(
                    controller: controller.idController,
                    label: "ID (0 for Desk, Station # for Vol)",
                    icon: Icons.badge,
                    color: techBlue,
                    isNumber: true,
                  ),

                  SizedBox(height: 20.h),

                  // Password Field
                  Obx(() => _buildCyberField(
                    controller: controller.passwordController,
                    label: "ACCESS CODE",
                    icon: Icons.password,
                    color: techBlue,
                    isPassword: true,
                    isObscure: controller.isPasswordHidden.value,
                    onToggle: controller.togglePasswordView,
                  )),

                  SizedBox(height: 40.h),

                  // Submit Button
                  Obx(() => controller.isLoading.value 
                    ? CircularProgressIndicator(color: techBlue)
                    : SizedBox(
                        width: double.infinity,
                        height: 55.h,
                        child: ElevatedButton(
                          onPressed: controller.login,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: techBlue,
                            shape: BeveledRectangleBorder(borderRadius: BorderRadius.circular(10.w)),
                          ),
                          child: Text("AUTHENTICATE", 
                            style: GoogleFonts.rajdhani(fontSize: 18.sp, fontWeight: FontWeight.bold, color: Colors.white)),
                        ),
                      )
                  ),
                ],
              ),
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
        color: Colors.white.withValues(alpha: 0.05),
        border: Border(bottom: BorderSide(color: color.withValues(alpha: 0.5), width: 1.5)),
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