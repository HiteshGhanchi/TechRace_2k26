import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_map/flutter_map.dart';
import '../controllers/home_controller.dart';

class MapWidget extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return Obx(() => FlutterMap(
      mapController: controller.mapController,
      options: MapOptions(
        initialCenter: controller.myLocation.value, 
        initialZoom: 17.0,
        onTap: controller.onMapTap,
        onPositionChanged: (pos, hasGesture) {
          if (hasGesture) controller.isFollowingUser.value = false;
        },
      ),
      children: [
        // 1. Dark Theme Tiles
        ColorFiltered(
          colorFilter: ColorFilter.matrix([
            0.21, 0.72, 0.07, 0, 0,  
            0.21, 0.72, 0.07, 0, 0,  
            0.21, 0.72, 0.07, 0, 50, 
            0,    0,    0,    1, 0,  
          ]),
          child: TileLayer(
            urlTemplate: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
            subdomains: ['a', 'b', 'c', 'd'],
            userAgentPackageName: 'com.techrace.app',
          ),
        ),

        // 2. Route
        PolylineLayer(polylines: controller.polylines.value),

        // 3. Markers
        MarkerLayer(markers: controller.markers.value),
      ],
    ));
  }
}