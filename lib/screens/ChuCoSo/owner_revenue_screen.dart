import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hotel_booking_app/services/token_storage.dart';
import 'package:hotel_booking_app/services/owner_service.dart';

class OwnerRevenueScreen extends StatefulWidget {
  const OwnerRevenueScreen({Key? key}) : super(key: key);

  @override
  State<OwnerRevenueScreen> createState() => _OwnerRevenueScreenState();
}

class _OwnerRevenueScreenState extends State<OwnerRevenueScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  String _selectedPeriod = 'month';
  DateTime? _fromDate;
  DateTime? _toDate;
  bool _isLoading = false;
  Map<String, dynamic>? _revenueData;
  List<dynamic> _detailedReports = [];
  int _currentPage = 1;
  final int _pageSize = 20;
  int _totalItems = 0;
  // Today activities
  Map<String, dynamic>? _todayActivities;
  DateTime _activitiesDate = DateTime.now();
  // Mock flags
  bool _usingMockRevenue = false;
  bool _usingMockDetailed = false;
  
  final _currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _initializeDateRange();
    _loadRevenueStats();
  }

  void _initializeDateRange() {
    final now = DateTime.now();
    if (_selectedPeriod == 'month') {
      _fromDate = DateTime(now.year, now.month, 1);
      _toDate = DateTime(now.year, now.month + 1, 0);
    } else if (_selectedPeriod == 'week') {
      final weekday = now.weekday;
      _fromDate = now.subtract(Duration(days: weekday - 1));
      _toDate = now.add(Duration(days: 7 - weekday));
    } else {
      _fromDate = DateTime(now.year, now.month, now.day);
      _toDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
    }
  }

  Future<void> _loadRevenueStats() async {
    setState(() => _isLoading = true);
    
    final (success, revenueData, message) = await OwnerService.getOwnerRevenue(
      period: _selectedPeriod,
      fromDate: _fromDate,
      toDate: _toDate,
    );
    
    if (success && revenueData != null) {
      setState(() {
        _revenueData = revenueData;
        _usingMockRevenue = false;
        _isLoading = false;
      });
      
      // Show info if no revenue data
      final totalRevenue = revenueData['totalRevenue'] ?? 0;
      if (totalRevenue == 0 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chưa có doanh thu trong khoảng thời gian này.'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      // Show error and use fallback mock data only when API actually fails
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi tải dữ liệu doanh thu: $message. Hiển thị dữ liệu mẫu.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      
      // Fallback to mock data when API fails
      print('⚠️ Using mock revenue data - API connection failed');
      setState(() {
        _revenueData = {
          'period': _selectedPeriod,
          'fromDate': DateFormat('yyyy-MM-dd').format(_fromDate!),
          'toDate': DateFormat('yyyy-MM-dd').format(_toDate!),
          'totalRevenue': 8500000,
          'totalBookings': 30,
          'averageBookingValue': 650000,
          'revenueByPeriod': [
            {'period': 'Tuần 1', 'revenue': 1800000, 'bookings': 3},
            {'period': 'Tuần 2', 'revenue': 2600000, 'bookings': 4},
            {'period': 'Tuần 3', 'revenue': 1950000, 'bookings': 3},
            {'period': 'Tuần 4', 'revenue': 2150000, 'bookings': 3},
          ],
          'revenueByAccommodation': [
            {
              'accommodationId': 1,
              'accommodationName': 'Khách sạn ABC',
              'revenue': 5200000,
              'bookings': 8,
              'averageBookingValue': 650000
            },
            {
              'accommodationId': 2,
              'accommodationName': 'Homestay XYZ',
              'revenue': 3300000,
              'bookings': 5,
              'averageBookingValue': 660000
            }
          ]
        };
        _isLoading = false;
        _usingMockRevenue = true;
      });
    }
  }

  Future<void> _loadDetailedReports() async {
    setState(() => _isLoading = true);
    
    final (success, reports, totalItems, message) = await OwnerService.getDetailedRevenueReports(
      fromDate: _fromDate,
      toDate: _toDate,
      page: _currentPage,
      pageSize: _pageSize,
    );
    
    if (success && reports != null) {
      setState(() {
        _detailedReports = reports;
        _totalItems = totalItems;
        _usingMockDetailed = false;
        _isLoading = false;
      });
      
      // Show info if no reports
      if (reports.isEmpty && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chưa có báo cáo chi tiết trong khoảng thời gian này.'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      // Show error and use fallback mock data only when API actually fails
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi tải báo cáo chi tiết: $message. Hiển thị dữ liệu mẫu.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      
      // Fallback to mock data when API fails
      print('⚠️ Using mock detailed revenue data - API connection failed');
      setState(() {
        _detailedReports = [
        {
          'bookingId': 123,
          'bookingDate': '2025-11-15T10:30:00',
          'checkInDate': '2025-11-20T14:00:00',
          'checkOutDate': '2025-11-22T11:00:00',
          'guest': {
            'name': 'Nguyễn Văn A',
            'email': 'nguyenvana@email.com'
          },
          'accommodation': {
            'id': 1,
            'name': 'Khách sạn ABC'
          },
          'room': {
            'id': 45,
            'name': 'Phòng VIP 01'
          },
          'amount': 850000,
          'status': 'Hoàn tất'
        },
        {
          'bookingId': 124,
          'bookingDate': '2025-11-16T09:15:00',
          'checkInDate': '2025-11-21T14:00:00',
          'checkOutDate': '2025-11-23T12:00:00',
          'guest': {
            'name': 'Trần Thị B',
            'email': 'tranthib@email.com'
          },
          'accommodation': {
            'id': 2,
            'name': 'Homestay XYZ'
          },
          'room': {
            'id': 23,
            'name': 'Phòng Deluxe 02'
          },
          'amount': 720000,
          'status': 'Hoàn tất'
        },
      ];
      _totalItems = 30;
      _isLoading = false;
      _usingMockDetailed = true;
    });
    }
  }

  Future<void> _loadTodayActivities() async {
    setState(() => _isLoading = true);
    final (success, activities, message) = await OwnerService.getTodayActivities(date: _activitiesDate);
    if (success && activities != null) {
      setState(() {
        _todayActivities = activities;
        _isLoading = false;
      });
      if ((_todayActivities!['totalCheckIns'] == 0 && _todayActivities!['totalCheckOuts'] == 0) && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không có hoạt động cho ngày này.')),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi tải hoạt động hôm nay: $message')),
        );
      }
      setState(() {
        _todayActivities = {
          'checkIns': [],
          'checkOuts': [],
          'totalCheckIns': 0,
          'totalCheckOuts': 0,
        };
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark 
                ? [const Color(0xFF0F172A), const Color(0xFF1E293B)]
                : [const Color(0xFFF1F5F9), const Color(0xFFFFFFFF)],
          ),
        ),
        child: Column(
          children: [
            // Header with filters
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(alpha: 0.95),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Báo Cáo Doanh Thu',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _showFilterDialog,
                        icon: Icon(
                          Icons.filter_list,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TabBar(
                    controller: _tabController,
                    tabs: const [
                      Tab(text: 'Thống Kê'),
                      Tab(text: 'Chi Tiết'),
                      Tab(text: 'Hôm Nay'),
                    ],
                    onTap: (index) {
                      if (index == 0) {
                        _loadRevenueStats();
                      } else {
                        if (index == 1) {
                          _loadDetailedReports();
                        } else {
                          _loadTodayActivities();
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
            
            // Content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildStatsTab(),
                  _buildDetailedTab(),
                  _buildTodayTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_revenueData == null) {
      return const Center(
        child: Text('Không có dữ liệu'),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadRevenueStats,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mock data warning
            if (_usingMockRevenue)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber, color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Hiển thị dữ liệu mẫu do lỗi kết nối API',
                        style: TextStyle(
                          color: Colors.orange.shade800,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            
            // Summary cards
            _buildSummaryCards(),
            const SizedBox(height: 24),
            
            // Revenue by period chart
            _buildRevenueChart(),
            const SizedBox(height: 24),
            
            // Revenue by accommodation
            _buildRevenueByAccommodation(),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailedTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _loadDetailedReports,
      child: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _detailedReports.length,
              itemBuilder: (context, index) {
                final report = _detailedReports[index];
                return _buildDetailedReportCard(report);
              },
            ),
          ),
          
          // Pagination
          if (_totalItems > _pageSize) _buildPagination(),
        ],
      ),
    );
  }

  Widget _buildTodayTab() {
    final theme = Theme.of(context);
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: _loadTodayActivities,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Ngày',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  controller: TextEditingController(
                    text: DateFormat('dd/MM/yyyy').format(_activitiesDate),
                  ),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _activitiesDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (date != null) {
                      setState(() => _activitiesDate = date);
                      _loadTodayActivities();
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_todayActivities == null)
            const Text('Không có dữ liệu'),
          if (_todayActivities != null) ...[
            _buildActivitySection('Check-in', _todayActivities!['checkIns'], Colors.blue),
            const SizedBox(height: 16),
            _buildActivitySection('Check-out', _todayActivities!['checkOuts'], Colors.purple),
          ],
        ],
      ),
    );
  }

  Widget _buildActivitySection(String title, List<dynamic> items, Color color) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                child: Icon(Icons.event, color: color, size: 20),
              ),
              const SizedBox(width: 8),
              Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const Spacer(),
              Text('${items.length} mục', style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 12),
          ...items.map((e) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.2)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Booking #${e['bookingId']}', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('${e['room']['name']} • ${e['guest']['name']} (${e['guest']['phone']})', style: theme.textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Text('Thời gian: ${e['checkInTime'] ?? e['checkOutTime']}', style: theme.textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Text('Trạng thái: ${e['status']}', style: theme.textTheme.bodySmall),
                ],
              ),
            );
          }).toList(),
          if (items.isEmpty)
            Text('Không có mục nào', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.6))),
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    final theme = Theme.of(context);
    
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            'Tổng Doanh Thu',
            _currencyFormat.format(_revenueData!['totalRevenue']),
            Icons.attach_money,
            Colors.green,
            theme,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildSummaryCard(
            'Tổng Đặt Phòng',
            '${_revenueData!['totalBookings']}',
            Icons.book_online,
            Colors.blue,
            theme,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 20,
                ),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueChart() {
    final theme = Theme.of(context);
    final revenueByPeriod = _revenueData!['revenueByPeriod'] as List;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Doanh Thu Theo Kỳ',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          
          // Simple bar chart
          SizedBox(
            height: 200,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: revenueByPeriod.map<Widget>((item) {
                final maxRevenue = revenueByPeriod
                    .map((e) => e['revenue'] as int)
                    .reduce((a, b) => a > b ? a : b);
                final height = (item['revenue'] / maxRevenue) * 150;
                
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: height.toDouble(),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                theme.colorScheme.primary,
                                theme.colorScheme.primary.withValues(alpha: 0.7),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item['period'],
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        Text(
                          _currencyFormat.format(item['revenue']),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueByAccommodation() {
    final theme = Theme.of(context);
    final revenueByAccommodation = _revenueData!['revenueByAccommodation'] as List;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Doanh Thu Theo Cơ Sở',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          ...revenueByAccommodation.map<Widget>((item) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['accommodationName'],
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item['bookings']} đặt phòng',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _currencyFormat.format(item['revenue']),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      Text(
                        'TB: ${_currencyFormat.format(item['averageBookingValue'])}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildDetailedReportCard(Map<String, dynamic> report) {
    final theme = Theme.of(context);
    final bookingDate = DateTime.parse(report['bookingDate']);
    final checkInDate = DateTime.parse(report['checkInDate']);
    final checkOutDate = DateTime.parse(report['checkOutDate']);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Booking #${report['bookingId']}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  report['status'],
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Guest info
          Row(
            children: [
              Icon(
                Icons.person,
                size: 16,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 8),
              Text(
                report['guest']['name'],
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
          const SizedBox(height: 8),
          
          // Accommodation & Room
          Row(
            children: [
              Icon(
                Icons.hotel,
                size: 16,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${report['accommodation']['name']} - ${report['room']['name']}',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          
          // Dates
          Row(
            children: [
              Icon(
                Icons.calendar_today,
                size: 16,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 8),
              Text(
                '${DateFormat('dd/MM/yyyy').format(checkInDate)} - ${DateFormat('dd/MM/yyyy').format(checkOutDate)}',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          Row(
            children: [
              Text(
                'Đặt ngày: ${DateFormat('dd/MM/yyyy HH:mm').format(bookingDate)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const Spacer(),
              Text(
                _currencyFormat.format(report['amount']),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPagination() {
    final theme = Theme.of(context);
    final totalPages = (_totalItems / _pageSize).ceil();
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Trang $_currentPage / $totalPages',
            style: theme.textTheme.bodyMedium,
          ),
          Row(
            children: [
              IconButton(
                onPressed: _currentPage > 1
                    ? () {
                        setState(() => _currentPage--);
                        _loadDetailedReports();
                      }
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                onPressed: _currentPage < totalPages
                    ? () {
                        setState(() => _currentPage++);
                        _loadDetailedReports();
                      }
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Lọc Báo Cáo'),
          content: StatefulBuilder(
            builder: (context, setState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: _selectedPeriod,
                    decoration: const InputDecoration(
                      labelText: 'Loại báo cáo',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'day', child: Text('Theo ngày')),
                      DropdownMenuItem(value: 'week', child: Text('Theo tuần')),
                      DropdownMenuItem(value: 'month', child: Text('Theo tháng')),
                      DropdownMenuItem(value: 'year', child: Text('Theo năm')),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedPeriod = value!;
                        _initializeDateRange();
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          readOnly: true,
                          decoration: const InputDecoration(
                            labelText: 'Từ ngày',
                            border: OutlineInputBorder(),
                            suffixIcon: Icon(Icons.calendar_today),
                          ),
                          controller: TextEditingController(
                            text: _fromDate != null 
                                ? DateFormat('dd/MM/yyyy').format(_fromDate!)
                                : '',
                          ),
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: _fromDate ?? DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now(),
                            );
                            if (date != null) {
                              setState(() => _fromDate = date);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          readOnly: true,
                          decoration: const InputDecoration(
                            labelText: 'Đến ngày',
                            border: OutlineInputBorder(),
                            suffixIcon: Icon(Icons.calendar_today),
                          ),
                          controller: TextEditingController(
                            text: _toDate != null 
                                ? DateFormat('dd/MM/yyyy').format(_toDate!)
                                : '',
                          ),
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: _toDate ?? DateTime.now(),
                              firstDate: _fromDate ?? DateTime(2020),
                              lastDate: DateTime.now(),
                            );
                            if (date != null) {
                              setState(() => _toDate = date);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() {});
                if (_tabController.index == 0) {
                  _loadRevenueStats();
                } else {
                  _currentPage = 1;
                  _loadDetailedReports();
                }
              },
              child: const Text('Áp dụng'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}