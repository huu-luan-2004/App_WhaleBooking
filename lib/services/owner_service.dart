import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hotel_booking_app/services/token_storage.dart';
import 'package:hotel_booking_app/config/api_config.dart';

class OwnerService {
  static const String baseUrl = ApiConfig.apiBase;

  // Get owner's accommodations
  static Future<(bool success, List<Map<String, dynamic>>? accommodations, String message)> getOwnerAccommodations() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        return (false, null, 'Không tìm thấy token đăng nhập');
      }

      print('🏨 Loading owner accommodations from API...');
      
      final response = await http.get(
        Uri.parse('$baseUrl/owner/accommodations'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('📡 Owner accommodations API response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        print('📄 Owner accommodations response: ${response.body}');
        
        if (json['success'] == true) {
          final data = json['data'];
          List<Map<String, dynamic>> accommodations = [];
          
          if (data is List) {
            accommodations = List<Map<String, dynamic>>.from(data);
          } else if (data is Map && data['items'] is List) {
            accommodations = List<Map<String, dynamic>>.from(data['items']);
          }
          
          // Ensure required fields
          accommodations = accommodations.map((item) => {
            'id': item['id'],
            'name': item['name'] ?? 'N/A',
            'address': item['address'] ?? 'N/A', 
            'phone': item['phone'] ?? 'N/A',
            'email': item['email'] ?? 'N/A',
            'totalRooms': item['totalRooms'] ?? 0,
            'availableRooms': item['availableRooms'] ?? 0,
            'occupiedRooms': item['occupiedRooms'] ?? 0,
            'isActive': item['isActive'] ?? true,
            'status': (item['isActive'] ?? true) ? 'Đang hoạt động' : 'Tạm khóa',
            'image': item['image'],
            'rating': item['rating'] ?? 0.0,
            'totalReviews': item['totalReviews'] ?? 0,
          }).cast<Map<String, dynamic>>().toList();
          
          return (true, accommodations, json['message']?.toString() ?? 'Tải thành công');
        }
      }
      
      return (false, null, 'API trả về lỗi: ${response.statusCode}');
    } catch (e) {
      print('❌ Error loading owner accommodations: $e');
      return (false, null, 'Lỗi kết nối: ${e.toString()}');
    }
  }

  // Toggle accommodation status
  static Future<(bool success, String message)> toggleAccommodationStatus(int accommodationId, bool isActive) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        return (false, 'Không tìm thấy token đăng nhập');
      }

      print('🔄 Toggling accommodation $accommodationId status to $isActive');
      
      final response = await http.put(
        Uri.parse('$baseUrl/owner/accommodations/$accommodationId/status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'isActive': isActive}),
      );

      print('📡 Toggle status API response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['success'] == true) {
          return (true, json['message']?.toString() ?? 'Cập nhật trạng thái thành công');
        }
      }
      
      final json = jsonDecode(response.body);
      return (false, json['message']?.toString() ?? 'Cập nhật trạng thái thất bại');
    } catch (e) {
      print('❌ Error toggling accommodation status: $e');
      return (false, 'Lỗi kết nối: ${e.toString()}');
    }
  }

  // Get owner bookings
  static Future<(bool success, List<Map<String, dynamic>>? bookings, String message)> getOwnerBookings() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        return (false, null, 'Không tìm thấy token đăng nhập');
      }

      print('📋 Loading owner bookings from API...');
      
      final response = await http.get(
        Uri.parse('$baseUrl/owner/bookings'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('📡 Owner bookings API response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        print('📄 Owner bookings response: ${response.body}');
        
        if (json['success'] == true) {
          final data = json['data'];
          List<Map<String, dynamic>> bookings = [];
          
          if (data is List) {
            bookings = List<Map<String, dynamic>>.from(data);
          } else if (data is Map && data['items'] is List) {
            bookings = List<Map<String, dynamic>>.from(data['items']);
          }
          
          return (true, bookings, json['message']?.toString() ?? 'Tải thành công');
        }
      }
      
      return (false, null, 'API trả về lỗi: ${response.statusCode}');
    } catch (e) {
      print('❌ Error loading owner bookings: $e');
      return (false, null, 'Lỗi kết nối: ${e.toString()}');
    }
  }

  // Get owner revenue data
  static Future<(bool success, Map<String, dynamic>? revenueData, String message)> getOwnerRevenue({
    String period = 'month',
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        return (false, null, 'Không tìm thấy token đăng nhập');
      }

      final params = <String, String>{
        'period': period,
      };
      
      if (fromDate != null) {
        params['fromDate'] = fromDate.toIso8601String().split('T')[0];
      }
      if (toDate != null) {
        params['toDate'] = toDate.toIso8601String().split('T')[0];
      }

      print('💰 Loading owner revenue from API with params: $params');
      
      final uri = Uri.parse('$baseUrl/owner/revenue').replace(queryParameters: params);
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('📡 Owner revenue API response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        print('📄 Owner revenue response: ${response.body}');
        
        if (json['success'] == true) {
          return (true, Map<String, dynamic>.from(json['data'] ?? {}), json['message']?.toString() ?? 'Tải thành công');
        }
      }
      
      return (false, null, 'API trả về lỗi: ${response.statusCode}');
    } catch (e) {
      print('❌ Error loading owner revenue: $e');
      return (false, null, 'Lỗi kết nối: ${e.toString()}');
    }
  }

  // Get payment transactions for a booking
  static Future<(bool success, List<Map<String, dynamic>>? transactions, String message)> getBookingPayments(int bookingId) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        return (false, null, 'Không tìm thấy token đăng nhập');
      }

      print('💳 Loading booking $bookingId payments from API...');
      
      final response = await http.get(
        Uri.parse('$baseUrl/payments/booking/$bookingId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('📡 Booking payments API response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        print('📄 Booking payments response: ${response.body}');
        
        if (json['success'] == true) {
          final data = json['data'];
          List<Map<String, dynamic>> transactions = [];
          
          if (data is List) {
            transactions = List<Map<String, dynamic>>.from(data);
          } else if (data is Map && data['items'] is List) {
            transactions = List<Map<String, dynamic>>.from(data['items']);
          }
          
          return (true, transactions, json['message']?.toString() ?? 'Tải thành công');
        }
      }
      
      return (false, null, 'API trả về lỗi: ${response.statusCode}');
    } catch (e) {
      print('❌ Error loading booking payments: $e');
      return (false, null, 'Lỗi kết nối: ${e.toString()}');
    }
  }

  // Initialize payment - Full payment (100%)
  static Future<(bool success, Map<String, dynamic>? paymentData, String message)> initFullPayment(int bookingId) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        return (false, null, 'Không tìm thấy token đăng nhập');
      }

      print('💰 Initializing full payment for booking $bookingId');
      
      final response = await http.post(
        Uri.parse('$baseUrl/payments/init-full'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'idDatPhong': bookingId}),
      );

      print('📡 Init full payment API response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        print('📄 Init full payment response: ${response.body}');
        
        if (json['success'] == true) {
          return (true, Map<String, dynamic>.from(json['data'] ?? {}), json['message']?.toString() ?? 'Khởi tạo thanh toán thành công');
        }
      }
      
      final json = jsonDecode(response.body);
      return (false, null, json['message']?.toString() ?? 'Khởi tạo thanh toán thất bại');
    } catch (e) {
      print('❌ Error initializing full payment: $e');
      return (false, null, 'Lỗi kết nối: ${e.toString()}');
    }
  }

  // Initialize payment - Deposit 30%
  static Future<(bool success, Map<String, dynamic>? paymentData, String message)> initDepositPayment(int bookingId) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        return (false, null, 'Không tìm thấy token đăng nhập');
      }

      print('💰 Initializing deposit payment for booking $bookingId');
      
      final response = await http.post(
        Uri.parse('$baseUrl/payments/init-deposit-30'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'idDatPhong': bookingId}),
      );

      print('📡 Init deposit payment API response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        print('📄 Init deposit payment response: ${response.body}');
        
        if (json['success'] == true) {
          return (true, Map<String, dynamic>.from(json['data'] ?? {}), json['message']?.toString() ?? 'Khởi tạo thanh toán cọc thành công');
        }
      }
      
      final json = jsonDecode(response.body);
      return (false, null, json['message']?.toString() ?? 'Khởi tạo thanh toán cọc thất bại');
    } catch (e) {
      print('❌ Error initializing deposit payment: $e');
      return (false, null, 'Lỗi kết nối: ${e.toString()}');
    }
  }

  // Initialize payment - Supplement 70%
  static Future<(bool success, Map<String, dynamic>? paymentData, String message)> initSupplementPayment(int bookingId) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        return (false, null, 'Không tìm thấy token đăng nhập');
      }

      print('💰 Initializing supplement payment for booking $bookingId');
      
      final response = await http.post(
        Uri.parse('$baseUrl/payments/init-supplement-70'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'idDatPhong': bookingId}),
      );

      print('📡 Init supplement payment API response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        print('📄 Init supplement payment response: ${response.body}');
        
        if (json['success'] == true) {
          return (true, Map<String, dynamic>.from(json['data'] ?? {}), json['message']?.toString() ?? 'Khởi tạo thanh toán bổ sung thành công');
        }
      }
      
      final json = jsonDecode(response.body);
      return (false, null, json['message']?.toString() ?? 'Khởi tạo thanh toán bổ sung thất bại');
    } catch (e) {
      print('❌ Error initializing supplement payment: $e');
      return (false, null, 'Lỗi kết nối: ${e.toString()}');
    }
  }

  // Get detailed revenue reports
  static Future<(bool success, List<Map<String, dynamic>>? reports, int totalItems, String message)> getDetailedRevenueReports({
    DateTime? fromDate,
    DateTime? toDate,
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        return (false, null, 0, 'Không tìm thấy token đăng nhập');
      }

      final params = <String, String>{
        'page': page.toString(),
        'pageSize': pageSize.toString(),
      };
      
      if (fromDate != null) {
        params['fromDate'] = fromDate.toIso8601String().split('T')[0];
      }
      if (toDate != null) {
        params['toDate'] = toDate.toIso8601String().split('T')[0];
      }

      print('📊 Loading detailed revenue reports from API with params: $params');
      
      final uri = Uri.parse('$baseUrl/owner/revenue/detailed').replace(queryParameters: params);
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('📡 Detailed revenue reports API response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        print('📄 Detailed revenue reports response: ${response.body}');
        
        if (json['success'] == true) {
          final data = json['data'];
          List<Map<String, dynamic>> reports = [];
          int totalItems = 0;
          
          if (data is Map) {
            if (data['items'] is List) {
              reports = List<Map<String, dynamic>>.from(data['items']);
            }
            totalItems = data['total'] ?? 0;
          } else if (data is List) {
            reports = List<Map<String, dynamic>>.from(data);
            totalItems = reports.length;
          }
          
          return (true, reports, totalItems, json['message']?.toString() ?? 'Tải thành công');
        }
      }
      
      return (false, null, 0, 'API trả về lỗi: ${response.statusCode}');
    } catch (e) {
      print('❌ Error loading detailed revenue reports: $e');
      return (false, null, 0, 'Lỗi kết nối: ${e.toString()}');
    }
  }

  // Get today's check-in/check-out activities
  static Future<(bool success, Map<String, dynamic>? activities, String message)> getTodayActivities({
    DateTime? date,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        return (false, null, 'Không tìm thấy token đăng nhập');
      }

      final params = <String, String>{};
      if (date != null) {
        params['date'] = date.toIso8601String().split('T')[0];
      }

      final uri = Uri.parse('$baseUrl/owner/today-activities').replace(queryParameters: params);
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['success'] == true) {
          return (
            true,
            Map<String, dynamic>.from(json['data'] ?? {
              'checkIns': [],
              'checkOuts': [],
              'totalCheckIns': 0,
              'totalCheckOuts': 0,
            }),
            json['message']?.toString() ?? 'Tải thành công',
          );
        }
      }

      return (false, null, 'API trả về lỗi: ${response.statusCode}');
    } catch (e) {
      return (false, null, 'Lỗi kết nối: ${e.toString()}');
    }
  }
}