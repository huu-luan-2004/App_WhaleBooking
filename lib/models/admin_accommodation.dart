import 'package:flutter/material.dart';

class AdminAccommodation {
  final int id;
  final String tenCoSo;
  final String diaChi;
  final String? moTa;
  final String trangThai; // "Chờ duyệt", "Đã duyệt", "Từ chối"
  final String? lyDoTuChoi;
  final int chuCoSoId;
  final String? tenChuCoSo;
  final DateTime ngayTao;
  final DateTime? ngayDuyet;
  final List<String> anhCoSo;

  const AdminAccommodation({
    required this.id,
    required this.tenCoSo,
    required this.diaChi,
    this.moTa,
    required this.trangThai,
    this.lyDoTuChoi,
    required this.chuCoSoId,
    this.tenChuCoSo,
    required this.ngayTao,
    this.ngayDuyet,
    required this.anhCoSo,
  });

  static String _mapStatus(dynamic status) {
    if (status == null) return 'Chờ duyệt';
    
    String statusStr = status.toString();
    
    // Handle numeric status codes
    switch (statusStr) {
      case '0':
        return 'Chờ duyệt';
      case '1':
        return 'Đã duyệt';
      case '2':
        return 'Từ chối';
    }
    
    // Handle string status
    String lowerStatus = statusStr.toLowerCase();
    if (lowerStatus == 'daduyệt' || lowerStatus == 'daduyet' || 
        lowerStatus.contains('duyệt') || lowerStatus.contains('approved') || lowerStatus == 'active') {
      return 'Đã duyệt';
    } else if (lowerStatus == 'choduyệt' || lowerStatus == 'choduyet' ||
               lowerStatus.contains('chờ') || lowerStatus.contains('pending') || lowerStatus == 'waiting') {
      return 'Chờ duyệt';
    } else if (lowerStatus == 'tuchoi' || lowerStatus.contains('từ chối') || 
               lowerStatus.contains('rejected') || lowerStatus == 'rejected') {
      return 'Từ chối';
    }
    
    return statusStr; // Return original if no match
  }

  factory AdminAccommodation.fromJson(Map<String, dynamic> json) {
    // Handle diaChi - can be object or string
    String diaChiText = '';
    final diaChiField = json['DiaChi'] ?? json['diaChi'] ?? json['address'];
    if (diaChiField is Map<String, dynamic>) {
      // If diaChi is an object, extract meaningful text
      final pho = diaChiField['Pho'] ?? diaChiField['pho'] ?? '';
      final phuong = diaChiField['Phuong'] ?? diaChiField['phuong'] ?? '';
      diaChiText = [pho, phuong].where((s) => s.toString().isNotEmpty).join(', ');
    } else if (diaChiField is String) {
      diaChiText = diaChiField;
    }

    return AdminAccommodation(
      id: json['Id'] ?? json['id'] ?? 0,
      tenCoSo: json['TenCoSo'] ?? json['tenCoSo'] ?? json['name'] ?? 'Chưa đặt tên',
      diaChi: diaChiText,
      moTa: json['MoTa'] ?? json['moTa'] ?? json['description'],
      trangThai: _mapStatus(json['TrangThaiDuyet'] ?? json['TrangThai'] ?? json['trangThaiDuyet'] ?? json['trangThai'] ?? json['status'] ?? 'Chờ duyệt'),
      lyDoTuChoi: json['LyDoTuChoi'] ?? json['lyDoTuChoi'] ?? json['rejectReason'],
      chuCoSoId: json['ChuCoSoId'] ?? json['chuCoSoId'] ?? json['ownerId'] ?? 0,
      tenChuCoSo: json['TenChuCoSo'] ?? json['tenChuCoSo'] ?? json['ownerName'],
      ngayTao: DateTime.tryParse(json['NgayTao'] ?? json['ngayTao'] ?? json['createdAt'] ?? '') ?? DateTime.now(),
      ngayDuyet: DateTime.tryParse(json['NgayDuyet'] ?? json['ngayDuyet'] ?? json['approvedAt'] ?? '') ?? null,
      anhCoSo: (json['AnhCoSo'] ?? json['anhCoSo'] ?? json['images'] ?? []) is List
          ? List<String>.from(json['AnhCoSo'] ?? json['anhCoSo'] ?? json['images'] ?? [])
          : <String>[],
    );
  }

  String get displayStatus {
    switch (trangThai) {
      case 'Chờ duyệt':
        return 'Chờ duyệt';
      case 'Đã duyệt':
        return 'Đã duyệt';
      case 'Từ chối':
        return 'Từ chối';
      default:
        return trangThai;
    }
  }

  Color get statusColor {
    switch (trangThai) {
      case 'Chờ duyệt':
        return const Color(0xFFFF9800); // Orange
      case 'Đã duyệt':
        return const Color(0xFF4CAF50); // Green
      case 'Từ chối':
        return const Color(0xFFF44336); // Red
      default:
        return const Color(0xFF9E9E9E); // Grey
    }
  }

  bool get isPending => trangThai == 'Chờ duyệt';
  bool get isApproved => trangThai == 'Đã duyệt';
  bool get isRejected => trangThai == 'Từ chối';
}