import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:http/http.dart' as http;

class AccommodationService {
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

  /// Lấy danh sách cơ sở lưu trú với tọa độ
  Future<List<AccommodationWithLocation>> fetchAccommodationsWithLocation({
    int page = 1, 
    int pageSize = 100
  }) async {
    final params = <String, String>{
      'page': page.toString(),
      'pageSize': pageSize.toString(),
    };
    
    final uri = Uri.parse('$_baseUrl/cosoluutru').replace(queryParameters: params);
    final res = await http.get(uri, headers: { 'Accept': 'application/json' });
    
    if (res.statusCode != 200) return [];
    
    final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
    if (json is! Map || json['success'] != true) return [];
    
    final List data = json['data'] ?? [];
    final List<AccommodationWithLocation> accommodations = [];
    
    for (final item in data) {
      if (item is! Map) continue;
      
      final diaChi = item['diaChi'];
      if (diaChi is! Map) continue;
      
      final kinhDo = diaChi['KinhDo'];
      final viDo = diaChi['ViDo'];
      
      if (kinhDo is! num || viDo is! num) continue;
      
      accommodations.add(AccommodationWithLocation(
        id: item['Id'] ?? 0,
        tenCoSo: item['TenCoSo'] ?? 'Cơ sở lưu trú',
        imageUrl: _resolveAbsolute(item['imageUrl']),
        kinhDo: kinhDo.toDouble(),
        viDo: viDo.toDouble(),
        diaChi: AccommodationAddress(
          chiTiet: diaChi['ChiTiet'] ?? '',
          pho: diaChi['Pho'] ?? '',
          phuong: diaChi['Phuong'] ?? '',
          nuoc: diaChi['Nuoc'] ?? '',
        ),
      ));
    }
    
    return accommodations;
  }

  /// Lấy chi tiết cơ sở lưu trú theo ID
  Future<AccommodationWithLocation?> fetchAccommodationById(int id) async {
    print('🔍 Fetching accommodation ID: $id');
    final uri = Uri.parse('$_baseUrl/cosoluutru/$id');
    print('🌐 API URL: $uri');
    
    try {
      final res = await http.get(uri, headers: { 'Accept': 'application/json' });
      print('📡 Response status: ${res.statusCode}');
      print('📄 Response body: ${res.body.length > 200 ? res.body.substring(0, 200) + "..." : res.body}');
      
      if (res.statusCode != 200) return null;
      
      final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (json is! Map || json['success'] != true) return null;
      
      final data = json['data'];
      if (data is! Map) return null;
      
      final diaChi = data['diaChi'];
      if (diaChi is! Map) return null;
      
      final kinhDo = diaChi['KinhDo'];
      final viDo = diaChi['ViDo'];
      
      if (kinhDo is! num || viDo is! num) return null;
      
      print('✅ Found accommodation: ${data['TenCoSo']} at ($viDo, $kinhDo)');
      
      return AccommodationWithLocation(
        id: data['Id'] ?? 0,
        tenCoSo: data['TenCoSo'] ?? 'Cơ sở lưu trú',
        imageUrl: _resolveAbsolute(data['imageUrl']),
        kinhDo: kinhDo.toDouble(),
        viDo: viDo.toDouble(),
        diaChi: AccommodationAddress(
          chiTiet: diaChi['ChiTiet'] ?? '',
          pho: diaChi['Pho'] ?? '',
          phuong: diaChi['Phuong'] ?? '',
          nuoc: diaChi['Nuoc'] ?? '',
        ),
      );
    } catch (e) {
      print('❌ Error fetching accommodation: $e');
      return null;
    }
  }
}

/// Model cho cơ sở lưu trú có tọa độ
class AccommodationWithLocation {
  final int id;
  final String tenCoSo;
  final String? imageUrl;
  final double kinhDo;
  final double viDo;
  final AccommodationAddress diaChi;

  const AccommodationWithLocation({
    required this.id,
    required this.tenCoSo,
    this.imageUrl,
    required this.kinhDo,
    required this.viDo,
    required this.diaChi,
  });

  String get fullAddress {
    final parts = [
      diaChi.chiTiet,
      diaChi.pho,
      diaChi.phuong,
      diaChi.nuoc,
    ].where((p) => p.isNotEmpty).toList();
    return parts.join(', ');
  }
}

/// Model cho địa chỉ
class AccommodationAddress {
  final String chiTiet;
  final String pho;
  final String phuong;
  final String nuoc;

  const AccommodationAddress({
    required this.chiTiet,
    required this.pho,
    required this.phuong,
    required this.nuoc,
  });
}