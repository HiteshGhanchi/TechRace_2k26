import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../controllers/home_controller.dart';

class RecenterButton extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 10.h,
      left: 14.w,
      child: Obx(() => InkWell(
        onTap: () => controller.recenterMap(),
        child: Container(
          width: 40.w,
          height: 40.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            // Active = Grey, Inactive = BlueGrey
            color: controller.isFollowingUser.value
                ? Colors.grey.withValues(alpha: 0.5) 
                : Colors.blueGrey.withValues(alpha: 0.5), 
            border: Border.all(color: Colors.white24, width: 1),
          ),
          child: Icon(
            Icons.my_location_rounded,
            // Active = Red, Inactive = Blue
            color: controller.isFollowingUser.value 
                ? Colors.redAccent 
                : Colors.blueAccent, 
            size: 24.sp,
          ),
        ),
      )),
    );
  }
}