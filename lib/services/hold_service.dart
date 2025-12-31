import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hotel_booking_app/config/api_config.dart';
import 'token_storage.dart';

class HoldService {
  static String get _baseUrl => ApiConfig.apiBase;

  Future<(bool ok, String? holdToken, String? message)> acquireHold({
    required int roomId,
    required DateTime checkIn,
    required DateTime checkOut,
    int ttlMinutes = 15,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) return (false, null, 'Thiếu phiên đăng nhập');

      final body = {
        'idPhong': roomId,
        'IdPhong': roomId,
        'roomId': roomId,
        'ngayNhanPhong': checkIn.toIso8601String(),
        'NgayNhanPhong': checkIn.toIso8601String(),
        'ngayTraPhong': checkOut.toIso8601String(),
        'NgayTraPhong': checkOut.toIso8601String(),
        'ttlMinutes': ttlMinutes,
      };

      final res = await http.post(
        Uri.parse('$_baseUrl/holds/acquire'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );

      final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200 && json is Map) {
        final data = (json['data'] is Map) ? json['data'] : json;
        final token = (data['holdToken'] ?? data['token'] ?? data['HoldToken'])?.toString();
        if (token != null && token.isNotEmpty) return (true, token, null);
      }
      final msg = (json is Map && json['message'] != null)
          ? json['message'].toString()
          : 'Giữ chỗ thất bại (${res.statusCode})';
      return (false, null, msg);
    } catch (e) {
      return (false, null, e.toString());
    }
  }
}
