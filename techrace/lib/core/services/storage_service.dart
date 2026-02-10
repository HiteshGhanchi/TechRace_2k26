import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:firebase_database/firebase_database.dart';

class StorageService extends GetxService {
  static StorageService get to => Get.find();
  final _box = GetStorage();

  String _dynamicBaseUrl = ""; 

  Future<StorageService> init() async {
    await GetStorage.init();
    _startUrlListener();
    return this;
  }

  void _startUrlListener() {
    try {
      DatabaseReference ref = FirebaseDatabase.instance.ref("base_url");

      ref.onValue.listen((event) {
        if (event.snapshot.exists) {
          String newUrl = event.snapshot.value.toString();

          if (newUrl.endsWith("/")) {
            newUrl = newUrl.substring(0, newUrl.length - 1);
          }

          writeBaseUrl(newUrl);
        }
      }, onError: (error) {
      });
    } catch (e) {
      print("⚠️ Failed to start URL listener: $e");
    }
  }

  void writeBaseUrl(String url) {
    _dynamicBaseUrl = url;
    _box.write('base_url', url);
  }

  String getBaseUrl() {
    if (_dynamicBaseUrl.isNotEmpty) return _dynamicBaseUrl;
    
    String? savedUrl = _box.read('base_url');
    if (savedUrl != null && savedUrl.isNotEmpty) {
       _dynamicBaseUrl = savedUrl; 
       return savedUrl;
    }

    return "https://techrace-backend-production-4b2f.up.railway.app/api"; 
  }

  void writeToken(String token) => _box.write('token', token);
  
  String? getToken() => _box.read('token');
  
  bool get hasToken => getToken() != null;

  void writeTeamId(String tid) => _box.write('tid', tid);
  
  String getTeamId() => _box.read('tid') ?? "";

  void clearSession() {
    _box.remove('token');
    _box.remove('tid');
  }
}