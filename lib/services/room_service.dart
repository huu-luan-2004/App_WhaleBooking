import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

class RoomService {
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

  /// Lấy chi tiết phòng theo ID với địa chỉ đầy đủ
  Future<RoomDetailWithLocation?> fetchRoomById(int id) async {
    print('🔍 Fetching room ID: $id');
    final uri = Uri.parse('$_baseUrl/api/rooms/$id');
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
      
      // Debug: Print all keys to see structure
      print('🔍 Room data keys: ${data.keys.toList()}');
      
      // Từ API docs: diaChi nằm trực tiếp trong data
      final diaChi = data['diaChi'];
      if (diaChi is! Map) {
        print('❌ No diaChi found in response');
        print('📄 Full data: ${data.toString().length > 300 ? data.toString().substring(0, 300) + "..." : data.toString()}');
        return null;
      }
      
  final kinhDo = diaChi['kinhDo'];
  final viDo = diaChi['viDo'];
      
      if (kinhDo is! num || viDo is! num) {
        print('❌ Invalid coordinates: KinhDo=$kinhDo, ViDo=$viDo');
        return null;
      }
      
      print('✅ Found room: ${data['TenPhong']} at ($viDo, $kinhDo)');
      
      return RoomDetailWithLocation(
        id: data['Id'] ?? data['id'] ?? 0,
        tenPhong: data['TenPhong'] ?? 'Phòng',
        moTa: data['MoTa'],
        soNguoiToiDa: data['SoNguoiToiDa'] ?? 1,
        idCoSoLuuTru: data['IdCoSoLuuTru'] ?? data['accommodationId'] ?? data['coSoId'] ?? 0,
        imageUrl: data['ImageUrl'] ?? data['Anh'],
        gia: (data['Gia'] ?? 0).toDouble(),
        giaGoc: (data['GiaGoc'] ?? 0).toDouble(),
        giaKhuyenMai: data['GiaKhuyenMai']?.toDouble(),
        coKhuyenMai: data['CoKhuyenMai'] ?? false,
        kinhDo: kinhDo.toDouble(),
        viDo: viDo.toDouble(),
        diaChi: RoomAddress(
          chiTiet: diaChi['chiTiet'] ?? '',
          pho: diaChi['pho'] ?? '',
          phuong: diaChi['phuong'] ?? '',
          nuoc: diaChi['nuoc'] ?? '',
        ),
      );
    } catch (e) {
      print('❌ Error fetching room: $e');
      return null;
    }
  }
}

class RoomDetailWithLocation {
  final int id;
  final String tenPhong;
  final String? moTa;
  final int soNguoiToiDa;
  final int idCoSoLuuTru;
  final String? imageUrl;
  final double gia;
  final double giaGoc;
  final double? giaKhuyenMai;
  final bool coKhuyenMai;
  final double kinhDo;
  final double viDo;
  final RoomAddress diaChi;

  const RoomDetailWithLocation({
    required this.id,
    required this.tenPhong,
    this.moTa,
    required this.soNguoiToiDa,
    required this.idCoSoLuuTru,
    this.imageUrl,
    required this.gia,
    required this.giaGoc,
    this.giaKhuyenMai,
    required this.coKhuyenMai,
    required this.kinhDo,
    required this.viDo,
    required this.diaChi,
  });

  String get fullAddress {
    final parts = <String>[];
    if (diaChi.chiTiet.isNotEmpty) parts.add(diaChi.chiTiet);
    if (diaChi.pho.isNotEmpty) parts.add(diaChi.pho);
    if (diaChi.phuong.isNotEmpty) parts.add(diaChi.phuong);
    if (diaChi.nuoc.isNotEmpty) parts.add(diaChi.nuoc);
    return parts.join(', ');
  }

  String get shortAddress {
    final parts = <String>[];
    if (diaChi.chiTiet.isNotEmpty) parts.add(diaChi.chiTiet);
    if (diaChi.pho.isNotEmpty) parts.add(diaChi.pho);
    if (diaChi.phuong.isNotEmpty) parts.add(diaChi.phuong);
    return parts.join(' ');
  }
}

class RoomAddress {
  final String chiTiet;
  final String pho;
  final String phuong;
  final String nuoc;

  const RoomAddress({
    required this.chiTiet,
    required this.pho,
    required this.phuong,
    required this.nuoc,
  });
}