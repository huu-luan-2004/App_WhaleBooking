import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:hotel_booking_app/config/api_config.dart';

import 'room_service.dart' show RoomAddress; // reuse existing data shape

class MapsService {
  static String get _baseUrl => ApiConfig.baseOrigin;

  /// Reverse geocode: coordinates -> address using backend API.
  /// Returns null if not found or error occurs.
  Future<RoomAddress?> reverseGeocode({required double lat, required double lng}) async {
    final uri = Uri.parse('$_baseUrl/api/cosoluutru/reverse-geocode?lat=${lat.toString()}&lng=${lng.toString()}');
    try {
      final res = await http.get(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode != 200) return null;
      final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (json is! Map || json['success'] != true) return null;
      final data = json['data'];
      if (data is! Map) return null;

      return RoomAddress(
        chiTiet: (data['chiTiet'] ?? '')?.toString() ?? '',
        pho: (data['pho'] ?? '')?.toString() ?? '',
        phuong: (data['phuong'] ?? '')?.toString() ?? '',
        nuoc: (data['nuoc'] ?? '')?.toString() ?? '',
      );
    } catch (_) {
      return null;
    }
  }
}
