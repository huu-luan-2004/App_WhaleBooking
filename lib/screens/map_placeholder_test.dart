import 'package:flutter/material.dart';
import '../widgets/web_safe_map_placeholder.dart';

class MapPlaceholderTestScreen extends StatelessWidget {
  const MapPlaceholderTestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Test Map Placeholder'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Test 1: Đầy đủ thông tin
            const Text(
              'Test 1: Đầy đủ thông tin',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const WebSafeMapPlaceholder(
              title: 'Khách sạn Mường Thanh Grand Hà Nội',
              address: 'Số 1, Phố Tràng Tiền, Phường Hoàn Kiếm, Hà Nội, Việt Nam',
              latitude: 21.0278,
              longitude: 105.8342,
              height: 200,
            ),
            
            const SizedBox(height: 24),
            
            // Test 2: Chỉ có tọa độ
            const Text(
              'Test 2: Chỉ có tọa độ',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const WebSafeMapPlaceholder(
              latitude: 21.0285,
              longitude: 105.8542,
              height: 150,
            ),
            
            const SizedBox(height: 24),
            
            // Test 3: Chỉ có địa chỉ
            const Text(
              'Test 3: Chỉ có địa chỉ',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const WebSafeMapPlaceholder(
              title: 'Khách sạn ABC',
              address: 'Số 123, Đường XYZ, Quận 1, TP.HCM',
              height: 180,
            ),
            
            const SizedBox(height: 24),
            
            // Test 4: Rỗng
            const Text(
              'Test 4: Không có thông tin',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const WebSafeMapPlaceholder(
              height: 160,
            ),
          ],
        ),
      ),
    );
  }
}