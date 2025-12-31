import 'package:hotel_booking_app/config/api_config.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hotel_booking_app/services/token_storage.dart';
import 'package:hotel_booking_app/services/owner_service.dart';
import 'add_edit_accommodation_screen.dart';
import 'room_management_screen.dart';

class OwnerAccommodationsScreen extends StatefulWidget {
  const OwnerAccommodationsScreen({Key? key}) : super(key: key);

  @override
  State<OwnerAccommodationsScreen> createState() => _OwnerAccommodationsScreenState();
}

class _OwnerAccommodationsScreenState extends State<OwnerAccommodationsScreen> {
  bool _isLoading = true;
  List<dynamic> _accommodations = [];
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'all'; // all, active, inactive

  @override
  void initState() {
    super.initState();
    _loadAccommodations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAccommodations() async {
    setState(() => _isLoading = true);
    
    final (success, accommodations, message) = await OwnerService.getOwnerAccommodations();
    
    if (success && accommodations != null) {
      setState(() {
        _accommodations = accommodations;
        _isLoading = false;
      });
    } else {
      // Show error and use fallback mock data
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi tải dữ liệu: $message. Hiển thị dữ liệu mẫu.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      
      // Fallback with mock data
      setState(() {
        _accommodations = [
          {
            'id': 1,
            'name': 'Khách sạn Hoa Hồng',
            'address': '123 Đường Lê Lợi, Q1, TP.HCM',
            'phone': '028-1234567',
            'email': 'contact@hotelHoaHong.com',
            'totalRooms': 50,
            'availableRooms': 32,
            'occupiedRooms': 18,
            'isActive': true,
            'status': 'Đang hoạt động',
            'image': null,
            'rating': 4.1,
            'totalReviews': 87
          },
          {
            'id': 2,
            'name': 'Resort XYZ',
            'address': '456 Bãi biển Mỹ Khê, Đà Nẵng',
            'phone': '0236-987654',
            'email': 'info@resortXYZ.com',
            'totalRooms': 30,
            'availableRooms': 25,
            'occupiedRooms': 5,
            'isActive': false,
            'status': 'Tạm khóa',
            'image': null,
            'rating': 4.2,
            'totalReviews': 64
          }
        ];
        _isLoading = false;
      });
    }
  }

  List<dynamic> get filteredAccommodations {
    if (_accommodations.isEmpty) return [];
    
    return _accommodations.where((accommodation) {
      // Text search filter
      final name = (accommodation['name'] ?? '').toString().toLowerCase();
      final address = (accommodation['address'] ?? '').toString().toLowerCase();
      final query = _searchQuery.toLowerCase();
      final matchesSearch = _searchQuery.isEmpty || name.contains(query) || address.contains(query);
      
      // Status filter
      final isActive = accommodation['isActive'] ?? true;
      final matchesStatus = _statusFilter == 'all' || 
                           (_statusFilter == 'active' && isActive) || 
                           (_statusFilter == 'inactive' && !isActive);
      
      return matchesSearch && matchesStatus;
    }).toList();
  }

  Future<void> _deleteAccommodation(int accommodationId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa cơ sở'),
        content: const Text('Bạn có chắc chắn muốn xóa cơ sở này?\nHành động này không thể hoàn tác.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final token = await TokenStorage.getToken();
      final response = await http.delete(
        Uri.parse('${ApiConfig.apiBase}/cosoluutru/$accommodationId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Xóa cơ sở thành công!'),
              backgroundColor: Colors.green,
            ),
          );
          _loadAccommodations();
          return;
        }
      }
      
      throw Exception('Không thể xóa cơ sở');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _toggleAccommodationStatus(int accommodationId, bool currentIsActive) async {
    final newStatus = !currentIsActive;
    final statusText = newStatus ? 'kích hoạt' : 'tạm khóa';
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${newStatus ? 'Kích hoạt' : 'Tạm khóa'} cơ sở'),
        content: Text('Bạn có chắc chắn muốn $statusText cơ sở này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: newStatus ? Colors.green : Colors.orange,
            ),
            child: Text(newStatus ? 'Kích hoạt' : 'Tạm khóa'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final (success, message) = await OwnerService.toggleAccommodationStatus(accommodationId, newStatus);
    
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: newStatus ? Colors.green : Colors.orange,
        ),
      );
      _loadAccommodations();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi: $message'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _navigateToAddEdit({Map<String, dynamic>? accommodation}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddEditAccommodationScreen(
          accommodation: accommodation,
          isEdit: accommodation != null,
        ),
      ),
    );
    
    if (result == true) {
      _loadAccommodations();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToAddEdit(),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        child: const Icon(Icons.add_rounded),
        tooltip: 'Thêm cơ sở mới',
      ),
      body: Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.background,
            theme.brightness == Brightness.dark 
                ? const Color(0xFF1E293B) 
                : const Color(0xFFF1F5F9),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        children: [
          // Header with Search
          Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Title
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary,
                        theme.colorScheme.secondary,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.primary.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.business_rounded,
                        color: theme.colorScheme.onPrimary,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Quản lý cơ sở',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _loadAccommodations,
                        icon: Icon(
                          Icons.refresh_rounded,
                          color: theme.colorScheme.onPrimary,
                        ),
                      ),
                      IconButton(
                        onPressed: () => _navigateToAddEdit(),
                        icon: Icon(
                          Icons.add_rounded,
                          color: theme.colorScheme.onPrimary,
                        ),
                        tooltip: 'Thêm cơ sở mới',
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Search Bar
                Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Tìm kiếm cơ sở...',
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                              icon: Icon(
                                Icons.clear_rounded,
                                color: theme.colorScheme.onSurface.withOpacity(0.6),
                              ),
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Status Filter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Text(
                  'Trạng thái:',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip(
                          'Tất cả',
                          'all',
                          Icons.all_inclusive_rounded,
                          theme,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          'Đang hoạt động',
                          'active',
                          Icons.check_circle_rounded,
                          theme,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          'Tạm khóa',
                          'inactive',
                          Icons.pause_circle_rounded,
                          theme,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Accommodations List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredAccommodations.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _loadAccommodations,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: filteredAccommodations.length,
                          itemBuilder: (context, index) {
                            final accommodation = filteredAccommodations[index];
                            return _buildAccommodationCard(accommodation);
                          },
                        ),
                      ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final theme = Theme.of(context);
    
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.business_outlined,
              size: 64,
              color: theme.colorScheme.primary.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isEmpty 
                ? 'Chưa có cơ sở nào'
                : 'Không tìm thấy cơ sở phù hợp',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          if (_searchQuery.isNotEmpty) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                });
              },
              child: const Text('Xóa bộ lọc'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAccommodationCard(Map<String, dynamic> accommodation) {
    final theme = Theme.of(context);
    final isActive = accommodation['isActive'] ?? true;
    final status = isActive ? 'Đang hoạt động' : 'Tạm khóa';
    final totalRooms = accommodation['totalRooms'] ?? 0;
    final occupiedRooms = accommodation['occupiedRooms'] ?? 0;
    final occupancyRate = totalRooms > 0 
        ? (occupiedRooms / totalRooms * 100).round()
        : 0;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header with Image/Icon and Basic Info
          Container(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary,
                        theme.colorScheme.secondary,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.business_rounded,
                    color: theme.colorScheme.onPrimary,
                    size: 40,
                  ),
                ),
                
                const SizedBox(width: 16),
                
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              accommodation['name'] ?? 'N/A',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _toggleAccommodationStatus(
                              accommodation['id'],
                              isActive,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isActive 
                                    ? Colors.green.withOpacity(0.1)
                                    : Colors.orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isActive ? Colors.green : Colors.orange,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isActive ? Icons.check_circle : Icons.pause_circle,
                                    size: 14,
                                    color: isActive ? Colors.green : Colors.orange,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    status,
                                    style: TextStyle(
                                      color: isActive ? Colors.green : Colors.orange,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 8),
                      
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_rounded,
                            size: 16,
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              accommodation['address'] ?? 'N/A',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurface.withOpacity(0.7),
                              ),
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 4),
                      
                      if (accommodation['rating'] != null) ...[
                        Row(
                          children: [
                            Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: Colors.amber,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${accommodation['rating']} (${accommodation['totalReviews']} đánh giá)',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface.withOpacity(0.6),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Statistics Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: theme.colorScheme.background.withOpacity(0.5),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Tổng phòng',
                    '${accommodation['totalRooms'] ?? 0}',
                    Icons.meeting_room_rounded,
                    const Color(0xFF3B82F6),
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Phòng trống',
                    '${accommodation['availableRooms'] ?? 0}',
                    Icons.check_circle_rounded,
                    const Color(0xFF10B981),
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Đang sử dụng',
                    '${accommodation['occupiedRooms'] ?? 0}',
                    Icons.person_rounded,
                    const Color(0xFFF59E0B),
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Tỷ lệ lấp đầy',
                    '$occupancyRate%',
                    Icons.analytics_rounded,
                    const Color(0xFF8B5CF6),
                  ),
                ),
              ],
            ),
          ),
          
          // Contact Info and Actions
          Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            Icons.phone_rounded,
                            size: 16,
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            accommodation['phone'] ?? 'N/A',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            Icons.email_rounded,
                            size: 16,
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              accommodation['email'] ?? 'N/A',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurface.withOpacity(0.8),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // Status toggle section
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.outline.withOpacity(0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.toggle_on,
                        color: theme.colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Trạng thái hoạt động',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Switch(
                        value: isActive,
                        onChanged: (value) => _toggleAccommodationStatus(
                          accommodation['id'],
                          isActive,
                        ),
                        activeColor: Colors.green,
                        inactiveThumbColor: Colors.orange,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                
                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _manageRooms(accommodation),
                        icon: const Icon(Icons.meeting_room_rounded),
                        label: const Text('Phòng'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _navigateToAddEdit(accommodation: accommodation),
                        icon: const Icon(Icons.edit_rounded),
                        label: const Text('Sửa'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 50,
                      child: ElevatedButton(
                        onPressed: () => _deleteAccommodation(accommodation['id']),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Icon(Icons.delete_rounded, size: 18),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    final theme = Theme.of(context);
    
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.6),
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, String value, IconData icon, ThemeData theme) {
    final isSelected = _statusFilter == value;
    return FilterChip(
      selected: isSelected,
      onSelected: (_) {
        setState(() {
          _statusFilter = value;
        });
      },
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: isSelected
                ? theme.colorScheme.onPrimary
                : theme.colorScheme.primary,
          ),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
      backgroundColor: theme.colorScheme.surface,
      selectedColor: theme.colorScheme.primary,
      checkmarkColor: theme.colorScheme.onPrimary,
      labelStyle: TextStyle(
        color: isSelected
            ? theme.colorScheme.onPrimary
            : theme.colorScheme.onSurface,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.outline.withOpacity(0.3),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    );
  }

  void _manageRooms(Map<String, dynamic> accommodation) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RoomManagementScreen(
          accommodation: accommodation,
        ),
      ),
    );
  }
}