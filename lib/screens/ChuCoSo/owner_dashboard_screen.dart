import 'package:hotel_booking_app/config/api_config.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hotel_booking_app/services/token_storage.dart';

class OwnerDashboardScreen extends StatefulWidget {
  final Function(int)? onTabChange;
  const OwnerDashboardScreen({Key? key, this.onTabChange}) : super(key: key);

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _dashboardData;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);
    
    try {
      final token = await TokenStorage.getToken();
      if (token != null) {
        final response = await http.get(
          Uri.parse('${ApiConfig.apiBase}/owner/dashboard'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        );

        if (response.statusCode == 200) {
          final json = jsonDecode(response.body);
          if (json['success'] == true) {
            setState(() {
              _dashboardData = json['data'];
              _isLoading = false;
            });
            return;
          }
        } else {
          print('Dashboard API Error: ${response.statusCode} - ${response.body}');
        }
      } else {
        print('No token available for dashboard API');
      }
      
      // Fallback with mock data (API not available or failed)
      setState(() {
        _dashboardData = {
          'totalAccommodations': 3,
          'totalBookings': 25,
          'todayCheckIns': 5,
          'todayCheckOuts': 3,
          'statusCounts': [
            {'statusId': 3, 'count': 8},
            {'statusId': 7, 'count': 12}
          ],
          'recentBookings': []
        };
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading dashboard: $e');
      // Show snackbar to inform user about offline mode
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đang sử dụng dữ liệu demo (không kết nối được server)'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      setState(() => _isLoading = false);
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
      child: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Welcome Card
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
                          Text(
                            'Dashboard Chủ Cơ Sở',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Statistics Cards
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 1.2,
                      children: [
                        _buildStatCard(
                          'Tổng Cơ Sở',
                          '${_dashboardData?['totalAccommodations'] ?? 0}',
                          Icons.business_outlined,
                          const Color(0xFF3B82F6),
                        ),
                        _buildStatCard(
                          'Tổng Đặt Phòng',
                          '${_dashboardData?['totalBookings'] ?? 0}',
                          Icons.book_online_outlined,
                          const Color(0xFF10B981),
                        ),
                        _buildStatCard(
                          'Check-in Hôm Nay',
                          '${_dashboardData?['todayCheckIns'] ?? 0}',
                          Icons.login_rounded,
                          const Color(0xFFF59E0B),
                        ),
                        _buildStatCard(
                          'Check-out Hôm Nay',
                          '${_dashboardData?['todayCheckOuts'] ?? 0}',
                          Icons.logout_rounded,
                          const Color(0xFFEF4444),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Status Distribution
                    Container(
                      padding: const EdgeInsets.all(20),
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      theme.colorScheme.primary, 
                                      theme.colorScheme.secondary,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.pie_chart_outline_rounded,
                                  color: theme.colorScheme.onPrimary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Trạng thái đặt phòng',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onBackground,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          
                          ..._buildStatusCounts(),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Quick Actions
                    Container(
                      padding: const EdgeInsets.all(20),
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      theme.colorScheme.primary, 
                                      theme.colorScheme.secondary,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.speed_rounded,
                                  color: theme.colorScheme.onPrimary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Thao tác nhanh',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onBackground,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          
                          Row(
                            children: [
                              Expanded(
                                child: _buildQuickAction(
                                  'Hoạt động hôm nay',
                                  Icons.today_rounded,
                                  const Color(0xFF3B82F6),
                                  () => _navigateToTab(1),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildQuickAction(
                                  'Quản lý đặt phòng',
                                  Icons.book_online_rounded,
                                  const Color(0xFF10B981),
                                  () => _navigateToTab(3),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _buildQuickAction(
                                  'Báo cáo doanh thu',
                                  Icons.analytics_rounded,
                                  const Color(0xFFEF4444),
                                  () => _navigateToTab(4),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Container(), // Empty space for symmetry
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: theme.colorScheme.onSurface,
            ),
          ),
          Text(
            title,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildStatusCounts() {
    final theme = Theme.of(context);
    final statusCounts = _dashboardData?['statusCounts'] as List? ?? [];
    
    if (statusCounts.isEmpty) {
      return [
        Text(
          'Chưa có dữ liệu',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
      ];
    }

    return statusCounts.map<Widget>((status) {
      final statusId = status['statusId'];
      final count = status['count'];
      final statusName = _getStatusName(statusId);
      final color = _getStatusColor(statusId);
      
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              statusName,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _buildQuickAction(String title, IconData icon, Color color, VoidCallback onTap) {
    final theme = Theme.of(context);
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getStatusName(int statusId) {
    switch (statusId) {
      case 1: return 'Chờ thanh toán cọc';
      case 2: return 'Đã cọc';
      case 3: return 'Chờ check-in';
      case 4: return 'Đã thanh toán đầy đủ';
      case 5: return 'Đã hủy phòng';
      case 6: return 'Không đến';
      case 7: return 'Đã nhận phòng';
      case 8: return 'Hoàn tất';
      case 9: return 'Yêu cầu hủy';
      default: return 'Không xác định';
    }
  }

  Color _getStatusColor(int statusId) {
    switch (statusId) {
      case 1: return const Color(0xFFF59E0B); // Amber
      case 2: return const Color(0xFF3B82F6); // Blue
      case 3: return const Color(0xFF10B981); // Green
      case 4: return const Color(0xFF059669); // Emerald
      case 5: return const Color(0xFFEF4444); // Red
      case 6: return const Color(0xFF6B7280); // Gray
      case 7: return const Color(0xFF8B5CF6); // Purple
      case 8: return const Color(0xFF06B6D4); // Cyan
      case 9: return const Color(0xFFEC4899); // Pink
      default: return const Color(0xFF6B7280);
    }
  }

  void _navigateToTab(int index) {
    // Điều hướng trực tiếp đến tab được chỉ định
    if (widget.onTabChange != null) {
      widget.onTabChange!(index);
    }
  }
}