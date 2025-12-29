import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../controllers/home_controller.dart';

class ContactView extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  // Contact List Data
  final List<Map<String, String>> contacts = [
    {"name": "EVENT HEAD", "number": "+91 98765 43210", "role": "General Command"},
    {"name": "TECH SUPPORT", "number": "+91 91234 56789", "role": "App Issues"},
    {"name": "LOGISTICS", "number": "+91 99887 76655", "role": "Transport & Food"},
    {"name": "SECURITY", "number": "+91 90000 00000", "role": "Emergency Only"},
    {"name": "MEDICAL", "number": "+91 88888 88888", "role": "First Aid"},
  ];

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

              // --- 1. HEADER & CLOSE BUTTON ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "COMMUNICATION",
                    style: GoogleFonts.orbitron(
                      color: Color(0xff2e92da), // Brand Blue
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

              SizedBox(height: 10.h),
              Text(
                "TAP A CONTACT TO INITIATE VOICE CALL",
                style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 12.sp),
              ),
              SizedBox(height: 30.h),

              // --- 2. CONTACT LIST ---
              Expanded(
                child: ListView.separated(
                  itemCount: contacts.length,
                  separatorBuilder: (_, __) => SizedBox(height: 15.h),
                  itemBuilder: (context, index) {
                    var contact = contacts[index];
                    return GestureDetector(
                      onTap: () => controller.makePhoneCall(contact['number']!),
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 20.w),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: Color(0xff2e92da).withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Color(0xff2e92da).withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.phone_in_talk, color: Color(0xff2e92da), size: 24.sp),
                            ),
                            SizedBox(width: 20.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    contact['name']!,
                                    style: GoogleFonts.orbitron(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold),
                                  ),
                                  SizedBox(height: 4.h),
                                  Text(
                                    contact['role']!,
                                    style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 12.sp),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    contact['number']!,
                                    style: GoogleFonts.sourceCodePro(color: Color(0xff2e92da), fontSize: 14.sp, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 16.sp),
                          ],
                        ),
                      ),
                    ).animate().fadeIn(delay: (100 * index).ms).slideX();
                  },
                ),
              ),

              SizedBox(height: 20.h),
              Divider(color: Colors.white12),
              SizedBox(height: 10.h),

              // --- 3. DEVELOPER CREDITS (NEW) ---
              Column(
                children: [
                  Text(
                    "APP DEVELOPED BY",
                    style: GoogleFonts.rajdhani(color: Colors.white38, fontSize: 10.sp, letterSpacing: 2),
                  ),
                  SizedBox(height: 10.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // LinkedIn Button
                      _buildDevBtn(
                        label: "LINKEDIN",
                        icon: Icons.business, // Or use FontAwesomeIcons.linkedin if you add the package
                        color: Color(0xFF0077B5),
                        onTap: () => controller.launchWebUrl("https://www.linkedin.com/in/hiteshg13"),
                      ),
                      
                      SizedBox(width: 20.w),

                      // GitHub Button
                      _buildDevBtn(
                        label: "GITHUB",
                        icon: Icons.code, // Or use FontAwesomeIcons.github
                        color: Colors.white,
                        onTap: () => controller.launchWebUrl("https://github.com/HiteshGhanchi"),
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),
                ],
              ).animate().fadeIn(delay: 600.ms),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDevBtn({required String label, required IconData icon, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18.sp),
            SizedBox(width: 8.w),
            Text(
              label,
              style: GoogleFonts.orbitron(color: Colors.white, fontSize: 12.sp, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}