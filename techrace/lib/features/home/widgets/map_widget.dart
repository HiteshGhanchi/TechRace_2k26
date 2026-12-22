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
        minZoom: 8.0,  // Maharashtra state level - prevent excessive zoom out
        maxZoom: 20.0, // Maximum zoom in
        interactionOptions: InteractionOptions(
          flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag | InteractiveFlag.doubleTapZoom,
          enableMultiFingerGestureRace: false,
          pinchZoomThreshold: 20.0, // Reduce sensitivity
        ),
        onTap: controller.onMapTap,
        onPositionChanged: (pos, hasGesture) {
          if (hasGesture) controller.isFollowingUser.value = false;
        },
      ),
      children: [
        // 1. Dark Theme Tiles
        ColorFiltered(
          // OpenStreetMap tiles are light; invert + tint them to match the dark theme.
          colorFilter: ColorFilter.matrix([
            -0.17, -0.57, -0.06, 0, 215,
            -0.17, -0.57, -0.06, 0, 220,
            -0.17, -0.57, -0.06, 0, 240,
            0,     0,     0,     1, 0,
          ]),
          child: TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            maxNativeZoom: 19,
            userAgentPackageName: 'com.techrace.app',
          ),
        ),

        // 2. Route
        PolylineLayer(polylines: controller.polylines.value),

        // 3. Markers
        MarkerLayer(markers: controller.markers.value),

        // 4. Zoom Controls
        Positioned(
          right: 16,
          bottom: 80,
          child: Column(
            children: [
              FloatingActionButton(
                heroTag: 'zoom_in',
                mini: true,
                backgroundColor: Colors.black.withOpacity(0.7),
                onPressed: () {
                  final currentZoom = controller.mapController.camera.zoom;
                  if (currentZoom < 20.0) {
                    controller.mapController.move(
                      controller.mapController.camera.center,
                      currentZoom + 1,
                    );
                  }
                },
                child: Icon(Icons.add, color: Colors.white, size: 20),
              ),
              SizedBox(height: 8),
              FloatingActionButton(
                heroTag: 'zoom_out',
                mini: true,
                backgroundColor: Colors.black.withOpacity(0.7),
                onPressed: () {
                  final currentZoom = controller.mapController.camera.zoom;
                  if (currentZoom > 8.0) {
                    controller.mapController.move(
                      controller.mapController.camera.center,
                      currentZoom - 1,
                    );
                  }
                },
                child: Icon(Icons.remove, color: Colors.white, size: 20),
              ),
            ],
          ),
        ),
      ],
    ));
  }
}