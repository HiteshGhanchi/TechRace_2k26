import 'dart:convert';
import 'package:http/http.dart' as http;
import 'storage_service.dart';

class AuthService {
  static Future<int> logout({
    required String tid,
    required double lat,
    required double lng,
  }) async {
    final baseUrl = StorageService.to.getBaseUrl();
    final token = StorageService.to.getToken();
    if (baseUrl.isEmpty || token == null) {
      return 0;
    }
    try {
      final resp = await http.post(
        Uri.parse('$baseUrl/auth/logout'),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({
          "tid": tid,
          "curr_lat": lat,
          "curr_lng": lng,
        }),
      );
      return resp.statusCode;
    } catch (_) {
      return -1;
    }
  }
}