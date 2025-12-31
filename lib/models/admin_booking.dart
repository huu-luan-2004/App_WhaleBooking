import 'package:flutter/material.dart';

class AdminBooking {
  final int id;
  final String maGiaoDich;
  final String tenKhachHang;
  final String emailKhachHang;
  final String? soDienThoaiKhachHang;
  final String tenCoSo;
  final String tenPhong;
  final DateTime ngayCheckIn;
  final DateTime ngayCheckOut;
  final int soNgay;
  final double tongTien;
  final String trangThai; // Can be int (0,1,4,5,6) or String ("CHO_XAC_NHAN", etc)
  final String? ghiChu;
  final DateTime ngayTao;
  final int khachHangId;
  final int coSoId;
  final int phongId;

  const AdminBooking({
    required this.id,
    required this.maGiaoDich,
    required this.tenKhachHang,
    required this.emailKhachHang,
    this.soDienThoaiKhachHang,
    required this.tenCoSo,
    required this.tenPhong,
    required this.ngayCheckIn,
    required this.ngayCheckOut,
    required this.soNgay,
    required this.tongTien,
    required this.trangThai,
    this.ghiChu,
    required this.ngayTao,
    required this.khachHangId,
    required this.coSoId,
    required this.phongId,
  });

  factory AdminBooking.fromJson(Map<String, dynamic> json) {
    return AdminBooking(
      id: json['id'] ?? 0,
      maGiaoDich: 'DP${json['id'] ?? DateTime.now().millisecondsSinceEpoch}',
      tenKhachHang: 'Khách hàng #${json['idNguoiDung'] ?? '?'}',
      emailKhachHang: '', // Sẽ cần API riêng để lấy thông tin chi tiết
      tenCoSo: 'Cơ sở #${json['idPhong'] ?? '?'}', // Tạm thời dùng room ID
      tenPhong: 'Phòng ${json['idPhong'] ?? '?'}',
      ngayCheckIn: DateTime.tryParse(json['ngayNhanPhong'] ?? '') ?? DateTime.now(),
      ngayCheckOut: DateTime.tryParse(json['ngayTraPhong'] ?? '') ?? DateTime.now().add(Duration(days: 1)),
      soNgay: _calculateDays(json['ngayNhanPhong'], json['ngayTraPhong']),
      tongTien: (json['tongTien'] ?? 0).toDouble(),
      trangThai: (json['trangThai'] ?? 'CHO_XAC_NHAN').toString(),
      ghiChu: json['ghiChu'],
      ngayTao: DateTime.tryParse(json['ngayDat'] ?? '') ?? DateTime.now(),
      khachHangId: json['idNguoiDung'] ?? 0,
      coSoId: 0, // Sẽ cần API riêng để mapping
      phongId: json['idPhong'] ?? 0,
    );
  }
  
  static int _calculateDays(String? checkIn, String? checkOut) {
    if (checkIn == null || checkOut == null) return 1;
    
    final startDate = DateTime.tryParse(checkIn);
    final endDate = DateTime.tryParse(checkOut);
    
    if (startDate == null || endDate == null) return 1;
    
    return endDate.difference(startDate).inDays;
  }

  String get displayStatus {
    switch (trangThai) {
      case '1': // Đã xác nhận
        return 'Đã xác nhận';
      case '2': // Đã cọc
        return 'Đã cọc';
      case '3': // Đã hủy (possible)
      case '6': // Đã hủy
      case '7': // Đã hủy (possible)
        return 'Đã hủy';
      case '4': // Đã thanh toán đủ
        return 'Đã thanh toán đủ';
      case '5': // Hoàn thành
        return 'Hoàn thành';
      case 'DA_XAC_NHAN':
        return 'Đã xác nhận';
      case 'DA_COC':
      case 'DEPOSITED':
        return 'Đã cọc';
      case 'DA_THANH_TOAN':
      case 'FULLY_PAID':
        return 'Đã thanh toán đủ';
      case 'HOAN_THANH':
        return 'Hoàn thành';
      case 'DA_HUY':
      case 'CANCELLED':
      case 'HUY':
        return 'Đã hủy';
      default:
        return 'Trạng thái $trangThai';
    }
  }

  Color get statusColor {
    switch (trangThai) {
      case '1':
      case 'DA_XAC_NHAN':
        return const Color(0xFF2196F3); // Blue - Đã xác nhận
      case '2':
      case 'DA_COC':
      case 'DEPOSITED':
        return const Color(0xFFFF9800); // Orange - Đã cọc
      case '4':
      case 'DA_THANH_TOAN':
      case 'FULLY_PAID':
        return const Color(0xFF4CAF50); // Green - Đã thanh toán đủ
      case '5':
      case 'HOAN_THANH':
        return const Color(0xFF4CAF50); // Green - Hoàn thành
      case '3':
      case '6':
      case '7':
      case 'DA_HUY':
      case 'CANCELLED':
      case 'HUY':
        return const Color(0xFF9E9E9E); // Grey - Đã hủy
      default:
        return const Color(0xFF9E9E9E); // Grey
    }
  }

  bool get canCancel => trangThai == 'CHO_XAC_NHAN' || trangThai == 'DA_XAC_NHAN' || trangThai == 'YEU_CAU_HUY';
  bool get canUpdateStatus => trangThai != 'DA_HUY' && trangThai != 'HOAN_THANH';
  bool get isActive => trangThai != 'DA_HUY';
}