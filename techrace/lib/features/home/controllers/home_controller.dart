import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart'; // Ensure this is in pubspec.yaml

// Services
import '../../../core/services/storage_service.dart';
import '../../../core/services/location_handler.dart';

// Views
import '../../auth/views/login_view.dart';
import '../views/leaderboard_view.dart';
import '../views/timers_view.dart';
import '../views/power_up_view.dart';
import '../views/team_selection_view.dart';
import '../views/contact_view.dart'; 
import '../views/qr_view.dart';

class HomeController extends GetxController {
  
  // =========================================================
  // SECTION 1: GLOBAL / SHARED CONFIG
  // =========================================================
  
  final Color brandBlue = Color(0xff2e92da);
  final Color markerGreen = Color(0xff00ff88);
  
  var myLocation = LatLng(19.0760, 72.8777).obs; 

  @override
  void onInit() {
    super.onInit();
    _startTracking(); 
    
    // Test Loop for Meter
    bool goingUp = true;
    Timer.periodic(Duration(milliseconds: 50), (timer) {
      if (goingUp) {
        distanceToClue.value -= 5; 
        if (distanceToClue.value <= 0) goingUp = false;
      } else {
        distanceToClue.value += 5; 
        if (distanceToClue.value >= 500) goingUp = true;
      }
    });

    Future.delayed(Duration(seconds: 3), () => triggerFakeFreeze());
  }


  // =========================================================
  // SECTION 2: MAP LOGIC
  // =========================================================

  final MapController mapController = MapController();
  var routeDestination = Rxn<LatLng>(); 
  var markers = <Marker>[].obs;
  var polylines = <Polyline>[].obs;

  final List<Map<String, dynamic>> fakeCompletedClues = [
    {"id": 1, "lat": 19.0760, "lng": 72.8777, "name": "Clue #1"},
    {"id": 2, "lat": 19.0213, "lng": 72.8180, "name": "Clue #2"},
    {"id": 3, "lat": 18.9220, "lng": 72.8347, "name": "Clue #3"}, 
  ];

  void onMapTap(TapPosition tapPos, LatLng point) {
    isFollowingUser.value = false; 
    Get.dialog(Dialog(
      backgroundColor: Color(0xFF121827).withValues(alpha: 0.95),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: brandBlue, width: 2)),
      child: Padding(padding: EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text("ESTABLISH LINK?", style: GoogleFonts.orbitron(color: brandBlue, fontWeight: FontWeight.bold, fontSize: 18)),
        SizedBox(height: 20),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          TextButton(onPressed: () => Get.back(), child: Text("ABORT", style: TextStyle(color: Colors.grey))),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: brandBlue), onPressed: () {
            Get.back();
            _executeNavigation(point);
          }, child: Text("ENGAGE", style: GoogleFonts.orbitron(color: Colors.white)))
        ])
      ]))
    ));
  }

  void _executeNavigation(LatLng point) async {
    routeDestination.value = point;
    _refreshMarkers();
    await _fetchRealRoute(myLocation.value, point);
    isFollowingUser.value = true;
    mapController.move(myLocation.value, 18.0); 
  }

  void _refreshMarkers() {
    List<Marker> newMarkers = [];
    for (var clue in fakeCompletedClues) {
      newMarkers.add(Marker(point: LatLng(clue['lat'], clue['lng']), width: 30, height: 30, child: Icon(Icons.location_on, color: markerGreen, size: 30)));
    }
    newMarkers.add(Marker(point: myLocation.value, width: 50, height: 50, child: Icon(Icons.navigation, color: brandBlue, size: 40)));
    if (routeDestination.value != null) {
      newMarkers.add(Marker(point: routeDestination.value!, width: 40, height: 40, child: Icon(Icons.location_on, color: Colors.redAccent, size: 40)));
    }
    markers.value = newMarkers;
  }

  Future<void> _fetchRealRoute(LatLng start, LatLng end) async {
    polylines.value = [Polyline(points: [start, end], color: Colors.white24, strokeWidth: 2, pattern: StrokePattern.dotted())];
    try {
      final url = Uri.parse('https://router.project-osrm.org/route/v1/driving/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?overview=full&geometries=geojson');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List coordinates = data['routes'][0]['geometry']['coordinates'];
        List<LatLng> routePoints = coordinates.map((coord) => LatLng(coord[1], coord[0])).toList();
        polylines.value = [Polyline(points: routePoints, strokeWidth: 5.0, color: brandBlue)];
      }
    } catch (e) { 
      // print("Route Error: $e"); 
    }
  }


  // =========================================================
  // SECTION 3: RECENTER LOGIC
  // =========================================================

  var isFollowingUser = true.obs; 

  void recenterMap() {
    isFollowingUser.value = true; 
    mapController.move(myLocation.value, 18.0); 
    mapController.rotate(0); 
  }


  // =========================================================
  // SECTION 4: METER LOGIC
  // =========================================================

  var distanceToClue = 250.0.obs; 
  var isMeterOff = false.obs; 

  void _updateDistance() {
    if (routeDestination.value == null) {
      distanceToClue.value = 9999.0;
      return;
    }
    double dist = Geolocator.distanceBetween(
      myLocation.value.latitude, myLocation.value.longitude, 
      routeDestination.value!.latitude, routeDestination.value!.longitude
    );
    distanceToClue.value = dist;
  }


  // =========================================================
  // SECTION 5: NOTIFICATION LOGIC
  // =========================================================

  var notificationText = "".obs;
  var isFrozen = false.obs;
  var freezeDuration = 60.obs;

  // --- NEW TIMER VARIABLES ---
  var isInvisible = false.obs;
  var invisibilityDuration = 300.obs; // 5 mins

  var hint1UnlockTime = 600.obs;  // 10 mins
  var hint2UnlockTime = 1200.obs; // 20 mins

  void triggerFakeFreeze() {
    isFrozen.value = true;
    notificationText.value = "YOU ARE FROZEN!";
    freezeDuration.value = 60;
    
    // DEMO: Also turn on invisibility for fun
    isInvisible.value = true;
  }

  void unfreeze() {
    isFrozen.value = false;
    notificationText.value = "System Restored.";
    Future.delayed(Duration(seconds: 2), () => notificationText.value = "");
  }

  void reverseFreeze() {
    unfreeze();
  }


  // =========================================================
  // SECTION 6: LOGOUT LOGIC
  // =========================================================

  Future<void> logout() async {
    Get.dialog(Center(child: CircularProgressIndicator(color: brandBlue)), barrierDismissible: false);
    double lat = 0.0, lng = 0.0;
    try {
      Position? pos = await LocationHandler.getCurrentPosition();
      if(pos != null) { lat = pos.latitude; lng = pos.longitude; }
    } catch (e) { print("GPS Error during logout: $e"); }

    try {
      String baseUrl = StorageService.to.getBaseUrl();
      String tid = StorageService.to.getTeamId();
      await http.post(
        Uri.parse('$baseUrl/logout'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({ "tid": tid, "curr_lat": lat, "curr_lng": lng }),
      );
    } catch (e) { print("Logout API Error: $e"); }

    Get.back();
    StorageService.to.clearSession();
    Get.offAll(() => LoginView());
  }


  // =========================================================
  // SECTION 7: SIDEBAR LOGIC
  // =========================================================

  var currentRank = 4.obs; 
  var points = 1500.obs; // NEW: Team Points

  // FAKE LEADERBOARD DATA (Reusing for Team Selection)
  var leaderboardData = [
    {"id": "t1", "name": "Cyber Ninjas", "score": "5/8"},
    {"id": "t2", "name": "Code Breakers", "score": "5/8"},
    {"id": "t3", "name": "Night City Runners", "score": "4/8"},
    {"id": "me", "name": "Alpha Team (You)", "score": "3/8"}, 
    {"id": "t5", "name": "Netrunners", "score": "3/8"},
    {"id": "t6", "name": "Glitch Mob", "score": "2/8"},
    {"id": "t7", "name": "Binary Bandits", "score": "1/8"},
  ].obs;

  // POWER UP DATA
  final List<Map<String, dynamic>> powerUps = [
    {"id": "p1", "name": "FREEZE", "cost": 300, "desc": "Stop a team for 2 mins", "color": Colors.cyanAccent},
    {"id": "p2", "name": "INVISIBLE", "cost": 500, "desc": "Hide from map for 5 mins", "color": Colors.purpleAccent},
    {"id": "p3", "name": "METER JAM", "cost": 200, "desc": "Disable a team's meter", "color": Colors.orangeAccent},
    {"id": "p4", "name": "FAKE HINT", "cost": 400, "desc": "Send a confusing hint", "color": Colors.redAccent},
  ];

  void showLeaderboard() {
     Get.to(() => LeaderboardView(), transition: Transition.downToUp);
  }

  void showPowerUps() {
    Get.to(() => PowerUpView(), transition: Transition.downToUp);
  }

  // LOGIC: Select Power -> Open Team Selector
  void selectPowerUp(Map<String, dynamic> power) {
    if (points.value < power['cost']) {
      Get.snackbar("Insufficient Funds", "You need ${power['cost']} points!", backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }
    // Open Team Selection, passing the selected power
    Get.to(() => TeamSelectionView(power: power), transition: Transition.rightToLeft);
  }

  // LOGIC: Execute Attack
  void executePowerUp(Map<String, dynamic> power, Map<String, dynamic> targetTeam) async {
    // 1. Deduct Points (Fake)
    points.value -= (power['cost'] as int);
    
    // 2. API Call (Stub)
    // await Api.attack(power['id'], targetTeam['id']);

    // 3. Success Feedback
    Get.back(); // Close Team Selector
    Get.back(); // Close PowerUp Store
    Get.snackbar(
      "SYSTEM OVERRIDE", 
      "Deployed ${power['name']} on ${targetTeam['name']}!", 
      backgroundColor: power['color'], 
      colorText: Colors.black,
      duration: Duration(seconds: 3)
    );
  }
  
  void showDurations() {
    // Open the Timers View
    Get.to(
      () => TimersView(), 
      transition: Transition.downToUp,
      duration: Duration(milliseconds: 400),
      fullscreenDialog: true
    );
  }

  // --- SHOW CONTACT (Updated) ---
  void showContact() {
    // Using simple instantiation to avoid GetX generic issues
    Get.to(
      () => ContactView(), 
      transition: Transition.downToUp,
      duration: Duration(milliseconds: 400),
      fullscreenDialog: true
    );
  }

  // --- PHONE CALL LOGIC ---
  Future<void> makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber.replaceAll(' ', ''),
    );
    try {
      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
      } else {
        Get.snackbar("Error", "Cannot launch dialer", backgroundColor: Colors.redAccent, colorText: Colors.white);
      }
    } catch (e) {
      print("Call Error: $e");
    }
  }

  Future<void> launchWebUrl(String url) async {
    final Uri uri = Uri.parse(url);
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        Get.snackbar("Error", "Could not open link", 
            backgroundColor: Colors.redAccent, colorText: Colors.white);
      }
    } catch (e) {
      print("Link Error: $e");
    }
  }

  void showQrCode() {
    Get.to(
      () => QrView(), 
      transition: Transition.downToUp,
      duration: Duration(milliseconds: 400),
      fullscreenDialog: true
    );
  }


  // =========================================================
  // SECTION 8: LIFECYCLE
  // =========================================================
  
  Future<void> _startTracking() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    Position position = await Geolocator.getCurrentPosition(locationSettings: LocationSettings(accuracy: LocationAccuracy.high));
    myLocation.value = LatLng(position.latitude, position.longitude);
    _refreshMarkers();
    recenterMap(); 

    Geolocator.getPositionStream(locationSettings: LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5)).listen((pos) {
      myLocation.value = LatLng(pos.latitude, pos.longitude);
      // _updateDistance(); // Disabled for Test Mode
      _refreshMarkers();
      
      if (isFollowingUser.value) {
        mapController.move(myLocation.value, 18.0);
      }
    });
  }

  // =========================================================
  // SECTION 9: GAME SHEET / CLUE LOGIC
  // =========================================================
  
  var currentClueNo = "1".obs;
  
  // Data Structure: { "type": "text"|"image"|"audio", "content": "..." }
  var activeClue = {
    "type": "text", 
    "content": "Head to the structure that never sleeps. Look for the golden arches."
  }.obs;

  var hint1 = <String, dynamic>{
    "type": "image", 
    "content": "https://via.placeholder.com/300/000000/FFFFFF/?text=HINT+IMAGE",
    "unlocked": false
  }.obs;

  var hint2 = <String, dynamic>{
    "type": "audio", 
    "content": "audio_url_here.mp3",
    "unlocked": false
  }.obs;

  void unlockHint(int hintNumber) {
    if (hintNumber == 1) {
      var newData = Map<String, dynamic>.from(hint1);
      newData['unlocked'] = true;
      hint1.value = newData;
      Get.snackbar("Hint Unlocked", "Hint 1 is now visible", backgroundColor: Colors.green, colorText: Colors.white);
    } else {
      var newData = Map<String, dynamic>.from(hint2);
      newData['unlocked'] = true;
      hint2.value = newData;
      Get.snackbar("Hint Unlocked", "Hint 2 is now visible", backgroundColor: Colors.green, colorText: Colors.white);
    }
  }
}