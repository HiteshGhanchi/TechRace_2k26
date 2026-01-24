import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'core/config/app_config.dart';

// let's try to read the code for a newbie guys

class TechRaceApp extends StatelessWidget {
  final Widget home; // I have made a variable of type Widget called home, which is immutable after being set in constructor or even declared once.

  const TechRaceApp({super.key, required this.home}); // constructor to initialize the home variable
  // super.key is used to pass the key to the parent class StatelessWidget, which does not require a key but it's a good practice to include it for widget identification.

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