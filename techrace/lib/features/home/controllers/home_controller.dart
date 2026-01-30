import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_database/firebase_database.dart'; 
import 'package:url_launcher/url_launcher.dart';

import '../../../core/services/storage_service.dart';
import '../../../core/services/location_handler.dart';

import '../../auth/views/login_view.dart';
import '../views/leaderboard_view.dart';
import '../views/timers_view.dart';
import '../views/power_up_view.dart';
import '../views/team_selection_view.dart';
import '../views/contact_view.dart'; 
import '../views/qr_view.dart';

class HomeController extends GetxController {
  
  final Color brandBlue = Color(0xff2e92da);
  
  // --- STATE OBSERVABLES ---
  var points = 0.obs;            
  var currentRank = 0.obs;       
  var currentClueNo = 1.obs;     
  
  // Timestamp when the CURRENT clue was started (for hint timer)
  var prevClueSolvedTime = "".obs; 
  
  var leaderboardData = <Map<String, dynamic>>[].obs; 
  
  // --- STATUS EFFECTS & DURATIONS ---
  var isFrozen = false.obs;
  var freezeDuration = 0.obs; // Seconds left for freeze

  var isInvisible = false.obs;
  var invisibilityDuration = 0.obs; // Seconds left for invisibility

  var isMeterOff = false.obs;
  var notificationText = "".obs;

  // --- HINT TIMERS & PRICES ---
  // Stores SECONDS remaining until unlock (used by TimersView)
  var hint1UnlockTime = 0.obs; 
  var hint2UnlockTime = 0.obs;

  var hint1Price = 100.obs;
  var hint2Price = 100.obs;
  var isHint1Locked = true.obs;
  var isHint2Locked = true.obs;

  var hint1TimerText = "Calculating...".obs; 
  var hint2TimerText = "Calculating...".obs;

  // --- POWER UPS LIST ---
  final List<Map<String, dynamic>> powerUps = [
    {"id": "p1", "name": "FREEZE", "cost": 300, "desc": "Stop a team for 7.5 mins", "color": Colors.cyanAccent},
    {"id": "p2", "name": "INVISIBLE", "cost": 500, "desc": "Hide from map for 5 mins", "color": Colors.purpleAccent},
    {"id": "p3", "name": "METER JAM", "cost": 200, "desc": "Disable a team's meter", "color": Colors.orangeAccent},
    {"id": "p4", "name": "FAKE HINT", "cost": 400, "desc": "Send a confusing hint", "color": Colors.redAccent},
  ];

  // --- CLUE CONTENT ---
  var activeClue = {"type": "text", "content": "Loading..."}.obs;
  
  var hint1 = <String, dynamic>{
    "unlocked": false, "content": "Locked", "type": "text"
  }.obs;
  var hint2 = <String, dynamic>{
    "unlocked": false, "content": "Locked", "type": "text"
  }.obs;

  String get tid => StorageService.to.getTeamId();
  DatabaseReference get _teamRef => FirebaseDatabase.instance.ref("teams/$tid");
  DatabaseReference get _allTeamsRef => FirebaseDatabase.instance.ref("teams");
  
  StreamSubscription? _userSub;
  StreamSubscription? _leaderboardSub;

  Timer? _meterTimer;
  Timer? _localTimer; 
  Duration _currentPollingInterval = Duration(seconds: 10);

  // GPS & Map
  var myLocation = LatLng(19.0760, 72.8777).obs; 
  var distanceToClue = 9999.0.obs; 
  final MapController mapController = MapController();
  var markers = <Marker>[].obs;
  var polylines = <Polyline>[].obs;
  var isFollowingUser = true.obs; 
  var manualDestination = Rxn<LatLng>(); 

  @override
  void onInit() {
    super.onInit();
    _startUserDataListener();
    _startLeaderboardListener(); 
    _startTracking(); 
    
    // Timer for Meter (Every 4s)
    _startMeterTimer(_currentPollingInterval);
    
    // Timer for UI Countdowns (Every 1s)
    _localTimer = Timer.periodic(Duration(seconds: 1), (_) => _updateLocalTimers());
  } 

  @override
  void onClose() {
    _userSub?.cancel();
    _leaderboardSub?.cancel();
    _meterTimer?.cancel();
    _localTimer?.cancel();
    super.onClose();
  }

  void _startMeterTimer(Duration interval) {
    _meterTimer?.cancel();
    _meterTimer = Timer.periodic(interval, (_) => _pollMeterReading());
  }


  void _adjustPollingRate(double distanceInMeters) {
    Duration newInterval;

    if (distanceInMeters > 2000) {
      newInterval = Duration(seconds: 30); // > 2km: Check every 30s
    } else if (distanceInMeters > 500) {
      newInterval = Duration(seconds: 10); // > 500m: Check every 10s
    } else {
      newInterval = Duration(seconds: 4);  // < 500m: Check every 4s (Fast)
    }

    // Only restart if interval changes to avoid jitter
    if (newInterval != _currentPollingInterval) {
      print("🔄 Adjusting Meter Speed: Every ${newInterval.inSeconds}s (Dist: ${distanceInMeters.toInt()}m)");
      _currentPollingInterval = newInterval;
      _startMeterTimer(newInterval);
    }
  }


  // =========================================================
  // 1. USER DATA LISTENER (My Balance, My State)
  // =========================================================
  void _startUserDataListener() {
    _userSub = _teamRef.onValue.listen((event) {
      if (!event.snapshot.exists) return;

      final data = event.snapshot.value as Map<dynamic, dynamic>;

      points.value = int.tryParse(data['balance'].toString()) ?? 0;
      isMeterOff.value = data['is_meter_off'] == true;
      
      prevClueSolvedTime.value = data['prev_clue_solved_timestamp'] ?? "";

      // --- A. FREEZE LOGIC ---
      if (data['freezed_on'] != null && data['freezed_on'].toString().isNotEmpty) {
        DateTime start = DateTime.parse(data['freezed_on']);
        DateTime end = start.add(Duration(seconds: 450)); // 7.5 mins
        if (DateTime.now().isBefore(end)) {
           isFrozen.value = true;
           freezeDuration.value = end.difference(DateTime.now()).inSeconds;
           notificationText.value = "SYSTEM FROZEN BY ENEMY";
        } else {
           isFrozen.value = false;
           notificationText.value = "";
        }
      } else {
        isFrozen.value = false;
      }

      // --- B. INVISIBILITY LOGIC ---
      if (data['invisible_on'] != null && data['invisible_on'].toString().isNotEmpty) {
        DateTime start = DateTime.parse(data['invisible_on']);
        DateTime end = start.add(Duration(minutes: 5)); // 5 mins
        if (DateTime.now().isBefore(end)) {
           isInvisible.value = true;
           invisibilityDuration.value = end.difference(DateTime.now()).inSeconds;
        } else {
           isInvisible.value = false;
        }
      } else {
        isInvisible.value = false;
      }

      // --- C. CLUE & HINTS ---
      int newClueNo = int.tryParse(data['current_clue_no'].toString()) ?? 1;
      
      // ✅ FIX: Fetch active clue if number changed OR if it's currently stuck on "Loading..."
      // This ensures the clue loads on app restart/reload.
      if (newClueNo != currentClueNo.value || activeClue.value['content'] == "Loading...") {
        currentClueNo.value = newClueNo;
        fetchActiveClue(); 
      }

      bool h1Unlocked = data['hint_1'].toString() != "-999";
      bool h2Unlocked = data['hint_2'].toString() != "-999";
      
      // Update UI if locked/unlocked changed externally
      if (hint1['unlocked'] != h1Unlocked) {
        hint1.value = {"unlocked": h1Unlocked, "content": h1Unlocked ? "Tap to refresh" : "Locked", "type": "text"};
        if (h1Unlocked) fetchActiveClue();
      }
      if (hint2['unlocked'] != h2Unlocked) {
        hint2.value = {"unlocked": h2Unlocked, "content": h2Unlocked ? "Tap to refresh" : "Locked", "type": "text"};
        if (h2Unlocked) fetchActiveClue();
      }
      
      // Force update UI timers immediately
      _updateLocalTimers();
    });
  }

  // =========================================================
  // 2. LOCAL TIMERS (Runs every second)
  // =========================================================
  void _updateLocalTimers() {
    if (prevClueSolvedTime.value.isEmpty) return;

    DateTime now = DateTime.now();
    DateTime startTime = DateTime.parse(prevClueSolvedTime.value); 
    int secondsElapsed = now.difference(startTime).inSeconds;

    // --- HINT 1: LOCKED FOR 5 MINS (300s) ---
    int h1Left = 300 - secondsElapsed;
    if (h1Left <= 0) {
      isHint1Locked.value = false;
      hint1TimerText.value = "AVAILABLE";
      hint1UnlockTime.value = 0;
    } else {
      isHint1Locked.value = true;
      hint1TimerText.value = "LOCKED: ${_formatTime(h1Left)}";
      hint1UnlockTime.value = h1Left;
    }

    // --- HINT 2: LOCKED FOR 10 MINS (600s) ---
    int h2Left = 600 - secondsElapsed;
    if (h2Left <= 0) {
      isHint2Locked.value = false;
      hint2TimerText.value = "AVAILABLE";
      hint2UnlockTime.value = 0;
    } else {
      isHint2Locked.value = true;
      hint2TimerText.value = "LOCKED: ${_formatTime(h2Left)}";
      hint2UnlockTime.value = h2Left;
    }
  }

  String _formatTime(int totalSeconds) {
    int m = totalSeconds ~/ 60;
    int s = totalSeconds % 60;
    return "${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
  }

  // =========================================================
  // 3. LEADERBOARD LISTENER 
  // =========================================================
  void _startLeaderboardListener() {
    _leaderboardSub = _allTeamsRef.onValue.listen((event) {
      if (!event.snapshot.exists) return;

      final data = event.snapshot.value as Map<dynamic, dynamic>;
      List<Map<String, dynamic>> tempList = [];

      data.forEach((key, value) {
        tempList.add({
          "id": key,
          "name": value['name'] ?? "Unknown",
          "score": value['balance'] ?? 0, 
          "clues": int.tryParse(value['current_clue_no'].toString()) ?? 0,
          "timestamp": value['prev_clue_solved_timestamp'] ?? "" 
        });
      });

      // --- RACE RANKING LOGIC ---
      tempList.sort((a, b) {
        // 1. Clue No
        int clueA = a['clues'];
        int clueB = b['clues'];
        if (clueA != clueB) return clueB.compareTo(clueA); 

        // 2. Time Reached
        String timeA = a['timestamp'].toString();
        String timeB = b['timestamp'].toString();
        if (timeA.isNotEmpty && timeB.isNotEmpty) {
           int timeCompare = timeA.compareTo(timeB);
           if (timeCompare != 0) return timeCompare;
        } else if (timeA.isNotEmpty) return -1;
        else if (timeB.isNotEmpty) return 1;

        // 3. Balance
        return (b['score'] as int).compareTo(a['score']);
      });
      
      leaderboardData.value = tempList;

      // Calculate MY Rank
      int myIndex = tempList.indexWhere((t) => t['id'] == tid);
      if (myIndex != -1) {
        currentRank.value = myIndex + 1;
      }
    });
  }

  // =========================================================
  // 4. API CALLS 
  // =========================================================

  Future<void> fetchActiveClue() async {
    try {
      String baseUrl = StorageService.to.getBaseUrl();
      String? token = StorageService.to.getToken();
      if (baseUrl.isEmpty || token == null) return;

      var response = await http.get(
        Uri.parse('$baseUrl/game/next-clue'), 
        headers: { "Content-Type": "application/json", "Authorization": "Bearer $token" },
      );

      var body = jsonDecode(response.body);
      print(body);

      if (response.statusCode == 200 && body['status'] == "1") {
        var data = body['data'];
        
        activeClue.value = {
          "type": data['clue_type'] ?? "text",
          "content": data['clue'] ?? "Error loading clue",
        };

        //  FIX: Use the content sent by backend (it will be null if locked)
        if (data['hint1'] != null) {
           hint1.assignAll({ 
             "unlocked": true, 
             "content": data['hint1'], 
             "type": data['hint1_type'] ?? "text" 
           });
        }
        
        if (data['hint2'] != null) {
           hint2.assignAll({ 
             "unlocked": true, 
             "content": data['hint2'], 
             "type": data['hint2_type'] ?? "text" 
           });
        }
      } else {
        activeClue.value = {"type": "text", "content": "Error: ${body['message'] ?? 'Clue not found'}"};
      }
    } catch (e) {
      activeClue.value = {"type": "text", "content": "Connection Error. Retrying..."};
    }
  }

    Future<void> _pollMeterReading() async {
    if (isMeterOff.value || isFrozen.value) return; 
    
    try {
      String baseUrl = StorageService.to.getBaseUrl();
      String? token = StorageService.to.getToken();
      if (myLocation.value.latitude == 0) return;

      var response = await http.post(
        Uri.parse('$baseUrl/game/meter-reading'), 
        headers: { "Content-Type": "application/json", "Authorization": "Bearer $token" },
        body: jsonEncode({
          "curr_lat": myLocation.value.latitude,
          "curr_lng": myLocation.value.longitude
        })
      );

      var body = jsonDecode(response.body);
      if (response.statusCode == 200 && body['status'] == "1") {
        if (body['sabotage'] == true) {
           isMeterOff.value = true;
           polylines.clear(); 
        } else {
           double dist = double.parse(body['distance'].toString());
           distanceToClue.value = dist;
           
           // ✅ TRIGGER OPTIMIZATION
           _adjustPollingRate(dist);
        }
      }
    } catch (e) {
      print("❌ Meter Polling Error: $e");
     }
  }
  // =========================================================
  // 5. MAP & GPS LOGIC
  // =========================================================

  Future<void> _startTracking() async {
    try {
      Position? position = await LocationHandler.getCurrentPosition();
      if(position != null) {
        myLocation.value = LatLng(position.latitude, position.longitude);
        _refreshMarkers();
        // Do NOT recenter automatically here to preserve manual routing view
      }
    } catch (e) {}

    Geolocator.getPositionStream(
      locationSettings: LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5)
    ).listen((pos) {
      myLocation.value = LatLng(pos.latitude, pos.longitude);
      _refreshMarkers();
      if (isFollowingUser.value) {
        mapController.move(myLocation.value, 18.0);
      }
    });
  }

  void _refreshMarkers() {
    var list = <Marker>[
      Marker(
        point: myLocation.value, 
        width: 50, height: 50, 
        child: Icon(Icons.navigation, color: brandBlue, size: 40)
      )
    ];

    if (manualDestination.value != null) {
      list.add(Marker(
        point: manualDestination.value!,
        width: 40, height: 40,
        child: Icon(Icons.flag, color: Colors.redAccent, size: 40),
      ));
    }
    markers.value = list;
  }
  
  void recenterMap() {
    isFollowingUser.value = true; 
    manualDestination.value = null; 
    polylines.clear(); 
    _refreshMarkers(); 
    mapController.move(myLocation.value, 18.0); 
    mapController.rotate(0); 
  }

  void onMapTap(TapPosition tapPos, LatLng point) {
    isFollowingUser.value = false;
    
    Get.defaultDialog(
      title: "SET DESTINATION",
      titleStyle: TextStyle(fontFamily: 'Orbitron', fontWeight: FontWeight.bold),
      content: Column(
        children: [
          Text("Calculate route to this point?", textAlign: TextAlign.center),
          SizedBox(height: 10),
          Text(
            "${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}",
            style: TextStyle(fontSize: 12, color: Colors.grey, fontFamily: 'Rajdhani'),
          ),
        ],
      ),
      textConfirm: "ROUTE",
      textCancel: "CANCEL",
      confirmTextColor: Colors.white,
      buttonColor: brandBlue,
      onConfirm: () {
        Get.back(); 
        manualDestination.value = point;
        _refreshMarkers();
        _fetchRouteFromOSRM(point);
      },
    );
  }

  Future<void> _fetchRouteFromOSRM(LatLng destination) async {
    try {
      LatLng start = myLocation.value;
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/walking/${start.longitude},${start.latitude};${destination.longitude},${destination.latitude}?overview=full&geometries=geojson'
      );

      var response = await http.get(url);

      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        List<dynamic> coords = data['routes'][0]['geometry']['coordinates'];
        
        List<LatLng> routePoints = coords.map((point) {
          return LatLng(point[1].toDouble(), point[0].toDouble());
        }).toList();

        polylines.value = [
          Polyline(
            points: routePoints,
            strokeWidth: 4.0,
            color: brandBlue,
          ),
        ];
        
        Get.snackbar("Route Calculated", "Distance: ${(data['routes'][0]['distance'] / 1000).toStringAsFixed(2)} km", 
          backgroundColor: Colors.black54, colorText: Colors.white);
      }
    } catch (e) {
      Get.snackbar("Routing Error", "Could not fetch path", backgroundColor: Colors.red, colorText: Colors.white);
    }
  }

  // =========================================================
  // 6. ACTIONS & MENUS
  // =========================================================

  void unlockHint(int hintNumber) {
    // 1. Check if Locked locally first
    if (hintNumber == 1 && isHint1Locked.value) {
      Get.snackbar("Hint Locked", "Wait for the timer to finish!", backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }
    if (hintNumber == 2 && isHint2Locked.value) {
      Get.snackbar("Hint Locked", "Wait for the timer to finish!", backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    int currentPrice = 100; // Fixed Price

    Get.defaultDialog(
      title: "UNLOCK HINT $hintNumber",
      content: Column(
        children: [
          Text("Cost: $currentPrice Points", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          SizedBox(height: 10),
          Text("Are you sure?", style: TextStyle(fontSize: 14)),
        ],
      ),
      textConfirm: "UNLOCK",
      textCancel: "CANCEL",
      buttonColor: brandBlue,
      confirmTextColor: Colors.white,
      onConfirm: () async {
        Get.back();
        await _buyHintApi(hintNumber, currentPrice);
      }
    );
  }

  Future<void> _buyHintApi(int hintNo, int expectedPrice) async {
    if (points.value < expectedPrice) {
      Get.snackbar("Insufficient Funds", "Need $expectedPrice PTS", backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }
    try {
      String baseUrl = StorageService.to.getBaseUrl();
      String? token = StorageService.to.getToken();
      
      var response = await http.post(
        Uri.parse('$baseUrl/game/buy-hint'),
        headers: { "Content-Type": "application/json", "Authorization": "Bearer $token" },
        body: jsonEncode({ "hint_no": hintNo })
      );

      var body = jsonDecode(response.body);
      if (response.statusCode == 200 && body['status'] == "1") {
        var data = body['data'];
        
        // Update Local State with Content
        if (hintNo == 1) {
          hint1.value = { "unlocked": true, "content": data['content'], "type": data['type'] ?? "text" };
        } else {
          hint2.value = { "unlocked": true, "content": data['content'], "type": data['type'] ?? "text" };
        }
        Get.snackbar("Unlocked!", "Hint purchased", backgroundColor: Colors.green, colorText: Colors.white);
      } else {
        Get.snackbar("Error", body['message'], backgroundColor: Colors.red, colorText: Colors.white);
      }
    } catch (e) { print(e); }
  }

  void unfreeze() {
     isFrozen.value = false;
     notificationText.value = "";
  }
  
  void reverseFreeze() {
     Get.snackbar("System Jammed", "You need a Repair Kit or 'Reverse Card' to fix this!", 
       backgroundColor: Colors.red, colorText: Colors.white);
  }

  void selectPowerUp(Map<String, dynamic> power) {
    if (points.value < power['cost']) {
      Get.snackbar("Insufficient Funds", "Need ${power['cost']} PTS", backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }
    Get.to(() => TeamSelectionView(power: power), transition: Transition.rightToLeft);
  }

  void executePowerUp(Map<String, dynamic> power, Map<String, dynamic> targetTeam) async {
    Get.back(); Get.back(); 
    Get.snackbar("Command Sent", "Deploying ${power['name']}...", backgroundColor: power['color'], colorText: Colors.black);
  }

  void showLeaderboard() => Get.to(() => LeaderboardView(), transition: Transition.downToUp);
  void showPowerUps() => Get.to(() => PowerUpView(), transition: Transition.downToUp);
  void showDurations() => Get.to(() => TimersView(), transition: Transition.downToUp, fullscreenDialog: true);
  void showContact() => Get.to(() => ContactView(), transition: Transition.downToUp, fullscreenDialog: true);
  void showQrCode() => Get.to(() => QrView(), transition: Transition.downToUp, fullscreenDialog: true);

  Future<void> logout() async {
    try {
      String baseUrl = StorageService.to.getBaseUrl();
      await http.post(
        Uri.parse('$baseUrl/auth/logout'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({ "tid": tid, "curr_lat": myLocation.value.latitude, "curr_lng": myLocation.value.longitude }),
      );
    } catch (e) {}
    StorageService.to.clearSession();
    Get.offAll(() => LoginView());
  }

  Future<void> makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber.replaceAll(' ', ''));
    if (await canLaunchUrl(launchUri)) await launchUrl(launchUri);
  }

  Future<void> launchWebUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) Get.snackbar("Error", "Could not open link");
  }
}