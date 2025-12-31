import 'package:hotel_booking_app/config/api_config.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hotel_booking_app/services/token_storage.dart';
import 'package:intl/intl.dart';

class OwnerTodayActivitiesScreen extends StatefulWidget {
  const OwnerTodayActivitiesScreen({Key? key}) : super(key: key);

  @override
  State<OwnerTodayActivitiesScreen> createState() => _OwnerTodayActivitiesScreenState();
}

class _OwnerTodayActivitiesScreenState extends State<OwnerTodayActivitiesScreen> 
    with TickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  List<dynamic> _checkIns = [];
  List<dynamic> _checkOuts = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadTodayActivities();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadTodayActivities() async {
    setState(() => _isLoading = true);
    
    try {
      final token = await TokenStorage.getToken();
      final response = await http.get(
        Uri.parse('${ApiConfig.apiBase}/owner/today-activities'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['success'] == true) {
          setState(() {
            _checkIns = json['data']['checkIns'] ?? [];
            _checkOuts = json['data']['checkOuts'] ?? [];
            _isLoading = false;
          });
          return;
        }
      }
      
      // Fallback with mock data
      setState(() {
        _checkIns = [
          {
            'bookingId': 1,
            'guestName': 'Nguyễn Văn A',
            'roomName': 'Phòng VIP 101',
            'checkInTime': '14:00',
            'phone': '0901234567',
            'status': 'pending',
            'accommodationName': 'Khách sạn ABC',
            'room': {'id': 45, 'name': 'Phòng VIP 101'},
            'guest': {'id': 67, 'name': 'Nguyễn Văn A', 'phone': '0901234567'}
          }
        ];
        _checkOuts = [
          {
            'bookingId': 2,
            'guestName': 'Trần Thị B', 
            'roomName': 'Phòng Standard 203',
            'checkOutTime': '12:00',
            'phone': '0987654321',
            'status': 'completed',
            'accommodationName': 'Khách sạn ABC',
            'room': {'id': 46, 'name': 'Phòng Standard 203'},
            'guest': {'id': 68, 'name': 'Trần Thị B', 'phone': '0987654321'}
          }
        ];
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading today activities: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _processCheckIn(int bookingId) async {
    try {
      final token = await TokenStorage.getToken();
      final response = await http.put(
        Uri.parse('${ApiConfig.apiBase}/owner/bookings/$bookingId/checkin'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'notes': 'Check-in từ ứng dụng di động'
        }),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Check-in thành công!'),
              backgroundColor: Colors.green,
            ),
          );
          _loadTodayActivities();
          return;
        }
      }
      
      throw Exception('Check-in failed');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi check-in: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _processCheckOut(int bookingId) async {
    try {
      final token = await TokenStorage.getToken();
      final response = await http.put(
        Uri.parse('${ApiConfig.apiBase}/owner/bookings/$bookingId/checkout'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'notes': 'Check-out từ ứng dụng di động'
        }),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Check-out thành công!'),
              backgroundColor: Colors.green,
            ),
          );
          _loadTodayActivities();
          return;
        }
      }
      
      throw Exception('Check-out failed');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi check-out: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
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
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                        Icons.today_rounded,
                        color: theme.colorScheme.onPrimary,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hoạt động hôm nay',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onPrimary,
                              ),
                            ),
                            Text(
                              DateFormat('EEEE, dd/MM/yyyy').format(DateTime.now()),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onPrimary.withOpacity(0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _loadTodayActivities,
                        icon: Icon(
                          Icons.refresh_rounded,
                          color: theme.colorScheme.onPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                
                // Stats Row
                Row(
                  children: [
                    Expanded(
                      child: _buildStatChip(
                        'Check-in',
                        _checkIns.length.toString(),
                        Icons.login_rounded,
                        const Color(0xFF3B82F6),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatChip(
                        'Check-out', 
                        _checkOuts.length.toString(),
                        Icons.logout_rounded,
                        const Color(0xFFEF4444),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Tab Bar
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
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
              tabs: const [
                Tab(text: 'Check-in'),
                Tab(text: 'Check-out'),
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
                      _buildCheckInList(),
                      _buildCheckOutList(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(String label, String value, IconData icon, Color color) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCheckInList() {
    if (_checkIns.isEmpty) {
      return _buildEmptyState('Không có check-in nào hôm nay', Icons.login_rounded);
    }

    return RefreshIndicator(
      onRefresh: _loadTodayActivities,
      child: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _checkIns.length,
        itemBuilder: (context, index) {
          final checkIn = _checkIns[index];
          return _buildActivityCard(
            checkIn,
            true,
            () => _processCheckIn(checkIn['bookingId']),
          );
        },
      ),
    );
  }

  Widget _buildCheckOutList() {
    if (_checkOuts.isEmpty) {
      return _buildEmptyState('Không có check-out nào hôm nay', Icons.logout_rounded);
    }

    return RefreshIndicator(
      onRefresh: _loadTodayActivities,
      child: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _checkOuts.length,
        itemBuilder: (context, index) {
          final checkOut = _checkOuts[index];
          return _buildActivityCard(
            checkOut,
            false,
            () => _processCheckOut(checkOut['bookingId']),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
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
              icon,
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

  Widget _buildActivityCard(Map<String, dynamic> activity, bool isCheckIn, VoidCallback onAction) {
    final theme = Theme.of(context);
    final status = activity['status'] ?? 'pending';
    final isCompleted = status == 'completed';
    final color = isCheckIn ? const Color(0xFF3B82F6) : const Color(0xFFEF4444);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isCheckIn ? Icons.login_rounded : Icons.logout_rounded,
                  color: color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity['guest']?['name'] ?? activity['guestName'] ?? 'N/A',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      activity['accommodationName'] ?? 'N/A',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isCompleted ? Colors.green.withOpacity(0.1) : color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isCompleted ? Colors.green : color,
                    width: 1,
                  ),
                ),
                child: Text(
                  isCompleted ? 'Hoàn tất' : 'Chờ xử lý',
                  style: TextStyle(
                    color: isCompleted ? Colors.green : color,
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          Row(
            children: [
              Expanded(
                child: _buildInfoRow(Icons.room_rounded, activity['room']?['name'] ?? activity['roomName'] ?? 'N/A'),
              ),
              Expanded(
                child: _buildInfoRow(
                  Icons.access_time_rounded,
                  isCheckIn 
                      ? activity['checkInTime'] ?? 'N/A'
                      : activity['checkOutTime'] ?? 'N/A',
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 8),
          
          _buildInfoRow(Icons.phone_rounded, activity['guest']?['phone'] ?? activity['phone'] ?? 'N/A'),
          
          if (!isCompleted) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  isCheckIn ? 'Xác nhận Check-in' : 'Xác nhận Check-out',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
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
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.8),
            ),
          ),
        ),
      ],
    );
  }
}