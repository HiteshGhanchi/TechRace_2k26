import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../controllers/home_controller.dart';

class LocationMeter extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();
  final double maxDistance = 500.0; // Meter max range

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 14.w, // Aligned with Left Buttons
      top: 150.h, // Below Recenter button (which is at ~100)
      bottom: 250.h, // Stop above bottom area
      child: Center(
        child: Container(
          width: 16.w,
          height: 200.h, // Fixed height
          decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: Colors.white24, width: 1),
          ),
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              // 1. The Fill Bar
              Obx(() {
                if (controller.isMeterOff.value) {
                  // SABOTAGE MODE
                  return Container(
                    width: 12.w,
                    height: 200.h,
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.8), // Warning Color
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  );
                }

                // NORMAL MODE
                double dist = controller.distanceToClue.value;
                if (dist > maxDistance) dist = maxDistance; // Cap at 500m
                
                // Calculate Fill Height (Inverted: Closer = Higher)
                // If dist = 0, fill = 1.0. If dist = 500, fill = 0.0
                double fillPercent = 1.0 - (dist / maxDistance);
                if (fillPercent < 0) fillPercent = 0;

                return AnimatedContainer(
                  duration: Duration(milliseconds: 500),
                  width: 12.w,
                  height: 196.h * fillPercent, // 196 is (200 - 4 padding)
                  margin: EdgeInsets.only(bottom: 2.h),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8.r),
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.blue,       // Far (Cold)
                        Colors.purple,     // Medium
                        Colors.redAccent,  // Close (Hot)
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.redAccent.withValues(alpha: fillPercent * 0.5),
                        blurRadius: 10,
                      )
                    ]
                  ),
                );
              }),

              // 2. Grid Lines (Tech Look)
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(10, (index) => Container(
                  height: 1,
                  width: 10.w,
                  color: Colors.black26,
                )),
              )
            ],
          ),
        ),
      ),
    );
  }
}