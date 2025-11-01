import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:http/http.dart' as http;

import '../models/accommodation.dart';
import '../models/room.dart';

class ExploreService {
  static String get _baseUrl {
    if (kIsWeb) return 'http://localhost:5000';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:5000';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return 'http://localhost:5000';
    }
  }

  // Origin without /api, used to resolve relative image paths from backend
  static String get _baseOrigin {
    if (kIsWeb) return 'http://localhost:5000';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:5000';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return 'http://localhost:5000';
    }
  }

  static String? _resolveAbsolute(String? url) {
    if (url == null || url.isEmpty) return null;
    final u = url.trim();
    if (u.startsWith('http://') || u.startsWith('https://')) return u;
    final origin = _baseOrigin;
    if (u.startsWith('/')) return '$origin$u';
    return '$origin/$u';
  }

  Future<List<Accommodation>> fetchAccommodations({String? q, int page = 1, int pageSize = 10}) async {
    final params = <String, String>{
      'page': page.toString(),
      'pageSize': pageSize.toString(),
    };
    if (q != null && q.trim().isNotEmpty) params['q'] = q.trim();
    
  print('🔍 Fetching accommodations: $_baseUrl/api/cosoluutru with params: $params');
  final uri = Uri.parse('$_baseUrl/api/cosoluutru').replace(queryParameters: params);
    // Gọi public: KHÁCH HÀNG thấy danh sách đã duyệt.
    // Không gửi Authorization để tránh backend tự động filter theo ownerId của user đăng nhập.
    final res = await http.get(uri, headers: { 'Accept': 'application/json' });
    print('📡 Accommodations API response: ${res.statusCode}');
    print('📄 Response body: ${res.body.length > 200 ? res.body.substring(0, 200) + "..." : res.body}');
    
    final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
    if (res.statusCode == 200) {
      final List list = (json is Map && json['data'] is List) ? json['data'] : (json is List ? json : []);
      final items = list.map((e) => Accommodation.fromJson((e as Map).cast<String, dynamic>())).toList();
      // Ensure absolute image URLs just in case backend returns relative
      return items
          .map((a) => Accommodation(
                id: a.id,
                name: a.name,
                description: a.description,
                imageUrl: _resolveAbsolute(a.imageUrl),
                city: a.city,
              ))
          .toList();
    }
    return [];
  }

  Future<List<RoomItem>> fetchRooms({String? q, int page = 1, int pageSize = 20, int? accommodationId}) async {
    // Primary attempt: public list
    final params = <String, String>{
      'page': page.toString(),
      'pageSize': pageSize.toString(),
    };
    if (q != null && q.trim().isNotEmpty) params['q'] = q.trim();
    if (accommodationId != null) {
      // Support both variants depending on server
      params['coSoId'] = accommodationId.toString();
      params['accommodationId'] = accommodationId.toString();
      params['cosoluutru_id'] = accommodationId.toString();
    }

  print('🔍 Fetching rooms: $_baseUrl/api/rooms with params: $params');
  final uri = Uri.parse('$_baseUrl/api/rooms').replace(queryParameters: params);
    final res = await http.get(uri, headers: { 'Accept': 'application/json' });
    print('📡 Rooms API response: ${res.statusCode}');
    if (res.statusCode != 200) {
      print('❌ API Error: ${res.statusCode} - ${res.body}');
    }
    print('📄 Response body: ${res.body.length > 200 ? res.body.substring(0, 200) + "..." : res.body}');
    
    final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
    if (res.statusCode == 200) {
      final List list = (json is Map && json['data'] is List) ? json['data'] : (json is List ? json : []);
      if (list.isNotEmpty) {
        final items = list.map((e) => RoomItem.fromJson((e as Map).cast<String, dynamic>())).toList();
    return items
      .map((r) => RoomItem(
          id: r.id,
          name: r.name,
          description: r.description,
          imageUrl: _resolveAbsolute(r.imageUrl),
          price: r.price,
          originalPrice: r.originalPrice,
          hasPromotion: r.hasPromotion,
          accommodationId: r.accommodationId,
          promotionName: r.promotionName,
          promotionDescription: r.promotionDescription,
        ))
      .toList();
      }
    }

    // Aggregation fallback: merge rooms from multiple accommodations when API requires accommodationId
    try {
      // Fetch a batch of accommodations and gather their rooms until we reach pageSize
      final accs = await fetchAccommodations(page: 1, pageSize: 20);
      final combined = <RoomItem>[];
      for (final acc in accs) {
        final altParams = {
          'page': '1',
          'pageSize': pageSize.toString(),
          'accommodationId': acc.id.toString(),
        };
  final altUri = Uri.parse('$_baseUrl/api/rooms').replace(queryParameters: altParams);
        final altRes = await http.get(altUri, headers: { 'Accept': 'application/json' });
        if (altRes.statusCode == 200) {
          final altJson = altRes.body.isNotEmpty ? jsonDecode(altRes.body) : null;
          final List list = (altJson is Map && altJson['data'] is List) ? altJson['data'] : (altJson is List ? altJson : []);
          final items = list.map((e) => RoomItem.fromJson((e as Map).cast<String, dynamic>())).toList();
          combined.addAll(items.map((r) => RoomItem(
                id: r.id,
                name: r.name,
                description: r.description,
                imageUrl: _resolveAbsolute(r.imageUrl),
                price: r.price,
                originalPrice: r.originalPrice,
                hasPromotion: r.hasPromotion,
                accommodationId: acc.id, // Set the accommodation ID from the loop
                promotionName: r.promotionName,
                promotionDescription: r.promotionDescription,
              )));
          if (combined.length >= pageSize) break;
        }
      }
      if (combined.isNotEmpty) {
        // Trim to requested pageSize
        return combined.take(pageSize).toList();
      }
    } catch (_) {}

    return [];
  }
}
