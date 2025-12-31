import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:hotel_booking_app/config/api_config.dart';
import 'token_storage.dart';

class PaymentInitData {
  final String transactionId; // maGiaoDich
  final String orderCode; // maDonHang
  final String redirectUrl;
  final String? fallbackUrl;
  PaymentInitData({
    required this.transactionId,
    required this.orderCode,
    required this.redirectUrl,
    this.fallbackUrl,
  });
}

class PaymentService {
  static String get _baseUrl => ApiConfig.apiBase;

  Future<double?> getDepositRate() async {
    try {
      final res = await http.get(Uri.parse('$_baseUrl/payments/config'), headers: {'Accept': 'application/json'});
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final json = jsonDecode(res.body);
        final data = (json is Map) ? (json['data'] ?? json) : null;
        final rate = (data is Map) ? data['depositRate'] : null;
        if (rate is num) return rate.toDouble();
        if (rate is String) return double.tryParse(rate);
      }
    } catch (_) {}
    return null;
  }

  // New direct init: server will create Booking after successful payment
  Future<(bool ok, PaymentInitData? data, String? message)> initDirectPayment({
    required int roomId,
    required DateTime checkIn,
    required DateTime checkOut,
    required int guests,
    required String contactName,
    required String contactPhone,
    num? totalPrice,
    String? holdToken,
    String? paymentMode,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) return (false, null, 'Thiếu phiên đăng nhập');

      final body = {
        // Align keys to backend flexibility
        'roomId': roomId,
        'RoomId': roomId,
        'idPhong': roomId,
        'IdPhong': roomId,
        'checkIn': checkIn.toIso8601String(),
        'CheckIn': checkIn.toIso8601String(),
        'ngayNhanPhong': checkIn.toIso8601String(),
        'NgayNhanPhong': checkIn.toIso8601String(),
        'checkOut': checkOut.toIso8601String(),
        'CheckOut': checkOut.toIso8601String(),
        'ngayTraPhong': checkOut.toIso8601String(),
        'NgayTraPhong': checkOut.toIso8601String(),
        if (totalPrice != null) 'TongTien': totalPrice,
        'guests': guests,
        'soKhach': guests,
        'contactName': contactName,
        'tenNguoiDat': contactName,
        'contactPhone': contactPhone,
        'soDienThoai': contactPhone,
        if (holdToken != null && holdToken.isNotEmpty) 'holdToken': holdToken,
        if (paymentMode != null && paymentMode.isNotEmpty) 'paymentMode': paymentMode,
      };

      final res = await http.post(
        Uri.parse('$_baseUrl/payments/init-direct'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );

      final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200 && json is Map && (json['success'] == true || json['data'] != null)) {
        final d = (json['data'] is Map) ? json['data'] : json;
        final tx = (d['maGiaoDich'] ?? d['transactionId'] ?? '').toString();
        final ord = (d['maDonHang'] ?? d['orderCode'] ?? '').toString();
        final redirect = (d['redirectUrl'] ?? d['url'] ?? '').toString();
        final fallback = (d['fallbackUrl'] ?? d['failUrl'])?.toString();
        if (redirect.isNotEmpty) {
          return (true, PaymentInitData(transactionId: tx, orderCode: ord, redirectUrl: redirect, fallbackUrl: fallback), null);
        }
      }
      final msg = (json is Map && json['message'] != null)
          ? json['message'].toString()
          : 'Khởi tạo thanh toán trực tiếp thất bại (${res.statusCode})';
      return (false, null, msg);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  // General init: backend enforces deposit/full via isCoc flag
  Future<(bool ok, PaymentInitData? data, String? message)> initGeneralPayment({
    required int roomId,
    required DateTime checkIn,
    required DateTime checkOut,
    required int guests,
    required String contactName,
    required String contactPhone,
    bool isCoc = false,
    num? totalPrice,
    String? holdToken,
  }) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) return (false, null, 'Thiếu phiên đăng nhập');

      final body = {
        'roomId': roomId,
        'idPhong': roomId,
        'checkIn': checkIn.toIso8601String(),
        'ngayNhanPhong': checkIn.toIso8601String(),
        'checkOut': checkOut.toIso8601String(),
        'ngayTraPhong': checkOut.toIso8601String(),
        'guests': guests,
        'soKhach': guests,
        'contactName': contactName,
        'tenNguoiDat': contactName,
        'contactPhone': contactPhone,
        'soDienThoai': contactPhone,
        'isCoc': isCoc,
        if (holdToken != null && holdToken.isNotEmpty) 'holdToken': holdToken,
        if (totalPrice != null) 'TongTien': totalPrice,
      };

      final res = await http.post(
        Uri.parse('$_baseUrl/payments/init'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );

      final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200 && json is Map && (json['success'] == true || json['data'] != null)) {
        final d = (json['data'] is Map) ? json['data'] : json;
        final tx = (d['maGiaoDich'] ?? d['transactionId'] ?? '').toString();
        final ord = (d['maDonHang'] ?? d['orderCode'] ?? '').toString();
        final redirect = (d['redirectUrl'] ?? d['url'] ?? '').toString();
        final fallback = (d['fallbackUrl'] ?? d['failUrl'])?.toString();
        if (redirect.isNotEmpty) {
          return (true, PaymentInitData(transactionId: tx, orderCode: ord, redirectUrl: redirect, fallbackUrl: fallback), null);
        }
      }
      final msg = (json is Map && json['message'] != null)
          ? json['message'].toString()
          : 'Khởi tạo thanh toán thất bại (${res.statusCode})';
      return (false, null, msg);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  // Legacy initPayment removed per new API design

  Future<(bool ok, PaymentInitData? data, String? message)> initFullPayment({
    required int bookingId,
  }) async {
    return _postSimpleInit('/payments/init-full', bookingId);
  }

  Future<(bool ok, PaymentInitData? data, String? message)> initDeposit30({
    required int bookingId,
  }) async {
    return _postSimpleInit('/payments/init-deposit-30', bookingId);
  }

  Future<(bool ok, PaymentInitData? data, String? message)> initSupplement70({
    required int bookingId,
  }) async {
    return _postSimpleInit('/payments/init-supplement-70', bookingId);
  }

  Future<(bool ok, PaymentInitData? data, String? message)> _postSimpleInit(
    String path,
    int bookingId,
  ) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) return (false, null, 'Thiếu phiên đăng nhập');
      final res = await http.post(
        Uri.parse('$_baseUrl$path'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
        body: jsonEncode({'idDatPhong': bookingId}),
      );
      // No fallback to legacy APIs; server must expose the new endpoints
      final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200 && json is Map && (json['success'] == true || json['data'] != null)) {
        final d = (json['data'] is Map) ? json['data'] : json;
        final tx = (d['maGiaoDich'] ?? d['transactionId'] ?? '').toString();
        final ord = (d['maDonHang'] ?? d['orderCode'] ?? '').toString();
        final redirect = (d['redirectUrl'] ?? d['url'] ?? '').toString();
        final fallback = (d['fallbackUrl'] ?? d['failUrl'])?.toString();
        if (redirect.isNotEmpty) {
          return (true, PaymentInitData(transactionId: tx, orderCode: ord, redirectUrl: redirect, fallbackUrl: fallback), null);
        }
      }
      final msg = (json is Map && json['message'] != null)
          ? json['message'].toString()
          : 'Khởi tạo thanh toán thất bại (${res.statusCode})';
      return (false, null, msg);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  Future<List<Map<String, dynamic>>> getBookingPayments(int bookingId) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) return [];
      final res = await http.get(
        Uri.parse('$_baseUrl/payments/booking/$bookingId'),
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

  // Forward VNPAY return parameters to backend confirm endpoint (for real devices)
  Future<(bool ok, Map<String, dynamic>? data, String? message)> vnpayConfirmFromUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      final params = <String, String>{};
      uri.queryParameters.forEach((k, v) {
        if (k.startsWith('vnp_')) params[k] = v;
      });
      if (params.isEmpty) return (false, null, 'Thiếu tham số vnp_*');
      return await vnpayConfirm(params);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  // New: let backend parse URL and confirm, returning booking id on success
  Future<(bool ok, Map<String, dynamic>? data, String? message)> vnpayConfirmFromRawUrl(String url) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) return (false, null, 'Thiếu phiên đăng nhập');
      final res = await http.post(
        Uri.parse('$_baseUrl/payments/vnpay-confirm-from-url'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
        body: jsonEncode({'url': url}),
      );
      final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200 && json is Map && (json['success'] == true || json['data'] != null)) {
        Map<String, dynamic>? data;
        final raw = (json['data'] ?? json);
        if (raw is Map) data = raw.cast<String, dynamic>();
        return (true, data, null);
      }
      final msg = (json is Map && json['message'] != null)
          ? json['message'].toString()
          : 'Xác nhận thanh toán thất bại (${res.statusCode})';
      return (false, null, msg);
    } catch (e) {
      return (false, null, e.toString());
    }
  }

  Future<(bool ok, Map<String, dynamic>? data, String? message)> vnpayConfirm(Map<String, String> vnpParams) async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) return (false, null, 'Thiếu phiên đăng nhập');

      final res = await http.post(
        Uri.parse('$_baseUrl/payments/vnpay-confirm'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
        body: jsonEncode(vnpParams),
      );
      final json = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      if (res.statusCode == 200 && json is Map && (json['success'] == true || json['data'] != null)) {
        final data = (json['data'] is Map) ? (json['data'] as Map).cast<String, dynamic>() : null;
        return (true, data, null);
      }
      final msg = (json is Map && json['message'] != null)
          ? json['message'].toString()
          : 'Xác nhận thanh toán thất bại (${res.statusCode})';
      return (false, null, msg);
    } catch (e) {
      return (false, null, e.toString());
    }
  }
}
