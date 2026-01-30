import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class StorageService extends GetxService {
  static StorageService get to => Get.find();
  final _box = GetStorage();

  String _dynamicBaseUrl = ""; 

  Future<StorageService> init() async {
    await GetStorage.init();
    return this;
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

    return "http://10.0.2.2:3000"; 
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