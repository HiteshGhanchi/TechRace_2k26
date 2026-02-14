import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:circular_countdown_timer/circular_countdown_timer.dart';
import '../../../core/services/storage_service.dart';
import '../controllers/waiting_controller.dart';
import '../widgets/connect_four_game.dart';

class BrandColors {
  static final pColor = Color(0xff2e92da);
  static final darkBg = Color(0xff121827);
  static final white = Colors.white;
}

class WaitingView extends StatefulWidget {
  @override
  _WaitingViewState createState() => _WaitingViewState();
}

class _WaitingViewState extends State<WaitingView> {
  final WaitingController controller = Get.put(WaitingController());
  bool showGame = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BrandColors.darkBg,
      body: Stack(
        children: [
          Obx(() {
            String state = controller.currentState.value;

            // 1. REGISTRATION STATE (Your Exact Design)
            if (state == "WaitingForReg") {
              return _buildRegistrationView();
            } 
            
            // 2. WAITING FOR START (Dark/Neon + Game)
            else if (state == "WaitingForGameStart") {
              return _buildGameStartView();
            } 
            
            // 3. BANNED STATE (Dark/Red)
            else if (state == "Banned") {
              return _buildBannedView();
            } 
            
            // 4. GAME OVER STATE (Dark/Gold)
            else if (state == "GameOver") {
              return _buildGameOverView();
            }
            
            // Fallback
            return _buildRegistrationView();
          }),
          if (showGame)
            Positioned.fill(
              child: ConnectFourGame(onClose: () => setState(() => showGame = false)),
            ),
        ],
      ),
    );
  }

  // =========================================================
  // PAGE 1: REGISTRATION (Exact Blue Header + White Box)
  // =========================================================
  Widget _buildRegistrationView() {
    String teamId = StorageService.to.getTeamId();
    return Stack(
      children: [
        // --- HEADER ---
        Column(
          children: [
            Container(
              height: ScreenUtil().screenHeight * 0.35,
              width: double.infinity,
              decoration: BoxDecoration(
                color: BrandColors.pColor,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
                boxShadow: [
                  BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 5))
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset("assets/images/logo.png", width: 250.w)
                      .animate().scale(duration: 600.ms, curve: Curves.easeOutBack),
                  SizedBox(height: 10.h),
                  Text(
                    "WAITING ZONE",
                    style: GoogleFonts.orbitron(
                      color: Colors.white,
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ).animate().fadeIn(duration: 800.ms),
                ],
              ),
            ),
          ],
        ),

        // --- CONTENT ---
        Align(
          alignment: Alignment.center,
          child: Padding(
            padding: EdgeInsets.only(top: 80.h), 
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // QR CARD
                Container(
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 15)],
                  ),
                  child: Column(
                    children: [
                      QrImageView(
                        data: teamId,
                        version: QrVersions.auto,
                        size: 200.w,
                        backgroundColor: Colors.white,
                      ),
                      SizedBox(height: 10.h),
                      Text("TEAM ID", style: GoogleFonts.rajdhani(color: Colors.grey, fontWeight: FontWeight.bold)),
                      Text(teamId, style: GoogleFonts.orbitron(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 24.sp)),
                    ],
                  ),
                ).animate().slideY(begin: 0.2, end: 0, duration: 600.ms),

                SizedBox(height: 40.h),

                // TEXT
                Text(
                  controller.statusTitle.value,
                  style: GoogleFonts.orbitron(color: Colors.white, fontSize: 20.sp, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 10.h),
                Text(
                  controller.statusMessage.value,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.rajdhani(color: Colors.white70, fontSize: 14.sp),
                ),
              ],
            ),
          ),
        ),
        
        // LOGOUT
        _buildLogoutButton(),
      ],
    );
  }

  // =========================================================
  // PAGE 2: WAITING FOR START (Dark/Neon + Game Button)
  // =========================================================
  Widget _buildGameStartView() {
  return Stack(
    children: [
      // Plain Dark Background (no gradients, no neon)
      Container(color: BrandColors.darkBg),

      Align(
        alignment: Alignment.center,
        child: Padding(
          padding: EdgeInsets.only(top: 10.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Logo (same feel as Registration)
              Image.asset(
                "assets/images/logo.png",
                width: 250.w,
              ).animate().fadeIn(duration: 600.ms),

              SizedBox(height: 60.h),

              // Title Text
              Text(
                "The GAME will start in",
                style: GoogleFonts.orbitron(
                  color: Colors.white,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),

              SizedBox(height: 25.h),

              // Countdown Timer (Clean & Balanced)
              Obx(() => CircularCountDownTimer( // Wrap in Obx to listen to changes
                duration: controller.duration.value, // Access .value
                initialDuration: 0,
                controller: controller.timerController,
                width: 220.w,
                height: 220.w,
                ringColor: Colors.white24,
                fillColor: BrandColors.pColor,
                backgroundColor: BrandColors.darkBg,
                strokeWidth: 17,
                strokeCap: StrokeCap.round,
                textStyle: GoogleFonts.orbitron(
                  fontSize: 26.sp,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                textFormat: CountdownTextFormat.HH_MM_SS,
                isReverse: true,
                isReverseAnimation: true,
                autoStart: false,
                onComplete: () {
                  controller.onTimerComplete();
                },
              )).animate().scale(duration: 500.ms),
              

              SizedBox(height: 30.h),

              Obx(() => Text(
                controller.isTimerFinished.value 
                    ? "AWAITING LAUNCH SIGNAL..." // Text when 00:00
                    : "Hey, bored? Play something fun!", // Text while counting
                style: GoogleFonts.rajdhani(
                  color: controller.isTimerFinished.value ? Colors.amber : Colors.white70,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
                textAlign: TextAlign.center,
              )),

              // Fun Line
              Text(
                "Hey, bored? Play something fun!",
                style: GoogleFonts.rajdhani(
                  color: Colors.white70,
                  fontSize: 15.sp,
                ),
              ),

              SizedBox(height: 20.h),

              // Game Button
              ElevatedButton.icon(
                onPressed: () => setState(() => showGame = true),
                icon: Icon(Icons.grid_on, color: Colors.white),
                label: Text(
                  "PLAY CONNECT 4",
                  style: GoogleFonts.orbitron(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: BrandColors.pColor,
                  padding: EdgeInsets.symmetric(horizontal: 30, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 8,
                ),
              ),
            ],
          ),
        ),
      ),

      _buildLogoutButton(),
    ],
  );
}

  // =========================================================
  // PAGE 3: BANNED (Dark/Red)
  // =========================================================
  Widget _buildBannedView() {
    return Stack(
      children: [
        Container(color: Colors.black), // Pitch black
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.block, color: Colors.red, size: 100.w)
                  .animate(onPlay: (c) => c.repeat(reverse: true)).scale(begin: Offset(1,1), end: Offset(1.2, 1.2)),
              SizedBox(height: 30.h),
              Text(
                "ACCESS DENIED",
                style: GoogleFonts.orbitron(color: Colors.red, fontSize: 28.sp, fontWeight: FontWeight.bold, letterSpacing: 2),
              ),
              SizedBox(height: 20.h),
              Text(
                "YOUR TEAM HAS BEEN DISQUALIFIED.",
                style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 16.sp),
              ),
            ],
          ),
        ),
        _buildLogoutButton(),
      ],
    );
  }

  // =========================================================
  // PAGE 4: GAME OVER (Dark/Gold)
  // =========================================================
  Widget _buildGameOverView() {
    return Stack(
      children: [
        Container(color: BrandColors.darkBg),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.emoji_events, color: Colors.amber, size: 80.w)
                  .animate().fadeIn(duration: 1000.ms).moveY(begin: 20, end: 0),
              SizedBox(height: 20.h),
              Text(
                "GAME OVER",
                style: GoogleFonts.orbitron(color: Colors.white, fontSize: 32.sp, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 10.h),
              Text(
                "THANKS FOR PLAYING",
                style: GoogleFonts.rajdhani(color: BrandColors.pColor, fontSize: 18.sp, letterSpacing: 4),
              ),
            ],
          ),
        ),
        _buildLogoutButton(),
      ],
    );
  }

  // --- Helper: Logout Button ---
  Widget _buildLogoutButton() {
    return Positioned(
      top: 40.h,
      right: 15.w,
      child: CircleAvatar(
        backgroundColor: Colors.black26,
        child: IconButton(
          icon: Icon(Icons.logout, color: Colors.white, size: 20),
          onPressed: () => controller.logout(),
        ),
      ),
    );
  }
}
