import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:hotel_booking_app/services/auth_service.dart';
import 'package:hotel_booking_app/services/admin_service.dart';
import 'components/overview_tile.dart';
import 'components/stat_card.dart';
import 'Users/users_list_screen.dart';
import 'CoSoLuuTru/coso_list_screen.dart';
import 'Bookings/booking_list_screen.dart';
import 'Payments/payment_report_screen.dart';
import 'admin_settings_screen.dart';
import 'admin_profile_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  final int? initialIndex; // 0: Dashboard, 1: Users, 2: Accommodations, 3: Bookings, 4: Reports
  const AdminHomeScreen({super.key, this.initialIndex});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialIndex != null) {
      _index = widget.initialIndex!.clamp(0, 4);
    }
  }

  String get _title => switch (_index) {
        0 => 'Bảng điều khiển',
        1 => 'Quản lý người dùng',
        2 => 'Quản lý cơ sở',
        3 => 'Quản lý đặt phòng',
        _ => 'Báo cáo',
      };

  Widget _ringIcon(IconData data, BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      child: Icon(data, color: color),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.logout_rounded,
                color: Color(0xFFEF4444),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Text('Xác nhận đăng xuất'),
          ],
        ),
        content: const Text(
          'Bạn có chắc chắn muốn đăng xuất khỏi hệ thống admin?',
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Hủy',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await AuthService().logout();
              if (context.mounted) {
                Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _DashboardTab(),
      const UsersListScreen(),
      const CoSoListScreen(),
      const BookingListScreen(),
      const PaymentReportScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: 80,
        leading: Container(
          margin: const EdgeInsets.all(6),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).brightness == Brightness.dark 
                    ? const Color(0xFF1a1a1a) 
                    : const Color(0xFF374151),
                Theme.of(context).brightness == Brightness.dark 
                    ? const Color(0xFF2d2d2d) 
                    : const Color(0xFF4B5563),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.6),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.15),
                blurRadius: 1,
                offset: const Offset(0, -1),
              ),
              BoxShadow(
                color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 0),
              ),
            ],
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: ColorFiltered(
            colorFilter: const ColorFilter.matrix([
              1.5, 0, 0, 0, 20,    // Red channel - tăng độ sáng
              0, 1.5, 0, 0, 20,    // Green channel - tăng độ sáng
              0, 0, 1.5, 0, 20,    // Blue channel - tăng độ sáng
              0, 0, 0, 1, 0,       // Alpha channel - giữ nguyên
            ]),
            child: Image.asset(
              'assets/branding/whale_logo.png',
              height: 52,
              width: 52,
              fit: BoxFit.contain,
            ),
          ),
        ),
        title: Flexible(
          child: Text(
            _title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).colorScheme.primary,
                Theme.of(context).colorScheme.secondary,
                Theme.of(context).brightness == Brightness.dark 
                    ? const Color(0xFF7C3AED) 
                    : const Color(0xFFEC4899),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        actions: [
          PopupMenuButton<String>(
            offset: const Offset(0, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1)),
            ),
            color: Theme.of(context).colorScheme.surface,
            elevation: 12,
            child: Container(
              margin: const EdgeInsets.all(8),
              child: _TopAvatarButton(),
            ),
            onSelected: (value) {
              switch (value) {
                case 'settings':
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => AdminSettingsScreen(),
                    ),
                  );
                  break;
                case 'profile':
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => AdminProfileScreen(),
                    ),
                  );
                  break;
                case 'logout':
                  _showLogoutDialog(context);
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: Color(0xFF3B82F6),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text('Hồ sơ cá nhân'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.settings_rounded,
                        color: Color(0xFF10B981),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text('Cài đặt hệ thống'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.logout_rounded,
                        color: Color(0xFFEF4444),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text('Đăng xuất'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: _index,
          onTap: (i) => setState(() => _index = i),
          backgroundColor: Theme.of(context).colorScheme.surface,
          elevation: 0,
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.dashboard_outlined),
              activeIcon: _ringIcon(Icons.dashboard, context),
              label: 'Tổng quan',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.people_outline),
              activeIcon: _ringIcon(Icons.people, context),
              label: 'Người dùng',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.business_outlined),
              activeIcon: _ringIcon(Icons.business, context),
              label: 'Cơ sở',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.receipt_long_outlined),
              activeIcon: _ringIcon(Icons.receipt_long, context),
              label: 'Đặt phòng',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.analytics_outlined),
              activeIcon: _ringIcon(Icons.analytics, context),
              label: 'Báo cáo',
            ),
          ],
          selectedItemColor: const Color(0xFF6366F1),
          unselectedItemColor: Colors.grey.shade600,
          showUnselectedLabels: true,
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _DashboardTab extends StatefulWidget {
  @override
  State<_DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<_DashboardTab> {
  final AdminService _adminService = AdminService();
  bool _loading = true;
  final Map<String, dynamic> _stats = {
    'totalUsers': 0,
    'totalAccommodations': 0,
    'totalBookings': 0,
    'totalRevenue': 0.0,
  };

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _loading = true);

    try {
      // Load users count
      final (usersOk, users, _) = await _adminService.getAllUsers(pageSize: 1000);
      if (usersOk && users != null) {
        _stats['totalUsers'] = users.length;
      }

      // Load accommodations count
      final (accomOk, accommodations, _) = await _adminService.getAllAccommodations(pageSize: 1000);
      if (accomOk && accommodations != null) {
        _stats['totalAccommodations'] = accommodations.length;
      }

      // Load bookings count and revenue
      final (bookingsOk, bookings, _) = await _adminService.getEnhancedBookings(pageSize: 1000);
      if (bookingsOk && bookings != null) {
        _stats['totalBookings'] = bookings.length;
        _stats['totalRevenue'] = bookings.fold<double>(0.0, (sum, booking) => sum + booking.tongTien);
      }
    } catch (e) {
      debugPrint('Error loading dashboard stats: $e');
    }

    setState(() => _loading = false);
  }

  String _formatCurrency(double amount) {
    if (amount >= 1000000000) {
      return '${(amount / 1000000000).toStringAsFixed(1)}B ₫';
    } else if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)}M ₫';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(0)}K ₫';
    }
    return '${amount.toStringAsFixed(0)} ₫';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.surface,
            Theme.of(context).brightness == Brightness.dark 
                ? const Color(0xFF1E293B) 
                : const Color(0xFFF1F5F9),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.primary,
                    Theme.of(context).colorScheme.secondary,
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.dashboard_rounded,
                    color: Theme.of(context).colorScheme.onPrimary,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Tổng quan hệ thống',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          
            // Thống kê nhanh
            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(
                    color: Color(0xFF6366F1),
                    strokeWidth: 3,
                  ),
                ),
              )
            else ...[
              Row(
                children: [
                  Expanded(child: StatCard(
                    title: 'Người dùng', 
                    value: '${_stats['totalUsers']}', 
                    icon: Icons.people,
                    color: const Color(0xFF10B981), // Emerald
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: StatCard(
                    title: 'Cơ sở', 
                    value: '${_stats['totalAccommodations']}', 
                    icon: Icons.business,
                    color: const Color(0xFF3B82F6), // Blue
                  )),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: StatCard(
                    title: 'Đặt phòng', 
                    value: '${_stats['totalBookings']}', 
                    icon: Icons.receipt_long,
                    color: const Color(0xFFF59E0B), // Amber
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: StatCard(
                    title: 'Doanh thu', 
                    value: _formatCurrency(_stats['totalRevenue']), 
                    icon: Icons.attach_money,
                    color: const Color(0xFFEF4444), // Red
                  )),
                ],
              ),
            ],
          
          const SizedBox(height: 24),
          
            // Menu nhanh
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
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
                              Theme.of(context).colorScheme.primary, 
                              Theme.of(context).colorScheme.secondary,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.speed_rounded,
                          color: Theme.of(context).colorScheme.onPrimary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Quản lý nhanh',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    // Increase tile height to avoid bottom overflow on small screens
                    childAspectRatio: 1.0,
                    children: [
                      OverviewTile(
                        title: 'Duyệt cơ sở',
                        subtitle: 'Quản lý cơ sở lưu trú',
                        icon: Icons.approval_rounded,
                        color: const Color(0xFFF59E0B), // Amber
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const CoSoListScreen(),
                        )),
                      ),
                      OverviewTile(
                        title: 'Quản lý user',
                        subtitle: 'Phân quyền người dùng',
                        icon: Icons.admin_panel_settings_rounded,
                        color: const Color(0xFF3B82F6), // Blue
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const UsersListScreen(),
                        )),
                      ),
                      OverviewTile(
                        title: 'Đặt phòng',
                        subtitle: 'Quản lý booking',
                        icon: Icons.book_online_rounded,
                        color: const Color(0xFF10B981), // Emerald
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const BookingListScreen(),
                        )),
                      ),
                      OverviewTile(
                        title: 'Báo cáo',
                        subtitle: 'Doanh thu',
                        icon: Icons.trending_up_rounded,
                        color: const Color(0xFF8B5CF6), // Purple
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const PaymentReportScreen(),
                        )),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopAvatarButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        final user = snapshot.data ?? FirebaseAuth.instance.currentUser;
        final photo = user?.photoURL;
        String initials = '';
        final name = user?.displayName?.trim();
        if (name != null && name.isNotEmpty) {
          final parts = name.split(RegExp(r"\s+"));
          initials = parts.take(2).map((e) => e.isNotEmpty ? e[0].toUpperCase() : '').join();
        } else if (user?.email != null && user!.email!.isNotEmpty) {
          initials = user.email![0].toUpperCase();
        }
        if (initials.isEmpty) initials = 'A';

        return CircleAvatar(
          key: ValueKey(photo ?? ''),
          radius: 18,
          backgroundColor: (photo == null || photo.isEmpty)
              ? Theme.of(context).colorScheme.primary
              : null,
          backgroundImage: (photo != null && photo.isNotEmpty) ? NetworkImage(photo) : null,
          child: (photo == null || photo.isEmpty)
              ? Text(
                  initials,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                )
              : null,
        );
      },
    );
  }
}
