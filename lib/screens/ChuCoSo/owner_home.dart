import 'package:flutter/material.dart';

import 'package:hotel_booking_app/services/auth_service.dart';
import 'promotions/promotion_assign_screen.dart';

class OwnerHomeScreen extends StatelessWidget {
  const OwnerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chủ cơ sở'),
        actions: [
          IconButton(
            onPressed: () async {
              await AuthService().logout();
              if (context.mounted) {
                Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
              }
            },
            icon: const Icon(Icons.logout),
          )
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Màn hình Chủ cơ sở', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.local_offer),
              title: const Text('Quản lý khuyến mãi'),
              subtitle: const Text('Gán/Bỏ gán khuyến mãi cho phòng, lọc theo cơ sở'),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PromotionAssignScreen()),
                );
              },
            ),
          ),
        ],
      ), 
    );
  }
}
