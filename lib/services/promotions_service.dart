import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:http/http.dart' as http;

import 'token_storage.dart';
import '../models/room.dart';

class PromotionsService {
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

  Future<(bool ok, String message, int assigned)> assignPromotion({
    required int idKhuyenMai,
    required List<int> roomIds,
  }) async {
    if (roomIds.isEmpty) return (false, 'Vui lòng chọn ít nhất 1 phòng', 0);
    try {
      final token = await TokenStorage.getToken();
      if (token == null || token.isEmpty) return (false, 'Thiếu phiên đăng nhập', 0);
      final res = await http.post(
        Uri.parse('$_baseUrl/promotions/assign'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'idKhuyenMai': idKhuyenMai,
          'roomIds': roomIds,
        }),
      );
      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final success = body is Map && (body['success'] == true || body['Success'] == true);
        final message = body is Map && body['message'] != null ? body['message'].toString() : 'Đã gán khuyến mãi';
        final data = body is Map && body['data'] is Map ? (body['data'] as Map).cast<String, dynamic>() : <String, dynamic>{};
        final assigned = (data['assigned'] ?? data['Assigned'] ?? 0) is num ? (data['assigned'] ?? data['Assigned']) as num : 0;
        return (success, message, assigned.toInt());
      }
      final message = body is Map && body['message'] != null ? body['message'].toString() : 'Gán khuyến mãi thất bại (${res.statusCode})';
      return (false, message, 0);
    } catch (e) {
      return (false, e.toString(), 0);
    }
  }

  Future<(bool ok, String message, int removed)> unassignPromotion({
    required int idKhuyenMai,
    required List<int> roomIds,
  }) async {
    if (roomIds.isEmpty) return (false, 'Vui lòng chọn ít nhất 1 phòng', 0);
    try {
      final token = await TokenStorage.getToken();
      if (token == null || token.isEmpty) return (false, 'Thiếu phiên đăng nhập', 0);
      final uri = Uri.parse('$_baseUrl/promotions/assign');
      final res = await http.Request('DELETE', uri)
        ..headers.addAll({
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        })
        ..body = jsonEncode({
          'idKhuyenMai': idKhuyenMai,
          'roomIds': roomIds,
        });
      final streamed = await res.send();
      final response = await http.Response.fromStream(streamed);
      final body = response.body.isNotEmpty ? jsonDecode(response.body) : null;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final success = body is Map && (body['success'] == true || body['Success'] == true);
        final message = body is Map && body['message'] != null ? body['message'].toString() : 'Đã bỏ gán khuyến mãi';
        final data = body is Map && body['data'] is Map ? (body['data'] as Map).cast<String, dynamic>() : <String, dynamic>{};
        final removed = (data['removed'] ?? data['Removed'] ?? 0) is num ? (data['removed'] ?? data['Removed']) as num : 0;
        return (success, message, removed.toInt());
      }
      final message = body is Map && body['message'] != null ? body['message'].toString() : 'Bỏ gán khuyến mãi thất bại (${response.statusCode})';
      return (false, message, 0);
    } catch (e) {
      return (false, e.toString(), 0);
    }
  }

  Future<(bool ok, Map<String, dynamic>? data, String message)> preview({
    required int roomId,
    String? ma,
    String? checkin,
    String? checkout,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      final params = <String, String>{};
      if (ma != null && ma.trim().isNotEmpty) params['ma'] = ma.trim();
      if (checkin != null && checkin.trim().isNotEmpty) params['checkin'] = checkin.trim();
      if (checkout != null && checkout.trim().isNotEmpty) params['checkout'] = checkout.trim();
      final uri = Uri.parse('$_baseUrl/promotions/rooms/$roomId/preview').replace(queryParameters: params.isEmpty ? null : params);
      final headers = <String, String>{'Accept': 'application/json'};
      if (token != null && token.isNotEmpty) headers['Authorization'] = 'Bearer $token';
      final res = await http.get(uri, headers: headers);
      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final data = body is Map && body['data'] is Map ? (body['data'] as Map).cast<String, dynamic>() : (body is Map ? body.cast<String, dynamic>() : null);
        return (true, data, 'OK');
      }
      final message = body is Map && body['message'] != null ? body['message'].toString() : 'Xem trước thất bại (${res.statusCode})';
      return (false, null, message);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  Future<List<RoomItem>> fetchRoomsForOwner({int? accommodationId, int page = 1, int pageSize = 50}) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null || token.isEmpty) return [];
      final params = <String, String>{
        'page': page.toString(),
        'pageSize': pageSize.toString(),
      };
      if (accommodationId != null) {
        params['cosoluutru_id'] = accommodationId.toString();
        params['coSoId'] = accommodationId.toString();
        params['accommodationId'] = accommodationId.toString();
      }
      final uri = Uri.parse('$_baseUrl/rooms').replace(queryParameters: params);
      final res = await http.get(uri, headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      });
      final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200) {
        final List list = (json is Map && json['data'] is List) ? json['data'] : (json is List ? json : []);
        return list.map((e) => RoomItem.fromJson((e as Map).cast<String, dynamic>())).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }
}
