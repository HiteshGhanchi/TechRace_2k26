import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../home/controllers/home_controller.dart';

class VictoryView extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF050B14),
      body: Stack(
        children: [
          // Background Glow
          Center(
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF2E92DA).withOpacity(0.2),
                boxShadow: [BoxShadow(color: Color(0xFF2E92DA), blurRadius: 100, spreadRadius: 20)],
              ),
            ),
          ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(begin: Offset(0.8, 0.8), end: Offset(1.2, 1.2), duration: 2000.ms, curve: Curves.easeInOut),

          // Content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD700), size: 80)
                    .animate().scale(duration: 600.ms, curve: Curves.elasticOut),
                
                SizedBox(height: 20),
                
                Text(
                  "MISSION ACCOMPLISHED",
                  style: GoogleFonts.orbitron(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ).animate().fadeIn().slideY(begin: 0.5, end: 0),

                SizedBox(height: 10),

                Text(
                  "You have conquered the TechRace!",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.rajdhani(color: Colors.white70, fontSize: 16),
                ),

                SizedBox(height: 40),

                // Final Score Card
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Color(0xFF2E92DA).withOpacity(0.5)),
                  ),
                  child: Column(
                    children: [
                      Text("FINAL SCORE", style: GoogleFonts.rajdhani(color: Color(0xFF2E92DA), fontWeight: FontWeight.bold)),
                      Obx(() => Text(
                        "${controller.points.value} PTS",
                        style: GoogleFonts.orbitron(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                      )),
                    ],
                  ),
                ).animate().fadeIn(delay: 500.ms),

                SizedBox(height: 50),

                ElevatedButton.icon(
                  onPressed: () => controller.showLeaderboard(),
                  icon: Icon(Icons.leaderboard, color: Colors.white),
                  label: Text("LEADERBOARD", style: GoogleFonts.orbitron(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent.withValues(alpha: 0.8),
                    padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  ),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}