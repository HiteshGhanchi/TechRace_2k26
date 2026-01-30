import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:get/get.dart';
import 'core/config/app_config.dart';
import 'core/services/storage_service.dart';
import 'app.dart';
import 'features/splash/splash_view.dart'; 
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  AppConfig.init(flavor: AppFlavor.participant);

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await Get.putAsync(() => StorageService().init());

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp, 
    DeviceOrientation.portraitDown
  ]);

  runApp(TechRaceApp(home: SplashView()));
}