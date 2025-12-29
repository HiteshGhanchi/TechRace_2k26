import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'core/config/app_config.dart';

class TechRaceApp extends StatelessWidget {
  // Pass the starting screen dynamically (Splash for Users, Login for Admins)
  final Widget home;

  const TechRaceApp({super.key, required this.home});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(360, 690),
      builder: (_, child) {
        return GetMaterialApp(
          title: AppConfig.to.appTitle,
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            scaffoldBackgroundColor: const Color(0xFF121827),
            primaryColor: const Color(0xFF66fcf1),
            useMaterial3: true,
          ),
          // Dynamic Entry Point
          home: home, 
        );
      },
    );
  }
}