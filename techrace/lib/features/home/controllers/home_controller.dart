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
import '../../../core/services/auth_service.dart';

import '../../auth/views/login_view.dart';
import '../views/leaderboard_view.dart';
import '../views/timers_view.dart';
import '../views/power_up_view.dart';
import '../views/team_selection_view.dart';
import '../views/contact_view.dart'; 
import '../views/qr_view.dart';
import '../../game/views/victory_view.dart';

class HomeController extends GetxController {
  
  final Color brandBlue = Color(0xff2e92da);
  
  // --- STATE OBSERVABLES ---
  var points = 0.obs;            
  var currentRank = 0.obs;       
  var currentClueNo = 1.obs;     
  
  // Timestamp when the CURRENT clue was started (for hint timer)
  var prevClueSolvedTime = "".obs; 
  var leaderboardData = <Map<String, dynamic>>[].obs; 
  
  // --- STATUS EFFECTS ---
  var isFrozen = false.obs;
  var freezeDuration = 0.obs; // Seconds left for freeze

  var isInvisible = false.obs;
  var invisibilityDuration = 0.obs; // Seconds left for invisibility

  var isMeterOff = false.obs;
  var meterOffDuration = 0.obs; 

  var isImmune = false.obs;    
  var immunityDuration = 0.obs;
  var isGameFinished = false.obs;

  var hasFreezeCard = false.obs;
  var hasMeterJamCard = false.obs;
  var hasInvisibilityCard = false.obs;
  var hasSkipCard = false.obs;
  var hasImmunityCard = false.obs;

  var notificationText = "".obs;

  // --- HINTS ---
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
    {
      "id": "freezeTeam",
      "name": "FREEZE",
      "cost": 125,
      "desc": "Freeze a team for 10 mins. Prevents movement.",
      "icon": Icons.ac_unit_rounded,
      "color": Colors.cyanAccent,
      "requiresTarget": true
    },
    {
      "id": "meterOff",
      "name": "METER JAM",
      "cost": 100,
      "desc": "Disable a team's meter for 15 mins.",
      "icon": Icons.compass_calibration_rounded,
      "color": Colors.orangeAccent,
      "requiresTarget": true
    },
    {
      "id": "invisible",
      "name": "INVISIBLE",
      "cost": 130,
      "desc": "Hide from leaderboard for 10 mins. Immune to attacks.",
      "icon": Icons.visibility_off,
      "color": Colors.purpleAccent,
      "requiresTarget": false
    },
    {
      "id": "guessLocation",
      "name": "SKIP LOCATION",
      "cost": 275,
      "desc": "Instantly jump to the next location. (1 Use Only)",
      "icon": Icons.fast_forward_rounded,
      "color": Colors.greenAccent,
      "requiresTarget": false
    },
    {
      "id": "reverseFreezeTeam",
      "name": "   REVERSE FREEZE",
      "cost": 175,
      "desc": "Unfreeze self & freeze attacker. Use within 60s!",
      "icon": Icons.replay_circle_filled_rounded,
      "color": Colors.redAccent,
      "requiresTarget": false
    },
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
  var myLocation = LatLng(0.0,0.0).obs; 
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
    
    _startMeterTimer(_currentPollingInterval);
    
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


  // 1. USER DATA LISTENER (My Balance, My State)
  void _startUserDataListener() {
    _userSub = _teamRef.onValue.listen((event) {
      if (!event.snapshot.exists) return;

      final data = event.snapshot.value as Map<dynamic, dynamic>;

      points.value = int.tryParse(data['balance'].toString()) ?? 0;
  
      // Inventory flags
      hasFreezeCard.value = data['has_freeze_card'] == true;
      hasMeterJamCard.value = data['has_meter_jam_card'] == true;
      hasInvisibilityCard.value = data['has_invisibility_card'] == true;
      hasSkipCard.value = data['has_skip_card'] == true;
      hasImmunityCard.value = data['has_immunity_card'] == true;
  
      prevClueSolvedTime.value = data['prev_clue_solved_timestamp'] ?? "";
      DateTime now = DateTime.now();

      if (data['freezed_on'] != null && data['freezed_on'].toString().isNotEmpty) {
        DateTime start = DateTime.parse(data['freezed_on']);
        int durationMins = int.tryParse(data['freeze_duration_mins'].toString()) ?? 10;
        DateTime end = start.add(Duration(minutes: durationMins));
        
        if (now.isBefore(end)) {
           isFrozen.value = true;
           freezeDuration.value = end.difference(now).inSeconds;
           notificationText.value = "SYSTEM FROZEN BY ENEMY";
        } else {
           isFrozen.value = false;
           notificationText.value = "";
        }
      } else { isFrozen.value = false; }

      if (data['invisible_until'] != null && data['invisible_until'].toString().isNotEmpty) {
        DateTime end = DateTime.parse(data['invisible_until']);
        if (now.isBefore(end)) {
           isInvisible.value = true;
           invisibilityDuration.value = end.difference(now).inSeconds;
        } else { isInvisible.value = false; }
      } else { isInvisible.value = false; }

      isMeterOff.value = data['is_meter_off'] == true;
      if (data['meter_off_until'] != null && data['meter_off_until'].toString().isNotEmpty) {
        DateTime end = DateTime.parse(data['meter_off_until']);
        if (now.isBefore(end)) {
           isMeterOff.value = true;
           meterOffDuration.value = end.difference(now).inSeconds;
        } else {
           meterOffDuration.value = 0; 
        }
      }

      if (data['immune_until'] != null && data['immune_until'].toString().isNotEmpty) {
        DateTime end = DateTime.parse(data['immune_until']);
        if (now.isBefore(end)) {
           isImmune.value = true;
           immunityDuration.value = end.difference(now).inSeconds;
        } else { isImmune.value = false; }
      } else { isImmune.value = false; }

      int newClueNo = int.tryParse(data['current_clue_no'].toString()) ?? 1;
      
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
    });
  }

  // 2. LOCAL TIMERS (Runs every second)
  void _updateLocalTimers() {
    if (isFrozen.value && freezeDuration.value > 0) {
      freezeDuration.value--;
      if (freezeDuration.value == 0) {
        isFrozen.value = false;
        notificationText.value = "";
        _showTimerFinishedNotification("System Online", "Freeze Protocol Ended");
      }
    }

    // 2. INVISIBILITY TIMER
    if (isInvisible.value && invisibilityDuration.value > 0) {
      invisibilityDuration.value--;
      if (invisibilityDuration.value == 0) {
        isInvisible.value = false;
        _showTimerFinishedNotification("Visible", "Cloaking Device Depleted");
      }
    }

    // 3. METER OFF TIMER
    if (isMeterOff.value && meterOffDuration.value > 0) {
      meterOffDuration.value--;
      if (meterOffDuration.value == 0) {
        isMeterOff.value = false; // Optimistic update
        _showTimerFinishedNotification("Meter Restored", "Signal Interference Cleared");
      }
    }

    // 4. IMMUNITY TIMER
    if (isImmune.value && immunityDuration.value > 0) {
      immunityDuration.value--;
      if (immunityDuration.value == 0) {
        isImmune.value = false;
        _showTimerFinishedNotification("Shield Down", "Immunity Expired");
      }
    }

    // 5. HINT UNLOCK TIMERS
    if (prevClueSolvedTime.value.isNotEmpty) {
      DateTime now = DateTime.now();
      DateTime startTime = DateTime.parse(prevClueSolvedTime.value); 
      int secondsElapsed = now.difference(startTime).inSeconds;

      int h1Left = 300 - secondsElapsed;
      if (h1Left <= 0) {
        if (isHint1Locked.value) { isHint1Locked.value = false; _showTimerFinishedNotification("Hint 1", "Now Available"); }
        hint1TimerText.value = "AVAILABLE"; hint1UnlockTime.value = 0; 
      } else {
        isHint1Locked.value = true; hint1TimerText.value = "LOCKED: ${_formatTime(h1Left)}"; hint1UnlockTime.value = h1Left; 
      }

      int h2Left = 600 - secondsElapsed;
      if (h2Left <= 0) {
        if (isHint2Locked.value) { isHint2Locked.value = false; _showTimerFinishedNotification("Hint 2", "Now Available"); }
        hint2TimerText.value = "AVAILABLE"; hint2UnlockTime.value = 0; 
      } else {
        isHint2Locked.value = true; hint2TimerText.value = "LOCKED: ${_formatTime(h2Left)}"; hint2UnlockTime.value = h2Left; 
      }
    }
  }

  String _formatTime(int totalSeconds) {
    int m = totalSeconds ~/ 60;
    int s = totalSeconds % 60;
    return "${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
  }

  void _showTimerFinishedNotification(String title, String msg) {
    if (Get.isSnackbarOpen) return; // Prevent spam
    Get.snackbar(
      title, msg,
      backgroundColor: Colors.white,
      colorText: Colors.black,
      icon: Icon(Icons.notifications_active, color: brandBlue),
      duration: Duration(seconds: 4),
      snackPosition: SnackPosition.TOP
    );
  }

  // 3. LEADERBOARD LISTENER 
 void _startLeaderboardListener() {
    _leaderboardSub = _allTeamsRef.onValue.listen((event) {
      if (!event.snapshot.exists) return;

      final data = event.snapshot.value as Map<dynamic, dynamic>;
      List<Map<String, dynamic>> tempList = [];
      DateTime now = DateTime.now();

      data.forEach((key, value) {
        bool isMe = key == tid;

        // --- 1. PARSE STATUS (Using Timestamps) ---
        
        // Invisibility
        bool isInv = value['is_invisible'] == true;
        String invUntil = value['invisible_until'] ?? "";
        bool isActiveInv = isInv && invUntil.isNotEmpty && DateTime.parse(invUntil).isAfter(now);

        // FILTER: If invisible & NOT me, hide from list
        if (isActiveInv && !isMe) {
          return; 
        }

        // Frozen
        bool isFrz = value['is_frozen'] == true;
        String frzUntil = value['frozen_until'] ?? "";
        bool isActiveFrz = isFrz && frzUntil.isNotEmpty && DateTime.parse(frzUntil).isAfter(now);

        // Meter Jam
        bool isMeterDown = value['is_meter_active'] == false; 
        String meterUntil = value['meter_jammed_until'] ?? "";
        bool isActiveMeter = isMeterDown && meterUntil.isNotEmpty && DateTime.parse(meterUntil).isAfter(now);

        // Immunity
        bool isImm = value['is_immune'] == true;
        String immUntil = value['immune_until'] ?? "";
        bool isActiveImm = isImm && immUntil.isNotEmpty && DateTime.parse(immUntil).isAfter(now);

        // --- 2. ADD TO LIST ---
        tempList.add({
          "id": key,
          "name": value['name'] ?? "Unknown",
          "score": value['balance'] ?? 0, 
          "clues": int.tryParse(value['current_clue_no'].toString()) ?? 0,
          "timestamp": value['prev_clue_solved_at'] ?? "",
          "state": value['state'] ?? "Unknown",
          "isFrozen": isActiveFrz,
          "isMeterOff": isActiveMeter,
          "isImmune": isActiveImm,
          "isInvisible": isActiveInv, 
        });
      });

      // --- 3. RACE RANKING LOGIC ---
      tempList.sort((a, b) {
        int clueA = a['clues'];
        int clueB = b['clues'];
        if (clueA != clueB) return clueB.compareTo(clueA); 

        String timeA = a['timestamp'].toString();
        String timeB = b['timestamp'].toString();
        
        if (timeA.isEmpty && timeB.isEmpty) return 0;
        if (timeA.isEmpty) return 1; 
        if (timeB.isEmpty) return -1; 

        int timeCompare = timeA.compareTo(timeB);
        if (timeCompare != 0) return timeCompare;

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
  // 4. API CALLS 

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

      if (response.statusCode == 200) {
        
        // CASE 1: NORMAL GAMEPLAY
        if (body['status'] == "1") {
          var data = body['data'];
          activeClue.value = {
            "type": data['clue_type'] ?? "text",
            "content": data['clue'] ?? "Error loading clue",
          };

          if (data['hint1'] != null) {
             hint1.assignAll({ "unlocked": true, "content": data['hint1'], "type": data['hint1_type'] ?? "text" });
          }
          if (data['hint2'] != null) {
             hint2.assignAll({ "unlocked": true, "content": data['hint2'], "type": data['hint2_type'] ?? "text" });
          }
        } 
        
        // ✅ CASE 2: VICTORY (GAME OVER)
        else if (body['status'] == "2") {
           isGameFinished.value = true;
           Get.offAll(() => VictoryView());
        } 
        
        // CASE 3: ERROR / LOADING
        else {
           activeClue.value = {"type": "text", "content": "Error: ${body['message'] ?? 'Clue not found'}"};
        }

      } else {
        activeClue.value = {"type": "text", "content": "Error: ${body['message'] ?? 'Clue not found'}"};
      }
    } catch (e) {
      activeClue.value = {"type": "text", "content": "Connection Error. Retrying..."};
    }
  }

    Future<void> _pollMeterReading() async {
    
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
           
           // TRIGGER OPTIMIZATION
           _adjustPollingRate(dist);
        }
      }
    } catch (e) {
      print("❌ Meter Polling Error: $e");
     }
  }
  // 5. MAP & GPS LOGIC

  Future<void> _startTracking() async {
    try {
      Position? position = await LocationHandler.getCurrentPosition();
      if(position != null) {
        myLocation.value = _constrainToMaharashtra(position.latitude, position.longitude);
        _refreshMarkers();
        // Do NOT recenter automatically here to preserve manual routing view
      }
    } catch (e) {}

    Geolocator.getPositionStream(
      locationSettings: LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5)
    ).listen((pos) {
      final constrainedLocation = _constrainToMaharashtra(pos.latitude, pos.longitude);
      myLocation.value = constrainedLocation;
      _refreshMarkers();
      if (isFollowingUser.value) {
        mapController.move(myLocation.value, 18.0);
      }
    });
  }

  LatLng _constrainToMaharashtra(double lat, double lng) {
    // Maharashtra state bounds (approximate)
    const double northBound = 22.0;   // Northern limit
    const double southBound = 15.0;   // Southern limit  
    const double eastBound = 82.0;    // Eastern limit
    const double westBound = 72.0;    // Western limit
    
    // Mumbai area bounds (more restrictive for treasure hunt)
    const double mumbaiNorth = 19.5;  // Mumbai northern limit
    const double mumbaiSouth = 18.5;  // Mumbai southern limit
    const double mumbaiEast = 73.5;   // Mumbai eastern limit
    const double mumbaiWest = 72.5;   // Mumbai western limit
    
    // First try to constrain to Mumbai area, if outside then use Maharashtra bounds
    double constrainedLat = lat.clamp(mumbaiSouth, mumbaiNorth);
    double constrainedLng = lng.clamp(mumbaiWest, mumbaiEast);
    
    // If still outside Maharashtra, use Maharashtra bounds as fallback
    if (constrainedLat < southBound || constrainedLat > northBound ||
        constrainedLng < westBound || constrainedLng > eastBound) {
      constrainedLat = lat.clamp(southBound, northBound);
      constrainedLng = lng.clamp(westBound, eastBound);
    }
    
    return LatLng(constrainedLat, constrainedLng);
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

  // 6. ACTIONS & MENUS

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
  
  Future<void> reverseFreeze() async {
    // 1. Show Loading Indicator
    Get.dialog(
      Center(child: CircularProgressIndicator(color: Colors.cyanAccent)),
      barrierDismissible: false
    );

    try {
      String baseUrl = StorageService.to.getBaseUrl();
      String? token = StorageService.to.getToken();

      // 2. Call the API
      // We don't need 'target_tid' because the backend already knows who froze us (frozen_by)
      final response = await http.post(
        Uri.parse('$baseUrl/game/use-powerup'),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token"
        },
        body: jsonEncode({
          "power_id": "reverseFreezeTeam" 
        }),
      );

      Get.back(); // Close Loading Dialog

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == "1") {
          // Success!
          Get.snackbar(
            "REVERSED!", 
            "Uno Reverse Card Played! You are free & Enemy is frozen.",
            backgroundColor: Colors.green,
            colorText: Colors.white,
            duration: Duration(seconds: 4),
            snackPosition: SnackPosition.TOP
          );
          // The UI will auto-update because _startUserDataListener will see 'is_frozen' become false
        } else {
          // Logic Error (e.g., Too late, Insufficient Funds)
          Get.snackbar(
            "FAILED", 
            data['message'] ?? "Could not reverse.",
            backgroundColor: Colors.red,
            colorText: Colors.white,
            snackPosition: SnackPosition.TOP
          );
        }
      } else {
        Get.snackbar("Error", "Server Error: ${response.statusCode}", backgroundColor: Colors.red, colorText: Colors.white);
      }
    } catch (e) {
      Get.back(); // Close Dialog on Error
      Get.snackbar("Network Error", "Check your connection", backgroundColor: Colors.red, colorText: Colors.white);
      print("Reverse Freeze Error: $e");
    }
  }

  void showLeaderboard() => Get.to(() => LeaderboardView(), transition: Transition.downToUp);
  void showPowerUps() => Get.to(() => PowerUpView(), transition: Transition.downToUp);
  void showDurations() => Get.to(() => TimersView(), transition: Transition.downToUp, fullscreenDialog: true);
  void showContact() => Get.to(() => ContactView(), transition: Transition.downToUp, fullscreenDialog: true);
  void showQrCode() => Get.to(() => QrView(), transition: Transition.downToUp, fullscreenDialog: true);

  Future<void> logout() async {
    String? token = StorageService.to.getToken();
    if (token == null) {
      Get.snackbar("Session Missing", "Please login again", backgroundColor: Colors.red, colorText: Colors.white);
      StorageService.to.clearSession();
      Get.offAll(() => LoginView());
      return;
    }
    try {
      final status = await AuthService.logout(
        tid: tid,
        lat: myLocation.value.latitude,
        lng: myLocation.value.longitude,
      );
      if (status == 200) {
        StorageService.to.clearSession();
        Get.offAll(() => LoginView());
      } else if (status == 401) {
        Get.snackbar("Session Expired", "Please login again", backgroundColor: Colors.orange, colorText: Colors.white);
        StorageService.to.clearSession();
        Get.offAll(() => LoginView());
      } else {
        Get.snackbar("Logout Failed", "Please try again", backgroundColor: Colors.red, colorText: Colors.white);
      }
    } catch (e) {
      Get.snackbar("Network Error", "Could not contact server", backgroundColor: Colors.red, colorText: Colors.white);
    }
  }

  Future<void> makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber.replaceAll(' ', ''));
    if (await canLaunchUrl(launchUri)) await launchUrl(launchUri);
  }

  Future<void> launchWebUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) Get.snackbar("Error", "Could not open link");
  }

  bool _hasCardFor(String powerId) {
    switch (powerId) {
      case 'freezeTeam':
        return hasFreezeCard.value;
      case 'meterOff':
        return hasMeterJamCard.value;
      case 'invisible':
        return hasInvisibilityCard.value;
      case 'guessLocation':
        return hasSkipCard.value;
      default:
        return false;
    }
  }

  // POWER UP LOGIC
  void selectPowerUp(Map<String, dynamic> power) {
    if (isGameFinished.value) {
      Get.snackbar("Game Finished", "You cannot use power-ups after finishing.", backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }
    final bool hasCard = _hasCardFor(power['id']);
    if (points.value < power['cost'] && !hasCard) {
      Get.snackbar("Insufficient Resources", "Need ${power['cost']} PTS or the corresponding card", 
        backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    if (power['requiresTarget'] == true) {
      // Navigate to Target Selection
      Get.to(() => TeamSelectionView(power: power), transition: Transition.rightToLeft);
    } else {
      final String costText = hasCard ? "Free (Card)" : "${power['cost']} PTS";
      // Self-Cast (Instant)
      Get.defaultDialog(
        title: "ACTIVATE ${power['name']}?",
        titleStyle: TextStyle(fontFamily: 'Orbitron', fontWeight: FontWeight.bold),
        content: Text("Cost: $costText", style: TextStyle(fontFamily: 'Rajdhani')),
        textConfirm: "ACTIVATE",
        textCancel: "CANCEL",
        confirmTextColor: Colors.white,
        buttonColor: brandBlue,
        onConfirm: () {
          Get.back();
          executePowerUp(power, null);
        }
      );
    }
  }

  Future<void> executePowerUp(Map<String, dynamic> power, Map<String, dynamic>? targetTeam) async {
    // If coming from TeamSelectionView, we might need to close it first
    if (power['requiresTarget'] == true) {
      Get.back(); // Close Selection View
    }

    if (targetTeam != null && (targetTeam['state']?.toString() ?? '') != 'Playing') {
      Get.snackbar("Invalid Target", "You can only attack teams in Playing state", backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }
    Get.snackbar("Processing...", "Contacting Satellite...", 
      showProgressIndicator: true, backgroundColor: Colors.black54, colorText: Colors.white);

    try {
      String baseUrl = StorageService.to.getBaseUrl();
      String? token = StorageService.to.getToken();
      
      var bodyData = {
        "power_id": power['id'],
        "target_tid": targetTeam != null ? targetTeam['id'] : null
      };

      var response = await http.post(
        Uri.parse('$baseUrl/game/use-powerup'),
        headers: { "Content-Type": "application/json", "Authorization": "Bearer $token" },
        body: jsonEncode(bodyData)
      );

      var body = jsonDecode(response.body);

      if (response.statusCode == 200 && body['status'] == "1") {
        Get.snackbar("SUCCESS", body['message'], 
          backgroundColor: Colors.green, colorText: Colors.white, duration: Duration(seconds: 4));
      } else {
        Get.snackbar("FAILED", body['message'] ?? "Unknown Error", 
          backgroundColor: Colors.red, colorText: Colors.white, duration: Duration(seconds: 4));
      }
    } catch (e) {
      Get.snackbar("Error", "Connection Failed", backgroundColor: Colors.red, colorText: Colors.white);
    }
  }

}