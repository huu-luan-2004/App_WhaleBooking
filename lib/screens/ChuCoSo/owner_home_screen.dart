import 'package:flutter/material.dart';
import 'package:hotel_booking_app/services/auth_service.dart';
import 'owner_dashboard_screen.dart';
import 'owner_today_activities_screen.dart';
import 'owner_accommodations_screen.dart';
import 'owner_bookings_screen.dart';
import 'owner_revenue_screen.dart';
import 'owner_profile_screen.dart';

class OwnerHomeScreen extends StatefulWidget {
  final int? initialIndex;

  const OwnerHomeScreen({Key? key, this.initialIndex}) : super(key: key);

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  int _index = 0;
  
  void changeTab(int newIndex) {
    setState(() {
      _index = newIndex;
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialIndex != null) {
      _index = widget.initialIndex!.clamp(0, 5);
    }
  }

  String get _title => switch (_index) {
        0 => 'Tổng quan',
        1 => 'Hoạt động hôm nay',
        2 => 'Cơ sở lưu trú',
        3 => 'Đặt phòng',
        4 => 'Doanh thu',
        _ => 'Tài khoản',
      };

  List<Widget> get _pages => [
        OwnerDashboardScreen(onTabChange: changeTab),
        const OwnerTodayActivitiesScreen(),
        const OwnerAccommodationsScreen(),
        const OwnerBookingsScreen(),
        const OwnerRevenueScreen(),
        const OwnerProfileScreen(),
      ];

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

  Future<void> _showLogoutDialog() async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Đăng xuất'),
          content: const Text('Bạn có chắc chắn muốn đăng xuất?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                // Implement logout logic
                final authService = AuthService();
                await authService.logout();
                if (mounted) {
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
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
                theme.brightness == Brightness.dark 
                    ? const Color(0xFF1a1a1a) 
                    : const Color(0xFF374151),
                theme.brightness == Brightness.dark 
                    ? const Color(0xFF2d2d2d) 
                    : const Color(0xFF4B5563),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.6),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.white.withOpacity(0.15),
                blurRadius: 1,
                offset: const Offset(0, -1),
              ),
              BoxShadow(
                color: Colors.white.withOpacity(0.3),
                blurRadius: 1,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Icon(
            Icons.business_rounded,
            color: theme.colorScheme.onPrimary,
            size: 32,
          ),
        ),
        title: Text(
          _title,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primary,
                theme.colorScheme.secondary,
                theme.brightness == Brightness.dark 
                    ? const Color(0xFF7C3AED) 
                    : const Color(0xFFEC4899),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        foregroundColor: theme.colorScheme.onPrimary,
        actions: [
          PopupMenuButton<String>(
            offset: const Offset(0, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: theme.colorScheme.onSurface.withOpacity(0.1)),
            ),
            color: theme.colorScheme.surface,
            elevation: 12,
            child: Container(
              margin: const EdgeInsets.all(8),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: theme.colorScheme.onPrimary.withOpacity(0.2),
                child: Icon(
                  Icons.person_rounded,
                  color: theme.colorScheme.onPrimary,
                  size: 20,
                ),
              ),
            ),
            onSelected: (value) {
              switch (value) {
                case 'profile':
                  setState(() => _index = 4);
                  break;
                case 'settings':
                  // Navigate to owner settings
                  break;
                case 'logout':
                  _showLogoutDialog();
                  break;
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem<String>(
                value: 'profile',
                child: ListTile(
                  leading: Icon(Icons.person_outline, color: theme.colorScheme.primary),
                  title: const Text('Hồ sơ cá nhân'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem<String>(
                value: 'settings',
                child: ListTile(
                  leading: Icon(Icons.settings_outlined, color: theme.colorScheme.primary),
                  title: const Text('Cài đặt'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'logout',
                child: ListTile(
                  leading: const Icon(Icons.logout_rounded, color: Colors.red),
                  title: const Text('Đăng xuất', style: TextStyle(color: Colors.red)),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _index,
        onTap: (i) {
          print('Navigation tapped: $i');
          setState(() => _index = i);
        },
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        selectedFontSize: 12,
        unselectedFontSize: 10,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.dashboard_outlined),
            activeIcon: _ringIcon(Icons.dashboard, context),
            label: 'Tổng quan',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.today_outlined),
            activeIcon: _ringIcon(Icons.today, context),
            label: 'Hôm nay',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.business_outlined),
            activeIcon: _ringIcon(Icons.business, context),
            label: 'Cơ sở',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.book_online_outlined),
            activeIcon: _ringIcon(Icons.book_online, context),
            label: 'Đặt phòng',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.analytics_outlined),
            activeIcon: _ringIcon(Icons.analytics, context),
            label: 'Doanh thu',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person_outline),
            activeIcon: _ringIcon(Icons.person, context),
            label: 'Tài khoản',
          ),
        ],
      ),
    );
  }
}