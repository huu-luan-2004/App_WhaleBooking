import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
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
