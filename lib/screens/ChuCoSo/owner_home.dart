import 'package:flutter/material.dart';

import 'package:hotel_booking_app/services/auth_service.dart';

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
      body: const Center(child: Text('Màn hình Chủ cơ sở')), 
    );
  }
}
