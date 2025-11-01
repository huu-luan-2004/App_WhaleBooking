import 'package:flutter/material.dart';

import 'package:hotel_booking_app/screens/KhachHang/tabs/profile_tab.dart';
import 'package:hotel_booking_app/screens/KhachHang/tabs/explore_tab.dart';
import 'package:hotel_booking_app/screens/KhachHang/tabs/my_booking_tab.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CustomerHomeScreen extends StatefulWidget {
  final int? initialIndex; // 0: Explore, 1: My bookings, 2: Profile
  const CustomerHomeScreen({super.key, this.initialIndex});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  int _index = 0;
  final GlobalKey<ExploreTabState> _exploreKey = GlobalKey<ExploreTabState>();

  @override
  void initState() {
    super.initState();
    if (widget.initialIndex != null) {
      _index = widget.initialIndex!.clamp(0, 2);
    }
    // Ensure latest avatar (photoURL) is loaded after user updates profile
    Future.microtask(_refreshUserProfile);
  }

  Future<void> _refreshUserProfile() async {
    try {
      await FirebaseAuth.instance.currentUser?.reload();
      if (mounted) setState(() {});
    } catch (_) {
      // ignore refresh errors silently
    }
  }

  String get _title => switch (_index) {
        0 => 'Khám phá',
        1 => 'Đơn đặt phòng',
        _ => 'Trang cá nhân',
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

  @override
  Widget build(BuildContext context) {
    final pages = [
      ExploreTab(key: _exploreKey),
      const MyBookingTab(),
      ProfileTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false, // Hide back arrow on top-level customer tabs
        titleSpacing: _index == 0 ? 0 : null,
        leadingWidth: 56,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Image.asset('assets/branding/whale_logo.png', height: 28, fit: BoxFit.contain),
        ),
        title: _index == 0
            ? _SearchInAppBar(onSearch: (q) => _exploreKey.currentState?.performSearch(q))
            : Text(_title),
        actions: _index == 0
            ? [
                IconButton(
                  tooltip: 'Thông báo hệ thống',
                  icon: const Icon(Icons.notifications_none_outlined),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Thông báo đang phát triển.')),
                    );
                  },
                ),
                const SizedBox(width: 4),
                _TopAvatarButton(onTap: () => setState(() => _index = 2)),
                const SizedBox(width: 8),
              ]
            : null,
      ),
      body: pages[_index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.explore_outlined),
            activeIcon: _ringIcon(Icons.explore, context),
            label: 'Khám phá',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.receipt_long_outlined),
            activeIcon: _ringIcon(Icons.receipt_long, context),
            label: 'Đơn đặt',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person_outline),
            activeIcon: _ringIcon(Icons.person, context),
            label: 'Cá nhân',
          ),
        ],
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Theme.of(context).colorScheme.onSurfaceVariant,
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
      ),
    );
  }
}

class _SearchInAppBar extends StatefulWidget {
  final ValueChanged<String> onSearch;
  const _SearchInAppBar({required this.onSearch});

  @override
  State<_SearchInAppBar> createState() => _SearchInAppBarState();
}

class _SearchInAppBarState extends State<_SearchInAppBar> {
  final _controller = TextEditingController();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: SizedBox(
        height: 40,
        child: TextField(
          controller: _controller,
          textInputAction: TextInputAction.search,
          onSubmitted: widget.onSearch,
          decoration: InputDecoration(
            hintText: 'Tìm khách sạn, phòng...',
            prefixIcon: const Icon(Icons.search, color: Colors.white70),
            suffixIcon: _controller.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, color: Colors.white70),
                    onPressed: () {
                      _controller.clear();
                      widget.onSearch('');
                      setState(() {});
                    },
                  )
                : null,
            filled: true,
            fillColor: Colors.white.withOpacity(0.06),
            hintStyle: const TextStyle(color: Colors.white70),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
          onChanged: (_) => setState(() {}),
        ),
      ),
    );
  }
}

class _TopAvatarButton extends StatelessWidget {
  final VoidCallback? onTap;
  const _TopAvatarButton({this.onTap});
  @override
  Widget build(BuildContext context) {
    // Lắng nghe thay đổi từ FirebaseAuth (bao gồm updatePhotoURL) để tự động cập nhật UI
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
        if (initials.isEmpty) initials = 'L';

        return InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: CircleAvatar(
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
          ),
        );
      },
    );
  }
}
