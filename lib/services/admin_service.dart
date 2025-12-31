import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:hotel_booking_app/config/api_config.dart';

import '../services/token_storage.dart';
import '../models/admin_user.dart';
import '../models/admin_accommodation.dart';
import '../models/admin_booking.dart';

class AdminService {

  
  static String get _baseUrl => ApiConfig.apiBase;

  // Headers with auth token
  Future<Map<String, String>> _getHeaders() async {
    final token = await TokenStorage.getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // Calculate days between two dates
  int _calculateDays(String? checkIn, String? checkOut) {
    if (checkIn == null || checkOut == null) return 1;
    
    final startDate = DateTime.tryParse(checkIn);
    final endDate = DateTime.tryParse(checkOut);
    
    if (startDate == null || endDate == null) return 1;
    
    final days = endDate.difference(startDate).inDays;
    return days > 0 ? days : 1;
  }

  // 1. User Management
  Future<(bool ok, String? message)> updateUserRole(int userId, String vaiTro) async {
    try {
      final headers = await _getHeaders();

      // 1) Try PATCH on singular route (common case)
      var uri = Uri.parse('$_baseUrl/user/$userId/role');
      var res = await http.patch(
        uri,
        headers: headers,
        body: jsonEncode({'vaiTro': vaiTro}),
      );

      // 2) If method not allowed or path mismatch, try PUT and plural fallback
      if (res.statusCode == 405 || res.statusCode == 404 || res.statusCode == 400) {
        // Try PUT same path
        res = await http.put(
          uri,
          headers: headers,
          body: jsonEncode({'vaiTro': vaiTro}),
        );

        if (res.statusCode == 404 || res.statusCode == 405) {
          // Try plural: /users/{id}/role
          uri = Uri.parse('$_baseUrl/users/$userId/role');
          // Prefer PUT to avoid proxies blocking PATCH
          res = await http.put(
            uri,
            headers: headers,
            body: jsonEncode({'vaiTro': vaiTro}),
          );
          if (res.statusCode == 405) {
            // As last fallback, try PATCH on plural
            res = await http.patch(
              uri,
              headers: headers,
              body: jsonEncode({'vaiTro': vaiTro}),
            );
          }
        }
      }

      final data = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final message = data is Map ? (data['message']?.toString() ?? 'Cập nhật vai trò thành công') : 'Cập nhật vai trò thành công';
        return (true, message);
      }

      final message = data is Map ? (data['message']?.toString() ?? 'Cập nhật vai trò thất bại') : 'Cập nhật vai trò thất bại';
      return (false, message);
    } catch (e) {
      return (false, e.toString());
    }
  }

  // 2. Accommodation Management

  // 3. Booking Management
  Future<(bool ok, String? message)> updateBookingStatus(int bookingId, String status) async {
    try {
      final headers = await _getHeaders();
      final res = await http.patch(
        Uri.parse('$_baseUrl/admin/bookings/$bookingId/status'),
        headers: headers,
        body: jsonEncode({'trangThai': status}),
      );

      final data = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final message = data is Map ? (data['message']?.toString() ?? 'Cập nhật trạng thái thành công') : 'Cập nhật trạng thái thành công';
        return (true, message);
      }

      final message = data is Map ? (data['message']?.toString() ?? 'Cập nhật trạng thái thất bại') : 'Cập nhật trạng thái thất bại';
      return (false, message);
    } catch (e) {
      return (false, e.toString());
    }
  }

  Future<(bool ok, String? message)> cancelBooking(int bookingId) async {
    try {
      final headers = await _getHeaders();
      final res = await http.patch(
        Uri.parse('$_baseUrl/admin/bookings/$bookingId/cancel'),
        headers: headers,
      );

      final data = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final message = data is Map ? (data['message']?.toString() ?? 'Hủy đặt phòng thành công') : 'Hủy đặt phòng thành công';
        return (true, message);
      }

      final message = data is Map ? (data['message']?.toString() ?? 'Hủy đặt phòng thất bại') : 'Hủy đặt phòng thất bại';
      return (false, message);
    } catch (e) {
      return (false, e.toString());
    }
  }

  // 4. Promotion Management
  Future<(bool ok, String? message)> deletePromotion(int promotionId) async {
    try {
      final headers = await _getHeaders();
      final res = await http.delete(
        Uri.parse('$_baseUrl/promotions/$promotionId'),
        headers: headers,
      );

      final data = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final message = data is Map ? (data['message']?.toString() ?? 'Xóa khuyến mãi thành công') : 'Xóa khuyến mãi thành công';
        return (true, message);
      }

      final message = data is Map ? (data['message']?.toString() ?? 'Xóa khuyến mãi thất bại') : 'Xóa khuyến mãi thất bại';
      return (false, message);
    } catch (e) {
      return (false, e.toString());
    }
  }

  // 5. Payment Management
  Future<(bool ok, Map<String, dynamic>? data, String? message)> getPaymentReport() async {
    try {
      final headers = await _getHeaders();
      final res = await http.get(
        Uri.parse('$_baseUrl/payments/report'),
        headers: headers,
      );

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200) {
        final data = body is Map<String, dynamic> ? body : <String, dynamic>{};
        return (true, data, null);
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Lấy báo cáo thất bại') : 'Lấy báo cáo thất bại';
      return (false, null, message);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  Future<(bool ok, String? message)> testPaymentCallback({
    required String maGiaoDich,
    required String status,
    required int amount,
  }) async {
    try {
      final headers = await _getHeaders();
      final res = await http.get(
        Uri.parse('$_baseUrl/payments/callback?maGiaoDich=$maGiaoDich&status=$status&amount=$amount'),
        headers: headers,
      );

      final data = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final message = data is Map ? (data['message']?.toString() ?? 'Test callback thành công') : 'Test callback thành công';
        return (true, message);
      }

      final message = data is Map ? (data['message']?.toString() ?? 'Test callback thất bại') : 'Test callback thất bại';
      return (false, message);
    } catch (e) {
      return (false, e.toString());
    }
  }

  // 6. User List Management
  Future<(bool ok, List<AdminUser>? users, String? message)> getAllUsers({int page = 1, int pageSize = 20}) async {
    try {
      final headers = await _getHeaders();
      final res = await http.get(
        Uri.parse('$_baseUrl/users?page=$page&pageSize=$pageSize'),
        headers: headers,
      );

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      print('GET /api/users Response: $body');
      
      if (res.statusCode == 200) {
        final data = body is Map<String, dynamic> ? body : <String, dynamic>{};
        final usersJson = data['data'] is Map && data['data']['items'] is List 
            ? data['data']['items'] as List 
            : data['items'] is List 
                ? data['items'] as List 
                : data is List 
                    ? data as List
                    : <dynamic>[];
        
        print('Users with roles: ${usersJson.map((u) => '${u['hoTen']}: ${u['vaiTro']}').join(', ')}');
        final users = usersJson.map((json) => AdminUser.fromJson(json as Map<String, dynamic>)).toList();
        
        return (true, users, null);
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Lấy danh sách người dùng thất bại') : 'Lấy danh sách người dùng thất bại';
      return (false, null, message);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  Future<(bool ok, AdminUser? user, String? message)> getUserById(int userId) async {
    try {
      final headers = await _getHeaders();
      final res = await http.get(
        Uri.parse('$_baseUrl/users/$userId'),
        headers: headers,
      );

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200) {
        final data = body is Map<String, dynamic> ? body : <String, dynamic>{};
        final userJson = data['data'] is Map ? data['data'] as Map<String, dynamic> : data;
        final user = AdminUser.fromJson(userJson);
        return (true, user, null);
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Lấy thông tin người dùng thất bại') : 'Lấy thông tin người dùng thất bại';
      return (false, null, message);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  // Get user statistics by role
  Future<(bool ok, Map<String, dynamic>? stats, String? message)> getUserStats() async {
    try {
      final headers = await _getHeaders();
      final res = await http.get(
        Uri.parse('$_baseUrl/users/stats'),
        headers: headers,
      );

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      print('GET /api/users/stats Response: $body');
      
      if (res.statusCode == 200) {
        final data = body is Map<String, dynamic> ? (body['data'] as Map<String, dynamic>? ?? <String, dynamic>{}) : <String, dynamic>{};
        return (true, data, null);
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Lấy thống kê người dùng thất bại') : 'Lấy thống kê người dùng thất bại';
      return (false, null, message);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  // 7. Accommodation List Management
  Future<(bool ok, List<AdminAccommodation>? accommodations, String? message)> getAllAccommodations({int page = 1, int pageSize = 20}) async {
    try {
      final headers = await _getHeaders();
      final res = await http.get(
        Uri.parse('$_baseUrl/cosoluutru?page=$page&pageSize=$pageSize&status=all'),
        headers: headers,
      );

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200) {
        final data = body is Map<String, dynamic> ? body : <String, dynamic>{};
        final accommodationsJson = data['data'] is List ? data['data'] as List : data['accommodations'] is List ? data['accommodations'] as List : <dynamic>[];
        final accommodations = accommodationsJson.map((json) => AdminAccommodation.fromJson(json as Map<String, dynamic>)).toList();
        return (true, accommodations, null);
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Lấy danh sách cơ sở thất bại') : 'Lấy danh sách cơ sở thất bại';
      return (false, null, message);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  Future<(bool ok, AdminAccommodation? accommodation, String? message)> getAccommodationById(int accommodationId) async {
    try {
      final headers = await _getHeaders();
      final res = await http.get(
        Uri.parse('$_baseUrl/cosoluutru/$accommodationId'),
        headers: headers,
      );

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200) {
        final data = body is Map<String, dynamic> ? body : <String, dynamic>{};
        final accommodationJson = data['data'] is Map ? data['data'] as Map<String, dynamic> : data;
        final accommodation = AdminAccommodation.fromJson(accommodationJson);
        return (true, accommodation, null);
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Lấy thông tin cơ sở thất bại') : 'Lấy thông tin cơ sở thất bại';
      return (false, null, message);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  // Approve accommodation
  Future<(bool ok, String? message)> approveAccommodation(int accommodationId, {String? reason}) async {
    try {
      final headers = await _getHeaders();
      
      // Try different HTTP methods
      var res = await http.patch(
        Uri.parse('$_baseUrl/cosoluutru/$accommodationId/approve'),
        headers: headers,
        body: jsonEncode({
          'lyDo': reason ?? 'Cơ sở đáp ứng tiêu chuẩn',
        }),
      );
      
      // If PATCH fails with 405, try PUT
      if (res.statusCode == 405) {
        res = await http.put(
          Uri.parse('$_baseUrl/cosoluutru/$accommodationId/approve'),
          headers: headers,
          body: jsonEncode({
            'lyDo': reason ?? 'Cơ sở đáp ứng tiêu chuẩn',
          }),
        );
      }
      
      // If PUT fails with 405, try updating status directly
      if (res.statusCode == 405) {
        res = await http.patch(
          Uri.parse('$_baseUrl/cosoluutru/$accommodationId'),
          headers: headers,
          body: jsonEncode({
            'trangThaiDuyet': 'DaDuyet',
          }),
        );
      }

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200) {
        final message = body is Map ? (body['message']?.toString() ?? 'Duyệt cơ sở thành công') : 'Duyệt cơ sở thành công';
        return (true, message);
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Duyệt cơ sở thất bại') : 'Duyệt cơ sở thất bại';
      return (false, message);
    } catch (e) {
      return (false, e.toString());
    }
  }

  // Reject accommodation
  Future<(bool ok, String? message)> rejectAccommodation(int accommodationId, {required String reason}) async {
    try {
      final headers = await _getHeaders();
      
      // Try different HTTP methods as backend might expect different one
      var res = await http.patch(
        Uri.parse('$_baseUrl/cosoluutru/$accommodationId/reject'),
        headers: headers,
        body: jsonEncode({
          'lyDo': reason,
        }),
      );
      
      // If PATCH fails with 405, try PUT
      if (res.statusCode == 405) {
        res = await http.put(
          Uri.parse('$_baseUrl/cosoluutru/$accommodationId/reject'),
          headers: headers,
          body: jsonEncode({
            'lyDo': reason,
          }),
        );
      }
      
      // If PUT fails with 405, try different endpoint structure
      if (res.statusCode == 405) {
        res = await http.patch(
          Uri.parse('$_baseUrl/cosoluutru/$accommodationId'),
          headers: headers,
          body: jsonEncode({
            'trangThaiDuyet': 'TuChoi',
            'lyDoTuChoi': reason,
          }),
        );
      }

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200) {
        final message = body is Map ? (body['message']?.toString() ?? 'Từ chối cơ sở thành công') : 'Từ chối cơ sở thành công';
        return (true, message);
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Từ chối cơ sở thất bại') : 'Từ chối cơ sở thất bại';
      return (false, message);
    } catch (e) {
      return (false, e.toString());
    }
  }

  // Demo approve accommodation
  Future<(bool ok, String? message)> approveAccommodationDemo(int accommodationId) async {
    try {
      final headers = await _getHeaders();
      final res = await http.post(
        Uri.parse('$_baseUrl/cosoluutru/$accommodationId/approve-demo'),
        headers: headers,
      );

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200) {
        final message = body is Map ? (body['message']?.toString() ?? 'Demo duyệt cơ sở thành công') : 'Demo duyệt cơ sở thành công';
        return (true, message);
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Demo duyệt cơ sở thất bại') : 'Demo duyệt cơ sở thất bại';
      return (false, message);
    } catch (e) {
      return (false, e.toString());
    }
  }

  // Demo reject accommodation
  Future<(bool ok, String? message)> rejectAccommodationDemo(int accommodationId) async {
    try {
      final headers = await _getHeaders();
      final res = await http.post(
        Uri.parse('$_baseUrl/cosoluutru/$accommodationId/reject-demo'),
        headers: headers,
      );

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200) {
        final message = body is Map ? (body['message']?.toString() ?? 'Demo từ chối cơ sở thành công') : 'Demo từ chối cơ sở thành công';
        return (true, message);
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Demo từ chối cơ sở thất bại') : 'Demo từ chối cơ sở thất bại';
      return (false, message);
    } catch (e) {
      return (false, e.toString());
    }
  }

  // 8. Booking Management
  Future<(bool ok, List<AdminBooking>? bookings, String? message)> getAllBookings({int page = 1, int pageSize = 50}) async {
    try {
      final headers = await _getHeaders();
      final res = await http.get(
        Uri.parse('$_baseUrl/bookings/admin/simple?page=$page&pageSize=$pageSize'),
        headers: headers,
      );

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      print('🔍 Admin Bookings API Response Status: ${res.statusCode}');
      print('🔍 Admin Bookings API Response Body: $body');
      if (res.statusCode == 200) {
        final data = body is Map<String, dynamic> ? body : <String, dynamic>{};
        List<dynamic> bookingsJson = [];
        
        // Try different response structures
        if (data['data'] is Map && data['data']['items'] is List) {
          bookingsJson = data['data']['items'] as List;
        } else if (data['data'] is List) {
          bookingsJson = data['data'] as List;
        } else if (data['bookings'] is List) {
          bookingsJson = data['bookings'] as List;
        } else if (data['items'] is List) {
          bookingsJson = data['items'] as List;
        } else if (body is List) {
          bookingsJson = body;
        }
        
        print('🔍 Found ${bookingsJson.length} bookings in response');
        final bookings = bookingsJson.map((json) {
          print('🔍 Processing booking: ${json.runtimeType} - $json');
          return AdminBooking.fromJson(json as Map<String, dynamic>);
        }).toList();
        print('🔍 Parsed ${bookings.length} bookings successfully');
        return (true, bookings, null);
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Lấy danh sách đặt phòng thất bại') : 'Lấy danh sách đặt phòng thất bại';
      return (false, null, message);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  Future<(bool ok, AdminBooking? booking, String? message)> getBookingById(int bookingId) async {
    try {
      final headers = await _getHeaders();
      final res = await http.get(
        Uri.parse('$_baseUrl/bookings/$bookingId'),
        headers: headers,
      );

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200) {
        final data = body is Map<String, dynamic> ? body : <String, dynamic>{};
        final bookingJson = data['data'] is Map ? data['data'] as Map<String, dynamic> : data;
        final booking = AdminBooking.fromJson(bookingJson);
        return (true, booking, null);
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Lấy thông tin đặt phòng thất bại') : 'Lấy thông tin đặt phòng thất bại';
      return (false, null, message);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  // Get enhanced bookings with room and accommodation details
  Future<(bool ok, List<AdminBooking>? bookings, String? message)> getEnhancedBookings({int page = 1, int pageSize = 50}) async {
    try {
      // First get basic bookings from new API
      final headers = await _getHeaders();
      final res = await http.get(
        Uri.parse('$_baseUrl/bookings/admin/simple?page=$page&pageSize=$pageSize'),
        headers: headers,
      );

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode != 200) {
        final message = body is Map ? (body['message']?.toString() ?? 'Lấy danh sách đặt phòng thất bại') : 'Lấy danh sách đặt phòng thất bại';
        return (false, null, message);
      }

      final data = body is Map<String, dynamic> ? body : <String, dynamic>{};
      final bookingsJson = data['data'] is Map && data['data']['items'] is List 
          ? data['data']['items'] as List 
          : <dynamic>[];

      // Then enhance with room and accommodation info  
      final enhancedBookings = <AdminBooking>[];
      
      for (final bookingJson in bookingsJson) {
        final bookingMap = bookingJson as Map<String, dynamic>;
        try {
          final userId = bookingMap['idNguoiDung'];
          final roomId = bookingMap['idPhong'];
          
          // Get room info
          final roomResponse = await http.get(
            Uri.parse('$_baseUrl/phongs/$roomId'),
            headers: await _getHeaders(),
          );
          
          // Get user info  
          final userResponse = await http.get(
            Uri.parse('$_baseUrl/users/$userId'),
            headers: await _getHeaders(),
          );

          String roomName = 'Phòng $roomId';
          String accommodationName = 'Cơ sở không xác định';
          String customerName = 'Khách hàng #$userId';
          String customerEmail = '';
          String? customerPhone = '';
          int coSoId = 0;

          if (roomResponse.statusCode == 200) {
            final roomResponseBody = jsonDecode(roomResponse.body);
            final roomData = roomResponseBody['data'] ?? roomResponseBody;
            roomName = roomData['TenPhong'] ?? roomData['tenPhong'] ?? roomName;
            
            // Get accommodation info from room
            final accommodationId = roomData['IdCoSo'] ?? roomData['idCoSo'];
            if (accommodationId != null) {
              coSoId = accommodationId;
              final accomResponse = await http.get(
                Uri.parse('$_baseUrl/cosoluutru/$accommodationId'),
                headers: await _getHeaders(),
              );
              if (accomResponse.statusCode == 200) {
                final accomResponseBody = jsonDecode(accomResponse.body);
                final accomData = accomResponseBody['data'] ?? accomResponseBody;
                accommodationName = accomData['TenCoSo'] ?? accomData['tenCoSo'] ?? accommodationName;
              }
            }
          }

          if (userResponse.statusCode == 200) {
            final responseBody = jsonDecode(userResponse.body);
            print('User API Response for ID $userId: $responseBody');
            
            // Extract user data from the 'data' field
            final userData = responseBody['data'] ?? responseBody;
            
            // Try multiple field name variations
            customerName = userData['hoTen'] ?? 
                          userData['HoTen'] ?? 
                          userData['ho_ten'] ?? 
                          userData['fullName'] ?? 
                          userData['name'] ?? 
                          customerName;
            customerEmail = userData['email'] ?? userData['Email'] ?? customerEmail;
            customerPhone = userData['soDienThoai'] ?? 
                           userData['SoDienThoai'] ?? 
                           userData['so_dien_thoai'] ?? 
                           userData['phoneNumber'] ?? 
                           userData['phone'];
          } else {
            print('User API failed for ID $userId: ${userResponse.statusCode} - ${userResponse.body}');
          }

          // Create enhanced booking
          final enhancedBooking = AdminBooking(
            id: bookingMap['id'] ?? 0,
            maGiaoDich: 'DP${bookingMap['id'] ?? DateTime.now().millisecondsSinceEpoch}',
            tenKhachHang: customerName,
            emailKhachHang: customerEmail,
            soDienThoaiKhachHang: customerPhone,
            tenCoSo: accommodationName,
            tenPhong: roomName,
            ngayCheckIn: DateTime.tryParse(bookingMap['ngayNhanPhong'] ?? '') ?? DateTime.now(),
            ngayCheckOut: DateTime.tryParse(bookingMap['ngayTraPhong'] ?? '') ?? DateTime.now().add(Duration(days: 1)),
            soNgay: _calculateDays(bookingMap['ngayNhanPhong'], bookingMap['ngayTraPhong']),
            tongTien: (bookingMap['tongTien'] ?? 0).toDouble(),
            trangThai: (bookingMap['trangThai'] ?? 0).toString(),
            ghiChu: bookingMap['ghiChu'],
            ngayTao: DateTime.tryParse(bookingMap['ngayDat'] ?? '') ?? DateTime.now(),
            khachHangId: userId ?? 0,
            coSoId: coSoId,
            phongId: roomId ?? 0,
          );

          enhancedBookings.add(enhancedBooking);
        } catch (e) {
          // If enhancement fails, create basic booking
          final basicBooking = AdminBooking.fromJson(bookingMap);
          enhancedBookings.add(basicBooking);
        }
      }

      return (true, enhancedBookings, null);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  // Get booking statistics for admin dashboard
  Future<(bool ok, Map<String, dynamic>? stats, String? message)> getBookingStats() async {
    try {
      final headers = await _getHeaders();
      final res = await http.get(
        Uri.parse('$_baseUrl/bookings/admin/stats'),
        headers: headers,
      );

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200) {
        final data = body is Map<String, dynamic> ? (body['data'] as Map<String, dynamic>? ?? <String, dynamic>{}) : <String, dynamic>{};
        return (true, data, null);
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Lấy thống kê thất bại') : 'Lấy thống kê thất bại';
      return (false, null, message);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  // 4. Payment & Revenue Management
  Future<(bool ok, Map<String, dynamic>? revenue, String? message)> getAppRevenue({
    String? fromDate,
    String? toDate,
    int? year,
    int? month,
  }) async {
    try {
      final headers = await _getHeaders();
      
      // Build query parameters
      Map<String, String> queryParams = {};
      if (fromDate != null && toDate != null) {
        queryParams['fromDate'] = fromDate;
        queryParams['toDate'] = toDate;
      } else if (year != null && month != null) {
        queryParams['year'] = year.toString();
        queryParams['month'] = month.toString();
      } else if (year != null) {
        queryParams['year'] = year.toString();
      }
      
      final uri = Uri.parse('$_baseUrl/payments/app-revenue').replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
      
      print('GET Revenue API: $uri');
      final res = await http.get(uri, headers: headers);
      print('Revenue Response Status: ${res.statusCode}');
      print('Revenue Response Body: ${res.body}');

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200 && body is Map<String, dynamic> && body['success'] == true) {
        // API trả về cấu trúc: { success: true, message: "...", data: {...} }
        final data = body['data'] as Map<String, dynamic>? ?? <String, dynamic>{};
        return (true, data, body['message']?.toString());
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Lấy báo cáo doanh thu thất bại') : 'Lấy báo cáo doanh thu thất bại';
      return (false, null, message);
    } catch (e) {
      print('Revenue API Error: $e');
      return (false, null, e.toString());
    }
  }
  
  // Get app revenue demo (không cần auth - để test)
  Future<(bool ok, Map<String, dynamic>? revenue, String? message)> getAppRevenueDemo({String period = 'month'}) async {
    try {
      final uri = Uri.parse('$_baseUrl/payments/app-revenue-demo').replace(queryParameters: {'period': period});
      
      print('GET Revenue Demo API: $uri');
      final res = await http.get(uri);
      print('Revenue Demo Response Status: ${res.statusCode}');

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200 && body is Map<String, dynamic> && body['success'] == true) {
        final data = body['data'] as Map<String, dynamic>? ?? <String, dynamic>{};
        return (true, data, body['message']?.toString());
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Lấy báo cáo demo thất bại') : 'Lấy báo cáo demo thất bại';
      return (false, null, message);
    } catch (e) {
      print('Revenue Demo API Error: $e');
      return (false, null, e.toString());
    }
  }

  Future<(bool ok, Map<String, dynamic>? stats, String? message)> getPaymentStats() async {
    try {
      final headers = await _getHeaders();
      final res = await http.get(
        Uri.parse('$_baseUrl/payments/admin/stats'),
        headers: headers,
      );

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200) {
        final data = body is Map<String, dynamic> ? (body['data'] as Map<String, dynamic>? ?? <String, dynamic>{}) : <String, dynamic>{};
        return (true, data, null);
      }

      final message = body is Map ? (body['message']?.toString() ?? 'Lấy thống kê thanh toán thất bại') : 'Lấy thống kê thanh toán thất bại';
      return (false, null, message);
    } catch (e) {
      return (false, null, e.toString());
    }
  }
}