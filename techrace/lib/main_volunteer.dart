import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:get/get.dart';
import 'core/config/app_config.dart';
import 'core/services/storage_service.dart';
import 'app.dart';
import 'features/volunteer/views/volunteer_login_view.dart'; // Only Admin View
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 1. Config: VOLUNTEER
  AppConfig.init(flavor: AppFlavor.volunteer);

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await Get.putAsync(() => StorageService().init());

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp, 
    DeviceOrientation.portraitDown
  ]);

  // Start directly at Admin Login
  runApp(TechRaceApp(home: VolunteerLoginView()));
}