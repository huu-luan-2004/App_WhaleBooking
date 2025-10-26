import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

import 'session_manager.dart';
import 'token_storage.dart';
import '../models/user_profile.dart';

class AuthService {
  static String get _baseUrl {
    if (kIsWeb) return 'http://localhost:5000/api';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        // Android emulator uses 10.0.2.2 to access host machine localhost
        return 'http://10.0.2.2:5000/api';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return 'http://localhost:5000/api';
    }
  }

  // Base host without trailing /api, useful to build absolute asset URLs (e.g., avatar files)
  static String get _baseHost {
    final url = _baseUrl;
    return url.endsWith('/api') ? url.substring(0, url.length - 4) : url;
  }

  static String _toAbsoluteUrl(String? pathOrUrl) {
    if (pathOrUrl == null || pathOrUrl.isEmpty) return '';
    final s = pathOrUrl.trim();
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    if (s.startsWith('/')) return '$_baseHost$s';
    return '$_baseHost/$s';
  }

  String _firstRole(dynamic roles) {
    try {
      if (roles is List && roles.isNotEmpty) {
        final first = roles.first;
        if (first is String) return first;
        if (first is Map) {
          final v = first['Ten'] ?? first['ten'] ?? first['name'] ?? first['role'] ?? first['Role'];
          if (v != null) return v.toString();
        }
      }
    } catch (_) {}
    return 'KhachHang';
  }

  Future<(bool ok, String? role, String? message)> loginWithEmail(String email, String password) async {
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
      final idToken = await cred.user!.getIdToken();

      final res = await http.post(
        Uri.parse('$_baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'idToken': idToken}),
      );

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['success'] == true) {
        final d = data['data'] as Map<String, dynamic>;
        final token = (d['accessToken'] ?? d['token']) as String;
        final role = _firstRole(d['roles']);
        final user = d['user'] as Map<String, dynamic>;
    final userId = (user['Id'] ?? user['id']) as int?;
    await TokenStorage.saveToken(token);
    await SessionManager.saveSession(token: token, role: role, userId: userId);
        return (true, role, null);
      } else {
        return (false, null, data['message']?.toString() ?? 'Đăng nhập thất bại');
      }
    } on FirebaseAuthException catch (e) {
      return (false, null, e.message ?? 'Lỗi đăng nhập');
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  Future<(bool ok, String? role, String? message)> registerWithEmail(
    String email,
    String password, {
    String? hoTen,
    String? soDienThoai,
  }) async {
    if ((hoTen == null || hoTen.trim().isEmpty) || (soDienThoai == null || soDienThoai.trim().isEmpty)) {
      return (false, null, 'Họ tên và Số điện thoại là bắt buộc');
    }
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);
      final idToken = await cred.user!.getIdToken();

      // Gọi API để tạo user trong hệ thống
      final res = await http.post(
        Uri.parse('$_baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'idToken': idToken,
          'hoTen': hoTen,
          'soDienThoai': soDienThoai,
        }),
      );

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['success'] == true) {
    // Đăng nhập lại để lấy JWT + role và lưu phiên
    return await loginWithEmail(email, password);
      } else {
        return (false, null, data['message']?.toString() ?? 'Đăng ký thất bại');
      }
    } on FirebaseAuthException catch (e) {
      return (false, null, e.message ?? 'Lỗi đăng ký');
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    await TokenStorage.clear();
    await SessionManager.clear();
  }

  // Đăng nhập API bằng Firebase idToken để làm mới JWT khi app mở lại
  Future<(bool ok, String? role, String? message)> loginWithIdToken(String idToken) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'idToken': idToken}),
      );

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['success'] == true) {
        final d = data['data'] as Map<String, dynamic>;
        final token = (d['accessToken'] ?? d['token']) as String;
        final role = _firstRole(d['roles']);
        final user = d['user'] as Map<String, dynamic>;
    final userId = (user['Id'] ?? user['id']) as int?;
    await TokenStorage.saveToken(token);
    await SessionManager.saveSession(token: token, role: role, userId: userId);
        return (true, role, null);
      } else {
        return (false, null, data['message']?.toString() ?? 'Đăng nhập thất bại');
      }
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  String routeByRole(String? role) {
    switch (role) {
      case 'Admin':
        return '/admin';
      case 'ChuCoSo':
        return '/owner';
      case 'KhachHang':
      default:
        return '/customer';
    }
  }

  Future<(bool ok, UserProfile? data, String? message)> getUserProfile() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null || token.isEmpty) {
        return (false, null, 'Thiếu phiên đăng nhập');
      }

      final res = await http.get(
        Uri.parse('$_baseUrl/user/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200) {
        final Map<String, dynamic> json = body is Map<String, dynamic>
            ? (body['data'] is Map<String, dynamic> ? body['data'] : body)
            : <String, dynamic>{};
        final profile = UserProfile.fromJson(json);
        return (true, profile, null);
      }

      final message = (body is Map && body['message'] != null)
          ? body['message'].toString()
          : 'Không thể tải hồ sơ (${res.statusCode})';
      return (false, null, message);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  Future<(bool ok, String? message)> updateUserProfile({String? hoTen, String? soDienThoai}) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null || token.isEmpty) {
        return (false, 'Thiếu phiên đăng nhập');
      }

      // Chỉ gửi các trường có giá trị
      final Map<String, dynamic> body = {};
      if (hoTen != null && hoTen.trim().isNotEmpty) body['hoTen'] = hoTen.trim();
      if (soDienThoai != null && soDienThoai.trim().isNotEmpty) body['soDienThoai'] = soDienThoai.trim();
      if (body.isEmpty) {
        return (false, 'Vui lòng nhập thông tin cần cập nhật');
      }

      final res = await http.put(
        Uri.parse('$_baseUrl/user/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );

      final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final success = json is Map<String, dynamic> ? (json['success'] == true || json['Success'] == true) : true;
        final message = json is Map<String, dynamic> ? (json['message']?.toString() ?? 'Cập nhật thành công') : 'Cập nhật thành công';
        return success ? (true, message) : (false, message);
      }

      final message = json is Map<String, dynamic> ? (json['message']?.toString() ?? 'Cập nhật thất bại') : 'Cập nhật thất bại';
      return (false, message);
    } catch (e) {
      return (false, e.toString());
    }
  }

  Future<(bool ok, String? avatarUrl, String? message)> uploadAvatarBytes(Uint8List bytes, String filename, {String contentType = 'image/jpeg'}) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null || token.isEmpty) {
        return (false, null, 'Thiếu phiên đăng nhập');
      }

      final uri = Uri.parse('$_baseUrl/user/avatar');
      final request = http.MultipartRequest('PUT', uri);
      request.headers['Authorization'] = 'Bearer $token';

      final file = http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename,
        contentType: MediaType.parse(contentType),
      );
      request.files.add(file);

      final streamed = await request.send();
      final res = await http.Response.fromStream(streamed);
      final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final success = json is Map<String, dynamic> ? (json['success'] == true || json['Success'] == true) : true;
        // Prefer absoluteUrl from API if present
        String? avatarRaw;
        if (json is Map<String, dynamic>) {
          final data = json['data'];
          if (data is Map<String, dynamic>) {
            avatarRaw = data['absoluteUrl']?.toString() ?? data['avatarUrl']?.toString();
          }
        }
        final avatarUrl = _toAbsoluteUrl(avatarRaw);
        final message = json is Map<String, dynamic> ? (json['message']?.toString() ?? 'Cập nhật ảnh đại diện thành công') : 'Cập nhật ảnh đại diện thành công';
        return success ? (true, avatarUrl, message) : (false, avatarUrl, message);
      }
      final message = json is Map<String, dynamic> ? (json['message']?.toString() ?? 'Upload thất bại') : 'Upload thất bại';
      return (false, null, message);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  Future<(bool ok, String? message)> deleteAvatar() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null || token.isEmpty) {
        return (false, 'Thiếu phiên đăng nhập');
      }
      final res = await http.delete(
        Uri.parse('$_baseUrl/user/avatar'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );
      final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final message = json is Map<String, dynamic> ? (json['message']?.toString() ?? 'Xóa ảnh thành công') : 'Xóa ảnh thành công';
        return (true, message);
      }
      final message = json is Map<String, dynamic> ? (json['message']?.toString() ?? 'Xóa ảnh thất bại') : 'Xóa ảnh thất bại';
      return (false, message);
    } catch (e) {
      return (false, e.toString());
    }
  }
}
