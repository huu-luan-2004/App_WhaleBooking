import 'package:flutter/material.dart';
import '../../../models/room.dart';
import '../booking/booking_detail_screen.dart';
import '../../../widgets/room_location_widget.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

class RoomDetailScreen extends StatelessWidget {
  final RoomItem room;
  const RoomDetailScreen({super.key, required this.room});

  String _baseOrigin() {
    if (kIsWeb) return 'http://localhost:5000';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:5000';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return 'http://localhost:5000';
    }
  }

  String? _resolveImageUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    final u = url.trim();
    if (u.startsWith('http://') || u.startsWith('https://')) return u;
    final origin = _baseOrigin();
    if (u.startsWith('/')) return '$origin$u';
    return '$origin/$u';
  }

  String _fmtCurrency(num v) {
    final s = v.toStringAsFixed(0);
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final idx = s.length - i;
      buf.write(s[i]);
      if (idx > 1 && idx % 3 == 1) buf.write('.');
    }
    return '${buf.toString()} ₫/đêm';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resolved = _resolveImageUrl(room.imageUrl);
    final hasDiscount = (room.originalPrice != null && room.price != null && room.originalPrice! > room.price!);

    return Scaffold(
      appBar: AppBar(title: Text(room.name)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => BookingDetailScreen(room: room),
                  ),
                );
              },
              child: const Text('Đặt ngay'),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: (resolved != null && resolved.isNotEmpty)
                  ? Image.network(resolved, fit: BoxFit.cover)
                  : Container(
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: const Center(child: Icon(Icons.bed, size: 64)),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(room.name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (hasDiscount)
                        Text(
                          _fmtCurrency(room.originalPrice!),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            decoration: TextDecoration.lineThrough,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      if (hasDiscount) const SizedBox(width: 8),
                      if (room.price != null)
                        Text(
                          _fmtCurrency(room.price!),
                          style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w800),
                        )
                      else
                        Text('Liên hệ', style: theme.textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (room.description != null && room.description!.isNotEmpty) ...[
                    Text('Mô tả', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text(room.description!, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 16),
                  ],
                  Text('Tiện nghi', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: const [
                      _AmenityChip(icon: Icons.wifi, label: 'Wi‑Fi'),
                      _AmenityChip(icon: Icons.ac_unit, label: 'Điều hòa'),
                      _AmenityChip(icon: Icons.tv, label: 'TV'),
                      _AmenityChip(icon: Icons.local_parking, label: 'Bãi đỗ'),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Vị trí phòng - sử dụng API thực
                  Text('Vị trí', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  RoomLocationWidget(
                    roomId: room.id,
                    mapHeight: 200,
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmenityChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _AmenityChip({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
