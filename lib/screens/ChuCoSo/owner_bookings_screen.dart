import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hotel_booking_app/services/token_storage.dart';
import 'package:hotel_booking_app/services/owner_service.dart';
import 'package:intl/intl.dart';

class OwnerBookingsScreen extends StatefulWidget {
  const OwnerBookingsScreen({Key? key}) : super(key: key);

  @override
  State<OwnerBookingsScreen> createState() => _OwnerBookingsScreenState();
}

class _OwnerBookingsScreenState extends State<OwnerBookingsScreen> 
    with TickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  List<dynamic> _bookings = [];
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int? _selectedStatusFilter;

  final List<Map<String, dynamic>> _statusList = [
    {'id': null, 'name': 'Tất cả', 'color': Colors.grey},
    {'id': 1, 'name': 'Chờ thanh toán cọc', 'color': Color(0xFFF59E0B)},
    {'id': 2, 'name': 'Đã cọc', 'color': Color(0xFF3B82F6)},
    {'id': 3, 'name': 'Chờ check-in', 'color': Color(0xFF10B981)},
    {'id': 4, 'name': 'Đã thanh toán đầy đủ', 'color': Color(0xFF059669)},
    {'id': 5, 'name': 'Đã hủy phòng', 'color': Color(0xFFEF4444)},
    {'id': 6, 'name': 'Không đến', 'color': Color(0xFF6B7280)},
    {'id': 7, 'name': 'Đã nhận phòng', 'color': Color(0xFF8B5CF6)},
    {'id': 8, 'name': 'Hoàn tất', 'color': Color(0xFF06B6D4)},
    {'id': 9, 'name': 'Yêu cầu hủy', 'color': Color(0xFFEC4899)},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadBookings();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadBookings() async {
    setState(() => _isLoading = true);
    
    final (success, bookings, message) = await OwnerService.getOwnerBookings();
    
    if (success && bookings != null) {
      setState(() {
        _bookings = bookings;
        _isLoading = false;
      });
    } else {
      // Show error and use fallback mock data
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi tải dữ liệu đặt phòng: $message. Hiển thị dữ liệu mẫu.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      
      // Fallback with mock data
      setState(() {
        _bookings = [
          {
            'id': 1,
            'guestName': 'Nguyễn Văn A',
            'phone': '0901234567',
            'email': 'nguyenvana@email.com',
            'accommodationName': 'Khách sạn ABC',
            'roomName': 'Phòng VIP 101',
            'checkInDate': '2024-01-15',
            'checkOutDate': '2024-01-17',
            'totalAmount': 680000,
            'depositAmount': 200000,
            'statusId': 3,
            'createdAt': '2024-01-10T10:30:00Z',
            'nights': 2,
          },
          {
            'id': 2,
            'guestName': 'Trần Thị B',
            'phone': '0987654321',
            'email': 'tranthib@email.com',
            'accommodationName': 'Resort XYZ',
            'roomName': 'Suite Ocean View',
            'checkInDate': '2024-01-20',
            'checkOutDate': '2024-01-23',
            'totalAmount': 920000,
            'depositAmount': 300000,
            'statusId': 7,
            'createdAt': '2024-01-12T14:15:00Z',
            'nights': 3,
          }
        ];
        _isLoading = false;
      });
    }
  }

  List<dynamic> get filteredBookings {
    var filtered = _bookings;
    
    // Filter by status
    if (_selectedStatusFilter != null) {
      filtered = filtered.where((booking) => booking['statusId'] == _selectedStatusFilter).toList();
    }
    
    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((booking) {
        final guestName = (booking['guest']?['name'] ?? booking['guestName'])?.toString().toLowerCase() ?? '';
        final phone = (booking['guest']?['phone'] ?? booking['phone'])?.toString().toLowerCase() ?? '';
        final accommodationName = booking['accommodationName']?.toString().toLowerCase() ?? '';
        final query = _searchQuery.toLowerCase();
        
        return guestName.contains(query) || 
               phone.contains(query) || 
               accommodationName.contains(query);
      }).toList();
    }
    
    return filtered;
  }

  List<dynamic> get upcomingBookings {
    final now = DateTime.now();
    return filteredBookings.where((booking) {
      final checkInDate = DateTime.tryParse(booking['checkInDate'] ?? '');
      return checkInDate != null && checkInDate.isAfter(now);
    }).toList();
  }

  List<dynamic> get activeBookings {
    final now = DateTime.now();
    return filteredBookings.where((booking) {
      final checkInDate = DateTime.tryParse(booking['checkInDate'] ?? '');
      final checkOutDate = DateTime.tryParse(booking['checkOutDate'] ?? '');
      return checkInDate != null && 
             checkOutDate != null && 
             checkInDate.isBefore(now) && 
             checkOutDate.isAfter(now);
    }).toList();
  }

  List<dynamic> get pastBookings {
    final now = DateTime.now();
    return filteredBookings.where((booking) {
      final checkOutDate = DateTime.tryParse(booking['checkOutDate'] ?? '');
      return checkOutDate != null && checkOutDate.isBefore(now);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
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
          // Header
          Container(
            padding: const EdgeInsets.all(12),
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
                        Icons.book_online_rounded,
                        color: theme.colorScheme.onPrimary,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Quản lý đặt phòng',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      IconButton(
                        onPressed: _loadBookings,
                        icon: Icon(
                          Icons.refresh_rounded,
                          color: theme.colorScheme.onPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Search and Filter Row
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 8,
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
                            hintText: 'Tìm kiếm...',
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
                    ),
                    const SizedBox(width: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: PopupMenuButton<int?>(
                        icon: Icon(
                          Icons.filter_list_rounded,
                          color: theme.colorScheme.primary,
                        ),
                        onSelected: (value) {
                          setState(() {
                            _selectedStatusFilter = value;
                          });
                        },
                        itemBuilder: (context) {
                          return _statusList.map((status) {
                            return PopupMenuItem<int?>(
                              value: status['id'],
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: status['color'],
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      status['name'],
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Tab Bar
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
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
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.secondary,
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: theme.colorScheme.onSurface.withOpacity(0.6),
              labelStyle: const TextStyle(fontWeight: FontWeight.w600),
              tabs: [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.schedule_rounded, size: 14),
                      const SizedBox(width: 2),
                      Flexible(child: Text('Sắp tới', overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.hotel_rounded, size: 14),
                      const SizedBox(width: 2),
                      Flexible(child: Text('Đang diễn ra', overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.history_rounded, size: 14),
                      const SizedBox(width: 2),
                      Flexible(child: Text('Hoàn tất', overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Tab Views
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildBookingsList(upcomingBookings, 'Không có đặt phòng sắp tới'),
                      _buildBookingsList(activeBookings, 'Không có đặt phòng đang diễn ra'),
                      _buildBookingsList(pastBookings, 'Không có đặt phòng đã hoàn tất'),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingsList(List<dynamic> bookings, String emptyMessage) {
    if (bookings.isEmpty) {
      return _buildEmptyState(emptyMessage);
    }

    return RefreshIndicator(
      onRefresh: _loadBookings,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: bookings.length,
        itemBuilder: (context, index) {
          final booking = bookings[index];
          return _buildBookingCard(booking);
        },
      ),
    );
  }

  Widget _buildEmptyState(String message) {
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
              Icons.book_online_outlined,
              size: 64,
              color: theme.colorScheme.primary.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingCard(Map<String, dynamic> booking) {
    final theme = Theme.of(context);
    final status = _getStatusInfo(booking['statusId']);
    final checkInDate = DateTime.tryParse(booking['checkInDate'] ?? '');
    final checkOutDate = DateTime.tryParse(booking['checkOutDate'] ?? '');
    final createdDate = DateTime.tryParse(booking['createdAt'] ?? '');
    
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
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: status['color'].withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.book_online_rounded,
                    color: status['color'],
                    size: 24,
                  ),
                ),
                
                const SizedBox(width: 16),
                
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking['guest']?['name'] ?? booking['guestName'] ?? 'N/A',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        booking['accommodationName'] ?? 'N/A',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
                
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    constraints: const BoxConstraints(maxWidth: 120),
                    decoration: BoxDecoration(
                      color: status['color'].withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: status['color']),
                    ),
                    child: Text(
                      status['name'],
                      style: TextStyle(
                        color: status['color'],
                        fontWeight: FontWeight.w600,
                        fontSize: 10,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Details
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.background.withOpacity(0.5),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildDetailRow(
                        Icons.meeting_room_rounded,
                        'Phòng',
                        booking['room']?['name'] ?? booking['roomName'] ?? 'N/A',
                      ),
                    ),
                    Expanded(
                      child: _buildDetailRow(
                        Icons.nights_stay_rounded,
                        'Số đêm',
                        '${booking['nights'] ?? 0} đêm',
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                Row(
                  children: [
                    Expanded(
                      child: _buildDetailRow(
                        Icons.login_rounded,
                        'Nhận phòng',
                        checkInDate != null 
                            ? DateFormat('dd/MM/yyyy').format(checkInDate)
                            : 'N/A',
                      ),
                    ),
                    Expanded(
                      child: _buildDetailRow(
                        Icons.logout_rounded,
                        'Trả phòng',
                        checkOutDate != null 
                            ? DateFormat('dd/MM/yyyy').format(checkOutDate)
                            : 'N/A',
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                Row(
                  children: [
                    Expanded(
                      child: _buildDetailRow(
                        Icons.phone_rounded,
                        'Điện thoại',
                        booking['guest']?['phone'] ?? booking['phone'] ?? 'N/A',
                      ),
                    ),
                    Expanded(
                      child: _buildDetailRow(
                        Icons.schedule_rounded,
                        'Ngày đặt',
                        createdDate != null 
                            ? DateFormat('dd/MM/yyyy').format(createdDate)
                            : 'N/A',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Payment Info
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF10B981).withOpacity(0.1),
                          const Color(0xFF10B981).withOpacity(0.05),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tổng tiền',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                        Text(
                          NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(booking['totalAmount'] ?? 0),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF10B981),
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF3B82F6).withOpacity(0.1),
                          const Color(0xFF3B82F6).withOpacity(0.05),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tiền cọc',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                        Text(
                          NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(booking['depositAmount'] ?? 0),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF3B82F6),
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Payment Actions
          if (booking['statusId'] == 1 || booking['statusId'] == 2) // Chờ thanh toán or Đã cọc
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Thao tác thanh toán',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (booking['statusId'] == 1) // Chờ thanh toán cọc
                    Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _initDepositPayment(booking['id']),
                            icon: const Icon(Icons.account_balance_wallet, size: 16),
                            label: const Text('Cọc 30%', overflow: TextOverflow.ellipsis),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF59E0B),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _initFullPayment(booking['id']),
                            icon: const Icon(Icons.credit_card, size: 16),
                            label: const Text('Đủ 100%', overflow: TextOverflow.ellipsis),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (booking['statusId'] == 2) // Đã cọc -> Thanh toán 70% còn lại
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _initSupplementPayment(booking['id']),
                        icon: const Icon(Icons.payment, size: 16),
                        label: const Text('Trả 70% còn lại', overflow: TextOverflow.ellipsis),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3B82F6),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => _viewBookingPayments(booking['id']),
                    icon: const Icon(Icons.history, size: 16),
                    label: const Text('Xem lịch sử thanh toán'),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    final theme = Theme.of(context);
    
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: theme.colorScheme.onSurface.withOpacity(0.6),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Map<String, dynamic> _getStatusInfo(int? statusId) {
    final status = _statusList.firstWhere(
      (s) => s['id'] == statusId,
      orElse: () => _statusList.last,
    );
    return status;
  }

  // Payment Methods
  Future<void> _initDepositPayment(int bookingId) async {
    final (success, paymentData, message) = await OwnerService.initDepositPayment(bookingId);
    
    if (success && paymentData != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Khởi tạo thanh toán cọc thành công!'),
          backgroundColor: Colors.green,
        ),
      );
      // Handle payment URL or process
      print('Payment URL: ${paymentData['paymentUrl']}');
      _loadBookings(); // Refresh data
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi: $message'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _initFullPayment(int bookingId) async {
    final (success, paymentData, message) = await OwnerService.initFullPayment(bookingId);
    
    if (success && paymentData != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Khởi tạo thanh toán đầy đủ thành công!'),
          backgroundColor: Colors.green,
        ),
      );
      // Handle payment URL or process
      print('Payment URL: ${paymentData['paymentUrl']}');
      _loadBookings(); // Refresh data
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi: $message'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _initSupplementPayment(int bookingId) async {
    final (success, paymentData, message) = await OwnerService.initSupplementPayment(bookingId);
    
    if (success && paymentData != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Khởi tạo thanh toán bổ sung thành công!'),
          backgroundColor: Colors.green,
        ),
      );
      // Handle payment URL or process
      print('Payment URL: ${paymentData['paymentUrl']}');
      _loadBookings(); // Refresh data
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi: $message'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _viewBookingPayments(int bookingId) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    final (success, transactions, message) = await OwnerService.getBookingPayments(bookingId);
    
    Navigator.pop(context); // Close loading dialog
    
    if (success && transactions != null) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Lịch sử thanh toán'),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: transactions.isEmpty 
              ? const Text('Chưa có giao dịch nào.')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: transactions.length,
                  itemBuilder: (context, index) {
                    final transaction = transactions[index];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          Icons.payment,
                          color: transaction['trangThai'] == 'Thành công' 
                            ? Colors.green 
                            : Colors.orange,
                        ),
                        title: Text('${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(transaction['soTien'] ?? 0)}',
                                     overflow: TextOverflow.ellipsis,
                                     maxLines: 1),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('${transaction['loaiGiaoDich'] ?? 'N/A'}',
                                 overflow: TextOverflow.ellipsis,
                                 maxLines: 1),
                            Text('${transaction['ngayGiaoDich'] ?? 'N/A'}',
                                 overflow: TextOverflow.ellipsis,
                                 maxLines: 1),
                          ],
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: (transaction['trangThai'] == 'Thành công' 
                              ? Colors.green 
                              : Colors.orange).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${transaction['trangThai'] ?? 'N/A'}',
                            style: TextStyle(
                              color: transaction['trangThai'] == 'Thành công' 
                                ? Colors.green 
                                : Colors.orange,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ),
                    );
                  },
                ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Đóng'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi tải lịch sử thanh toán: $message'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}