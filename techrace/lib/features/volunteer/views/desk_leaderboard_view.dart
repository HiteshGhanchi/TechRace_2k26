import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../controllers/desk_controller.dart';

class DeskLeaderboardView extends StatelessWidget {
  final DeskController controller = Get.find<DeskController>();
  final Color techGreen = Color(0xff2e92da); 

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF050B14),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text("ALL TEAMS", style: GoogleFonts.orbitron(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: techGreen),
          onPressed: () => Get.back(),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        child: Column(
          children: [
            SizedBox(height: 10.h),

            // --- SEARCH BAR ---
            TextField(
              controller: controller.searchController,
              onChanged: (val) => controller.filterTeams(val),
              style: TextStyle(color: Colors.white, fontFamily: 'Rajdhani', fontSize: 18.sp),
              decoration: InputDecoration(
                hintText: "Search by Name or Team ID...",
                hintStyle: TextStyle(color: Colors.white30),
                prefixIcon: Icon(Icons.search, color: techGreen),
                filled: true,
                fillColor: Colors.white.withOpacity(0.05),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: techGreen)),
              ),
            ),

            SizedBox(height: 20.h),

            // --- HEADERS ---
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              child: Row(
                children: [
                  SizedBox(width: 40.w, child: Text("#", style: _headerStyle())),
                  Expanded(child: Text("TEAM DETAILS", style: _headerStyle())),
                  Text("SCORE", style: _headerStyle()),
                ],
              ),
            ),
            Divider(color: Colors.white10),

            // --- LIST ---
            Expanded(
              child: Obx(() {
                if (controller.filteredTeams.isEmpty) {
                  return Center(child: Text("No teams found", style: TextStyle(color: Colors.white30)));
                }

                return ListView.builder(
                  itemCount: controller.filteredTeams.length,
                  itemBuilder: (context, index) {
                    var team = controller.filteredTeams[index];
                    int rank = controller.allTeams.indexOf(team) + 1;

                    // --- STATUS FLAGS ---
                    bool isFrozen = team['isFrozen'] ?? false;
                    bool isMeterOff = team['isMeterOff'] ?? false;
                    bool isInvisible = team['isInvisible'] ?? false;

                    // --- VISUAL LOGIC ---
                    // If invisible, reduce opacity to 0.3
                    return Opacity(
                      opacity: isInvisible ? 0.3 : 1.0, 
                      child: Container(
                        margin: EdgeInsets.symmetric(vertical: 5.h),
                        padding: EdgeInsets.all(15.w),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isFrozen ? Colors.cyanAccent : Colors.white10, // Highlight frozen border
                            width: isFrozen ? 1.5 : 1
                          ),
                        ),
                        child: Row(
                          children: [
                            // Rank
                            SizedBox(
                              width: 40.w,
                              child: Text(
                                "#$rank",
                                style: GoogleFonts.orbitron(
                                  color: rank <= 3 ? techGreen : Colors.white54, 
                                  fontWeight: FontWeight.bold
                                ),
                              ),
                            ),
                            
                            // Name & Icons
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          team['name'],
                                          style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 18.sp, fontWeight: FontWeight.bold),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      
                                      // --- STATUS ICONS ---
                                      if (isFrozen) ...[
                                        SizedBox(width: 8.w),
                                        Icon(Icons.ac_unit, color: Colors.cyanAccent, size: 16.sp), // Frozen Icon
                                      ],
                                      if (isMeterOff) ...[
                                        SizedBox(width: 5.w),
                                        Icon(Icons.location_off, color: Colors.redAccent, size: 16.sp), // Meter Off Icon
                                      ],
                                      if (isInvisible) ...[
                                        SizedBox(width: 5.w),
                                        Icon(Icons.visibility_off, color: Colors.grey, size: 16.sp), // Ghost Icon
                                      ],
                                    ],
                                  ),
                                  Text(
                                    "ID: ${team['id']}  •  ${team['state']}",
                                    style: GoogleFonts.rajdhani(color: Colors.white38, fontSize: 12.sp),
                                  ),
                                ],
                              ),
                            ),
                            
                            // Score
                            Text(
                              "${team['balance']}",
                              style: GoogleFonts.orbitron(color: techGreen, fontSize: 16.sp, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(delay: (50 * index).ms).slideX(),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  TextStyle _headerStyle() => GoogleFonts.rajdhani(color: Colors.white30, fontWeight: FontWeight.bold, fontSize: 12.sp, letterSpacing: 1);
}