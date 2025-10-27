import 'package:flutter/material.dart';
import '../../widgets/openstreet_map_widget.dart';

class AccommodationsMapScreen extends StatelessWidget {
  const AccommodationsMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bản đồ cơ sở lưu trú'),
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      body: const Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tất cả cơ sở lưu trú',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 16),
            Expanded(
              child: OpenStreetMapWidget(
                showControls: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}