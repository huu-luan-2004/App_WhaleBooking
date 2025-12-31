import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:hotel_booking_app/config/api_config.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'session_manager.dart';
import 'token_storage.dart';
import '../models/user_profile.dart';

class AuthService {
  static String get _baseUrl => ApiConfig.apiBase;

  // Base host without trailing /api, useful to build absolute asset URLs (e.g., avatar files)
  static String get _baseHost => ApiConfig.baseOrigin;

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
        if (first is String) return normalizeRole(first);
        if (first is Map) {
          final v = first['Ten'] ?? first['ten'] ?? first['name'] ?? first['role'] ?? first['Role'];
          if (v != null) return normalizeRole(v.toString());
        }
      }
      if (roles is String) return normalizeRole(roles);
    } catch (_) {}
    return 'KhachHang';
  }

  // Normalize role strings from various API formats to canonical values used by routing
  String normalizeRole(String? role) {
    final r = (role ?? '').trim();
    final lower = r.toLowerCase();
    if (lower.isEmpty) return 'KhachHang';
    // Admin variants
    if (lower == 'admin' || r == 'ADMIN' || r == 'Quản trị viên' || r == 'Quan tri vien' || lower == 'role_admin') {
      return 'Admin';
    }
    // Owner variants
    if (lower == 'chucoso' || r == 'Chủ cơ sở' || lower == 'owner' || lower == 'role_owner') {
      return 'ChuCoSo';
    }
    // Customer variants
    if (lower == 'khachhang' || r == 'Khách hàng' || lower == 'customer' || lower == 'role_customer') {
      return 'KhachHang';
    }
    return 'KhachHang';
  }

  Future<(bool ok, String? role, String? message)> loginWithEmail(String email, String password) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/database-auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      final data = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200 && data is Map && data['success'] == true) {
        final d = data['data'] as Map<String, dynamic>;
        final token = (d['accessToken'] ?? d['token'])?.toString();
        final role = normalizeRole(d['vaiTro']?.toString());
        final user = d['user'] as Map<String, dynamic>?;
        final userId = user != null ? ((user['Id'] ?? user['id']) as int?) : null;
        if (token != null) await TokenStorage.saveToken(token);
        await SessionManager.saveSession(token: token ?? '', role: role, userId: userId);
        return (true, role, null);
      }
      return (false, null, data is Map ? (data['message']?.toString() ?? 'Đăng nhập thất bại') : 'Đăng nhập thất bại');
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

  // Đăng nhập bằng Google -> lấy Firebase idToken/accessToken -> gọi API /api/google-auth/login để đổi JWT backend
  Future<(bool ok, String? role, String? message)> loginWithGoogle() async {
    try {
      UserCredential cred;
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.setCustomParameters({'prompt': 'select_account'});
        cred = await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        final googleUser = await GoogleSignIn().signIn();
        if (googleUser == null) return (false, null, 'Đã hủy đăng nhập Google');
        final googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        cred = await FirebaseAuth.instance.signInWithCredential(credential);
      }

      final user = cred.user ?? FirebaseAuth.instance.currentUser;
      if (user == null) return (false, null, 'Không lấy được người dùng Firebase');
      final idToken = await user.getIdToken(true) ?? '';
      String? accessToken;
      // Trường hợp mobile: lấy accessToken từ GoogleSignIn nếu có
      if (!kIsWeb) {
        final google = await GoogleSignIn().signInSilently();
        final auth = await google?.authentication;
        accessToken = auth?.accessToken;
      }

      // Gọi API mới: POST /api/google-auth/login
      final res = await http.post(
        Uri.parse('$_baseUrl/google-auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'idToken': idToken,
          if (accessToken != null) 'accessToken': accessToken,
        }),
      );

      final data = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200 && data is Map && (data['success'] == true || data['Success'] == true)) {
        final d = (data['data'] as Map).cast<String, dynamic>();
        final token = (d['accessToken'] ?? d['token']) as String?;
        final role = _firstRole(d['roles']);
        final userMap = (d['user'] as Map).cast<String, dynamic>();
        final userId = (userMap['Id'] ?? userMap['id']) as int?;
        if (token != null && token.isNotEmpty) {
          await TokenStorage.saveToken(token);
          await SessionManager.saveSession(token: token, role: role, userId: userId);
          return (true, role, null);
        }
        return (false, null, 'Thiếu token trả về từ backend');
      }

      final message = (data is Map && data['message'] != null) ? data['message'].toString() : 'Đăng nhập Google thất bại';
      return (false, null, message);
    } on FirebaseAuthException catch (e) {
      return (false, null, e.message ?? 'Lỗi đăng nhập Google');
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  // Làm mới JWT backend thông qua Firebase ID Token mới
  Future<(bool ok, String? role, String? message)> refreshBackendToken() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return (false, null, 'Chưa đăng nhập Firebase');
      final idToken = await user.getIdToken(true) ?? '';
      final res = await http.post(
        Uri.parse('$_baseUrl/auth/refresh-token'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'idToken': idToken}),
      );
      final data = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200 && data is Map && (data['success'] == true || data['Success'] == true)) {
        final d = (data['data'] as Map).cast<String, dynamic>();
        final token = (d['accessToken'] ?? d['token']) as String?;
        final role = _firstRole(d['roles']);
        final userMap = (d['user'] as Map).cast<String, dynamic>();
        final userId = (userMap['Id'] ?? userMap['id']) as int?;
        if (token != null && token.isNotEmpty) {
          await TokenStorage.saveToken(token);
          await SessionManager.saveSession(token: token, role: role, userId: userId);
          return (true, role, null);
        }
        return (false, null, 'Thiếu token trả về từ backend');
      }
      final message = (data is Map && data['message'] != null) ? data['message'].toString() : 'Làm mới token thất bại';
      return (false, null, message);
    } catch (e) {
      return (false, null, e.toString());
    }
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
    final canonical = normalizeRole(role);
    if (canonical == 'Admin') return '/admin';
    if (canonical == 'ChuCoSo') return '/owner';
    return '/customer';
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
        final raw = UserProfile.fromJson(json);
        // Bảo đảm avatarUrl là URL tuyệt đối để dùng trực tiếp trên FE
        final abs = _toAbsoluteUrl(raw.avatarUrl);
        final profile = UserProfile(
          id: raw.id,
          name: raw.name,
          email: raw.email,
          phone: raw.phone,
          avatarUrl: abs.isNotEmpty ? abs : raw.avatarUrl,
        );

        // Đồng bộ vào FirebaseAuth.photoURL nếu khác để AppBar dùng được
        try {
          final user = FirebaseAuth.instance.currentUser;
          if (user != null && (profile.avatarUrl != null && profile.avatarUrl!.isNotEmpty)) {
            if (user.photoURL != profile.avatarUrl) {
              await user.updatePhotoURL(profile.avatarUrl);
              await user.reload();
            }
          }
        } catch (_) {}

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
        // Đồng bộ photoURL vào FirebaseAuth để AppBar đọc được và hiển thị ngay
        try {
          final user = FirebaseAuth.instance.currentUser;
          if (user != null) {
            await user.updatePhotoURL(avatarUrl);
            await user.reload();
          }
        } catch (_) {
          // ignore sync error; UI vẫn có thể tải từ backend
        }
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
        // Clear photo on FirebaseAuth as well so AppBar immediate reflects change
        try {
          final user = FirebaseAuth.instance.currentUser;
          if (user != null) {
            await user.updatePhotoURL(null);
            await user.reload();
          }
        } catch (_) {}
        final message = json is Map<String, dynamic> ? (json['message']?.toString() ?? 'Xóa ảnh thành công') : 'Xóa ảnh thành công';
        return (true, message);
      }
      final message = json is Map<String, dynamic> ? (json['message']?.toString() ?? 'Xóa ảnh thất bại') : 'Xóa ảnh thất bại';
      return (false, message);
    } catch (e) {
      return (false, e.toString());
    }
  }

  // Get current logged-in user information
  Future<Map<String, dynamic>?> getCurrentUser() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) return null;

      print('Getting current user profile from API...');
      final response = await http.get(
        Uri.parse('$_baseUrl/users/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('Profile API Response Status: ${response.statusCode}');
      print('Profile API Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['success'] == true && json['data'] != null) {
          final userData = json['data'];
          
          // Convert relative avatar path to absolute URL
          if (userData['anhDaiDien'] != null) {
            userData['avatarUrl'] = _toAbsoluteUrl(userData['anhDaiDien']);
          }
          
          print('=== ADMIN PROFILE ===');
          print(jsonEncode(userData));
          return userData;
        }
      }

      // If profile API fails, try to get user ID from session and fetch by ID
      print('Profile API failed, trying fallback...');
      final userId = await SessionManager.getUserId();
      if (userId != null) {
        print('Getting user by ID: $userId');
        
        final userResponse = await http.get(
          Uri.parse('$_baseUrl/users/$userId'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        );

        print('User by ID Response Status: ${userResponse.statusCode}');
        print('User by ID Response Body: ${userResponse.body}');

        if (userResponse.statusCode == 200) {
          final json = jsonDecode(userResponse.body);
          if (json['success'] == true && json['data'] != null) {
            final userData = json['data'];
            
            // Convert relative avatar path to absolute URL
            if (userData['anhDaiDien'] != null) {
              userData['avatarUrl'] = _toAbsoluteUrl(userData['anhDaiDien']);
            }
            
            print('=== ADMIN PROFILE ===');
            print(jsonEncode(userData));
            return userData;
          }
        }
      }
      
      return null;
    } catch (e) {
      print('Error getting current user: $e');
      return null;
    }
  }
}
