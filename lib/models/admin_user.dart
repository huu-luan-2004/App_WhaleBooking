import 'package:flutter/material.dart';

class AdminUser {
  final int id;
  final String hoTen;
  final String email;
  final String? soDienThoai;
  final String vaiTro;
  final String? anhDaiDien;
  final DateTime ngayTao;

  const AdminUser({
    required this.id,
    required this.hoTen,
    required this.email,
    this.soDienThoai,
    required this.vaiTro,
    this.anhDaiDien,
    required this.ngayTao,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    return AdminUser(
      id: json['id'] ?? 0,
      hoTen: json['hoTen'] ?? json['HoTen'] ?? json['ho_ten'] ?? json['fullName'] ?? 'Không xác định',
      email: json['email'] ?? '',
      soDienThoai: json['soDienThoai'] ?? json['SoDienThoai'] ?? json['phoneNumber'],
      vaiTro: json['vaiTro'] ?? json['trangThaiTaiKhoan'] ?? json['role'] ?? 'KhachHang',
      anhDaiDien: json['avatarUrl'] ?? json['anhDaiDien'],
      ngayTao: DateTime.now(), // Vì API không có ngày tạo
    );
  }

  String get displayRole {
    switch (vaiTro) {
      case 'Admin':
        return 'Quản trị viên';
      case 'ChuCoSo':
        return 'Chủ cơ sở';
      case 'KhachHang':
        return 'Khách hàng';
      case 'Bình thường':
        return 'Bình thường';
      default:
        return vaiTro;
    }
  }

  Color get roleColor {
    switch (vaiTro) {
      case 'Admin':
        return const Color(0xFFE91E63); // Pink
      case 'Bình thường':
        return const Color(0xFF4CAF50); // Green
      case 'ChuCoSo':
        return const Color(0xFF2196F3); // Blue
      case 'KhachHang':
        return const Color(0xFF4CAF50); // Green
      default:
        return const Color(0xFF9E9E9E); // Grey
    }
  }
}