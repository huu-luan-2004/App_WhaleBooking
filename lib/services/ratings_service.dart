import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hotel_booking_app/config/api_config.dart';
import 'token_storage.dart';

class RatingsService {
  static String get _baseUrl => ApiConfig.apiBase;

  Future<(bool ok, Map<String, dynamic>? data, String? message)> createRating({
    required int roomId,
    required int rating,
    String? comment,
    bool isAnonymous = false,
    int? bookingId,
    List<String>? media, // filenames; server returns full MediaUrls when listing
  }) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null || token.isEmpty) return (false, null, 'Thiếu phiên đăng nhập');

      final body = <String, dynamic>{
        'RoomId': roomId,
        'Rating': rating,
        if (comment != null && comment.trim().isNotEmpty) 'Comment': comment.trim(),
        'IsAnonymous': isAnonymous,
        if (bookingId != null) 'BookingId': bookingId,
        if (media != null && media.isNotEmpty) 'Media': media,
      };

      final res = await http.post(
        Uri.parse('$_baseUrl/ratings'),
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
      final msg = (json is Map && json['message'] != null) ? json['message'].toString() : 'Tạo đánh giá thất bại (${res.statusCode})';
      return (false, null, msg);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  Future<Map<String, dynamic>?> getRoomRatings({required int roomId, int page = 1, int limit = 10}) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/ratings/room/$roomId?page=$page&limit=$limit'),
        headers: {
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

  Future<Map<String, dynamic>?> getRoomStats(int roomId) async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/ratings/room/$roomId/stats'),
        headers: {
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

  Future<List<Map<String, dynamic>>> getMyRatings() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null || token.isEmpty) return [];
      final res = await http.get(
        Uri.parse('$_baseUrl/ratings/my-ratings'),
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

  Future<(bool ok, Map<String, dynamic>? data, String? message)> updateRating({
    required int id,
    int? rating,
    String? comment,
    bool? isAnonymous,
    List<String>? media,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null || token.isEmpty) return (false, null, 'Thiếu phiên đăng nhập');
      final body = <String, dynamic>{
        if (rating != null) 'Rating': rating,
        if (comment != null) 'Comment': comment,
        if (isAnonymous != null) 'IsAnonymous': isAnonymous,
        if (media != null) 'Media': media,
      };
      final res = await http.put(
        Uri.parse('$_baseUrl/ratings/$id'),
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
      final msg = (json is Map && json['message'] != null) ? json['message'].toString() : 'Cập nhật đánh giá thất bại (${res.statusCode})';
      return (false, null, msg);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  Future<(bool ok, String? message)> deleteRating(int id) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null || token.isEmpty) return (false, 'Thiếu phiên đăng nhập');
      final res = await http.delete(
        Uri.parse('$_baseUrl/ratings/$id'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );
      final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return (true, (json is Map ? json['message']?.toString() : null));
      }
      final msg = (json is Map && json['message'] != null) ? json['message'].toString() : 'Xóa đánh giá thất bại (${res.statusCode})';
      return (false, msg);
    } catch (e) {
      return (false, e.toString());
    }
  }
}
