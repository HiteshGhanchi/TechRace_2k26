import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/home_controller.dart';

// Modular Widgets
import '../widgets/map_widget.dart';
import '../widgets/logout_button.dart';
import '../widgets/recenter_button.dart';
import '../widgets/side_bar.dart';
import '../widgets/notification_pill.dart';
import '../widgets/location_meter.dart';
import '../widgets/game_sheet.dart'; 
import '../widgets/current_rank_box.dart'; // IMPORT THIS

class HomeView extends StatelessWidget {
  final HomeController controller = Get.put(HomeController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF050B14), 
      resizeToAvoidBottomInset: false, 
      body: Stack(
        children: [
          // LAYER 1: Map
          MapWidget(),

          // LAYER 2: HUD Controls
          LogoutButton(),
          RecenterButton(),

          // LAYER 3: Menus & Meter
          SideBar(),
          LocationMeter(),
          // CurrentRankBox(), // ADDED HERE (Right side, above sheet)

          // LAYER 4: Notifications
          NotificationPill(),

          // LAYER 5: Game Sheet (Bottom Slide Up)
          GameSheet(), 
        ],
      ),
    );
  }
}