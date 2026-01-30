import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../controllers/home_controller.dart';

class GameSheet extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.22, // Increased to show Clue Text
      minChildSize: 0.22,     // Increased minimum height
      maxChildSize: 0.85,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Color(0xFF0B0E11).withValues(alpha: 0.98), 
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            border: Border.all(color: Color(0xFF2E92DA), width: 1),
            boxShadow: [
              BoxShadow(
                color: Color(0xFF2E92DA).withValues(alpha: 0.3), 
                blurRadius: 20, 
                spreadRadius: 5
              )
            ],
          ),
          child: Column( // Use Column to fix the Handle
            children: [
              SizedBox(height: 10.h),
              // Handle
              Container(width: 40.w, height: 4.h, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
              SizedBox(height: 15.h),

              // SCROLLABLE CONTENT
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        
                        // --- NEW HEADER: POINTS & RANK ---
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // POINTS (Top Left)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("BALANCE", style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 10.sp, fontWeight: FontWeight.bold)),
                                Obx(() => Text(
                                  "${controller.points.value} PTS", 
                                  style: GoogleFonts.orbitron(color: Color(0xFF00FF88), fontSize: 18.sp, fontWeight: FontWeight.bold)
                                )),
                              ],
                            ),

                            // RANK (Top Right)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text("CURRENT RANK", style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 10.sp, fontWeight: FontWeight.bold)),
                                Obx(() => Text(
                                  "#${controller.currentRank.value}", 
                                  style: GoogleFonts.orbitron(color: Color(0xFF2E92DA), fontSize: 24.sp, fontWeight: FontWeight.bold)
                                )),
                              ],
                            ),
                          ],
                        ),

                        Divider(color: Colors.white12, height: 20),

                        // --- MAIN CLUE DISPLAY (Always Visible due to minChildSize) ---
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text("ACTIVE OBJECTIVE", style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 12.sp, letterSpacing: 1.5))
                        ),
                        SizedBox(height: 5.h),
                        Obx(() => _buildContent(controller.activeClue)),
                        
                        SizedBox(height: 30.h), // Gap before hints

                        // --- HINTS SECTION ---
                        _buildHintSection("HINT 1", controller.hint1, 1),
                        SizedBox(height: 15.h),
                        _buildHintSection("HINT 2", controller.hint2, 2),
                        
                        SizedBox(height: 50.h), 
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ... (Keep _buildContent and _buildHintSection same as before) ...
  // Paste helper methods here from previous GameSheet code
  Widget _buildContent(Map<String, dynamic> data) {
    String type = data['type'] ?? 'text';
    String content = data['content'] ?? '';

    if (type == 'image') {
      return Container(
        height: 200.h,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white24),
          color: Colors.black,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Image.network(
            content,
            fit: BoxFit.cover,
            errorBuilder: (c, e, s) => Center(child: Icon(Icons.broken_image, color: Colors.white24)),
          ),
        ),
      );
    } else if (type == 'audio') {
      return Container(
        padding: EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white10,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Color(0xFF2E92DA).withOpacity(0.5))
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Color(0xFF2E92DA),
              child: Icon(Icons.play_arrow, color: Colors.white),
            ),
            SizedBox(width: 15.h),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("AUDIO CLUE", style: GoogleFonts.orbitron(color: Colors.white, fontSize: 14)),
                  SizedBox(height: 5.h),
                  LinearProgressIndicator(value: 0.3, color: Color(0xFF66fcf1), backgroundColor: Colors.black),
                ],
              ),
            )
          ],
        ),
      );
    } else {
      return Text(
        content,
        style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 20.sp, height: 1.3, fontWeight: FontWeight.bold),
        textAlign: TextAlign.center,
        maxLines: 3, // Limit lines for collapsed view
        overflow: TextOverflow.ellipsis,
      );
    }
  }

  Widget _buildHintSection(String label, RxMap hintData, int index) {
      return Obx(() {
      bool isUnlocked = hintData['unlocked'] == true;
      
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: isUnlocked ? Colors.black38 : Color(0xFF1A0505), // Greenish tint vs Red tint
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isUnlocked ? Color(0xFF00FF88) : Colors.redAccent.withValues(alpha: 0.5)
          )
        ),
        child: Column(
          children: [
            // Header Strip
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 15, vertical: 8),
              decoration: BoxDecoration(
                color: isUnlocked ? Color(0xFF00FF88).withValues(alpha: 0.1) : Colors.redAccent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.vertical(top: Radius.circular(9)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(label, style: GoogleFonts.orbitron(color: isUnlocked ? Color(0xFF00FF88) : Colors.redAccent, fontWeight: FontWeight.bold)),
                  Icon(
                    isUnlocked ? Icons.lock_open : Icons.lock, 
                    color: isUnlocked ? Color(0xFF00FF88) : Colors.redAccent, 
                    size: 16
                  )
                ],
              ),
            ),
            
            // Content Body
            Padding(
              padding: EdgeInsets.all(15),
              child: isUnlocked 
                ? _buildContent(Map<String, dynamic>.from(hintData))
                : Column(
                    children: [
                      Icon(Icons.lock_outline, size: 40, color: Colors.white24),
                      SizedBox(height: 10.h),
                      Text("ENCRYPTED DATA", style: GoogleFonts.rajdhani(color: Colors.white54)),
                      SizedBox(height: 15.h),
                      SizedBox(
                        width: double.infinity,
                        height: 40,
                        child: ElevatedButton(
                          onPressed: () => controller.unlockHint(index),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                          ),
                          child: Text("UNLOCK (-100 PTS)", style: GoogleFonts.orbitron(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      )
                    ],
                  ),
            )
          ],
        ),
      );
    });
  }
}