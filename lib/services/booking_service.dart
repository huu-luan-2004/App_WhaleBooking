import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'token_storage.dart';

class BookingService {
  static String get _baseUrl {
    if (kIsWeb) return 'http://localhost:5000/api';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:5000/api';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return 'http://localhost:5000/api';
    }
  }

  Future<(bool ok, int? id, String? message)> createBooking({
    required int roomId,
    required DateTime checkIn,
    required DateTime checkOut,
    required int guests,
    required String contactName,
    required String contactPhone,
    num? totalPrice,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) return (false, null, 'Thiếu phiên đăng nhập');

      final body = {
        // cố gắng hỗ trợ nhiều khóa để backend map linh hoạt
        'roomId': roomId,
        'RoomId': roomId,
        'idPhong': roomId,
        'IdPhong': roomId,
        'checkIn': checkIn.toIso8601String(),
        'CheckIn': checkIn.toIso8601String(),
        // Thêm các khóa tiếng Việt mà backend yêu cầu
        'ngayNhanPhong': checkIn.toIso8601String(),
        'NgayNhanPhong': checkIn.toIso8601String(),
        'checkOut': checkOut.toIso8601String(),
        'CheckOut': checkOut.toIso8601String(),
        'ngayTraPhong': checkOut.toIso8601String(),
        'NgayTraPhong': checkOut.toIso8601String(),
        if (totalPrice != null) 'TongTien': totalPrice,
        'guests': guests,
        'soKhach': guests,
        'contactName': contactName,
        'tenNguoiDat': contactName,
        'contactPhone': contactPhone,
        'soDienThoai': contactPhone,
      };

      final res = await http.post(
        Uri.parse('$_baseUrl/bookings'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );

      final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = (json is Map) ? (json['data'] ?? json) : null;
        if (data is Map) {
          final id = data['id'] ?? data['Id'] ?? data['bookingId'] ?? data['maDatPhong'];
          final parsed = (id is int) ? id : int.tryParse(id?.toString() ?? '');
          if (parsed != null) return (true, parsed, null);
        }
        // Sometimes server returns integer directly
        if (json is int) return (true, json, null);
      }

      final msg = (json is Map && json['message'] != null) ? json['message'].toString() : 'Tạo đơn thất bại (${res.statusCode})';
      return (false, null, msg);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  Future<Map<String, dynamic>?> getBookingById(int id) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) return null;
      final res = await http.get(
        Uri.parse('$_baseUrl/bookings/$id'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final json = jsonDecode(res.body);
        final data = (json is Map) ? (json['data'] ?? json) : null;
        if (data is Map) return data.cast<String, dynamic>();
      }
    } catch (_) {}
    return null;
  }

  Future<List<Map<String, dynamic>>> getUserBookings() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) return [];
      final res = await http.get(
        Uri.parse('$_baseUrl/bookings/user'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final json = jsonDecode(res.body);
        final list = (json is Map && json['data'] is List) ? json['data'] : (json is List ? json : []);
        return (list as List).map((e) => (e as Map).cast<String, dynamic>()).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<(bool ok, Map<String, dynamic>? data, String? message)> cancelBooking({
    required int bookingId,
    String? lyDo,
    bool simulateRefund = true,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null || token.isEmpty) return (false, null, 'Thiếu phiên đăng nhập');
      final body = <String, dynamic>{
        if (lyDo != null && lyDo.trim().isNotEmpty) 'lyDo': lyDo.trim(),
        'simulateRefund': simulateRefund,
      };
      final res = await http.post(
        Uri.parse('$_baseUrl/bookings/$bookingId/cancel'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );

      final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        Map<String, dynamic>? data;
        if (json is Map) {
          final raw = json['data'] ?? json;
          if (raw is Map) data = raw.cast<String, dynamic>();
        }
        return (true, data, (json is Map ? json['message']?.toString() : null));
      }
      final msg = (json is Map && json['message'] != null)
          ? json['message'].toString()
          : 'Hủy đặt phòng thất bại (${res.statusCode})';
      return (false, null, msg);
    } catch (e) {
      return (false, null, e.toString());
    }
  }
}
