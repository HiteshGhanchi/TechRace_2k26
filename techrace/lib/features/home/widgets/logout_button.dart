import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../controllers/home_controller.dart';

class LogoutButton extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 10.h, 
      right: 14.w,
      child: CircleAvatar(
        radius: 20.r,
        backgroundColor: Colors.black26, // Matches Waiting Zone
        child: IconButton(
          icon: Icon(Icons.logout, color: Colors.white, size: 20.sp),
          onPressed: () => controller.logout(),
        ),
      ),
    );
  }
}