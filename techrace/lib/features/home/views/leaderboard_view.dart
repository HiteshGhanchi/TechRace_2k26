import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../controllers/home_controller.dart';

// ignore: use_key_in_widget_constructors
class LeaderboardView extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  // THEME COLOR
  final Color brandBlue = Color(0xff2e92da);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF050B14).withValues(alpha: 0.95), // Glassy Dark Background
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: Column(
            children: [
              SizedBox(height: 20.h),

              // --- HEADER & CLOSE BUTTON ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // 1. Title
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "GLOBAL RANKINGS",
                        style: GoogleFonts.orbitron(
                          color: brandBlue, // CHANGED TO BLUE
                          fontSize: 24.sp,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ).animate().fadeIn().moveX(begin: -20),
                    ),
                  ),
                  
                  SizedBox(width: 15.w),

                  // 2. Cross Button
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

              // --- LIST HEADER ---
              Container(
                padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 15.w),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    SizedBox(width: 40.w, child: Text("#", style: _headerStyle())),
                    Expanded(child: Text("TEAM NAME", style: _headerStyle())),
                    Text("CLUES", style: _headerStyle()),
                  ],
                ),
              ),

              SizedBox(height: 10.h),

              // --- LEADERBOARD LIST ---
              Expanded(
                child: Obx(() => ListView.separated(
                  itemCount: controller.leaderboardData.length,
                  separatorBuilder: (_, _) => SizedBox(height: 10.h),
                  itemBuilder: (context, index) {
                    var team = controller.leaderboardData[index];
                    bool isMe = team['id'] == controller.tid; 

                    return _buildRankTile(
                      rank: index + 1,
                      name: team['name'] ?? "Unknown",
                      score: team['clues']?.toString() ?? "1",
                      isMe: isMe,
                      // --- PASS NEW STATUS FLAGS ---
                      isFrozen: team['isFrozen'] ?? false,
                      isMeterOff: team['isMeterOff'] ?? false,
                      isImmune: team['isImmune'] ?? false,
                      isInvisible: team['isInvisible'] ?? false,
                    ).animate().fadeIn(delay: (30 * index).ms).slideX(begin: 0.1);
                  },
                )),
              ),
            ],
          ),
        ),
      ),
    );
  }

  TextStyle _headerStyle() => GoogleFonts.rajdhani(color: Colors.white54, fontWeight: FontWeight.bold, fontSize: 14.sp);

  Widget _buildRankTile({
    required int rank, 
    required String name, 
    required String score, 
    required bool isMe,
    // NEW PARAMS
    required bool isFrozen,
    required bool isMeterOff,
    required bool isImmune,
    required bool isInvisible,
  }) {
    Color rankColor = Colors.white;
    if (rank == 1) { rankColor = Color(0xFFFFD700); } // Gold
    else if (rank == 2) { rankColor = Color(0xFFC0C0C0); } // Silver
    else if (rank == 3) { rankColor = Color(0xFFCD7F32); } // Bronze

    return Container(
      padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 15.w),
      decoration: BoxDecoration(
        color: isMe ? brandBlue.withValues(alpha: 0.15) : Colors.black45, 
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMe ? brandBlue : Colors.white10,
          width: isMe ? 1.5 : 1
        ),
      ),
      child: Row(
        children: [
          // Rank Number
          SizedBox(
            width: 35.w,
            child: Text(
              "$rank",
              style: GoogleFonts.orbitron(
                color: rankColor,
                fontSize: 18.sp,
                fontWeight: FontWeight.bold
              ),
            ),
          ),
          
          // Team Name & Status Icons
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  name,
                  style: GoogleFonts.rajdhani(
                    color: Colors.white,
                    fontSize: 18.sp,
                    fontWeight: isMe ? FontWeight.bold : FontWeight.normal,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                
                // --- STATUS ICONS ROW ---
                if (isFrozen || isMeterOff || isImmune || isInvisible)
                  Padding(
                    padding: EdgeInsets.only(top: 4.h),
                    child: Row(
                      children: [
                        if (isFrozen) _statusIcon(Icons.ac_unit, Colors.cyanAccent),
                        if (isMeterOff) _statusIcon(Icons.location_disabled, Colors.redAccent),
                        if (isInvisible) _statusIcon(Icons.visibility_off, Colors.purpleAccent), // Visible only to self
                        if (isImmune) _statusIcon(Icons.shield, Colors.greenAccent),
                      ],
                    ),
                  )
              ],
            ),
          ),

          // Score / Clues Solved
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(20)
            ),
            child: Text(
              score,
              style: GoogleFonts.orbitron(color: brandBlue, fontSize: 14.sp),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusIcon(IconData icon, Color color) {
    return Padding(
      padding: EdgeInsets.only(right: 6.w),
      child: Icon(icon, color: color, size: 14.sp),
    );
  }
}