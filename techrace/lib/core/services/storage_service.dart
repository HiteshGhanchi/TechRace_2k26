import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class StorageService extends GetxService {
  static StorageService get to => Get.find();
  final _box = GetStorage();

  Future<StorageService> init() async {
    await GetStorage.init();
    return this;
  }

  // --- 1. Base URL (The Server Link) ---
  void writeBaseUrl(String url) => _box.write('base_url', url);
  String getBaseUrl() => _box.read('base_url') ?? "";

  // --- 2. Auth Token (The Session) ---
  void writeToken(String token) => _box.write('token', token);
  String? getToken() => _box.read('token');
  bool get hasToken => getToken() != null;

  // --- 3. Team Info ---
  void writeTeamId(String tid) => _box.write('tid', tid);
  String getTeamId() => _box.read('tid') ?? "";

  // --- 4. Logout ---
  void clearSession() {
    _box.remove('token');
    _box.remove('tid');
    // Note: We DO NOT clear base_url so we can still login next time!
  }
}