import 'package:flutter/material.dart';
import '../../models/accommodation.dart';
import '../../models/room.dart';
import '../../services/explore_service.dart';
import 'room/room_detail_screen.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

class AccommodationRoomsScreen extends StatefulWidget {
  final Accommodation accommodation;
  const AccommodationRoomsScreen({super.key, required this.accommodation});

  @override
  State<AccommodationRoomsScreen> createState() => _AccommodationRoomsScreenState();
}

class _AccommodationRoomsScreenState extends State<AccommodationRoomsScreen> {
  final _service = ExploreService();
  Future<List<RoomItem>>? _roomsFuture;

  @override
  void initState() {
    super.initState();
    _roomsFuture = _service.fetchRooms(page: 1, pageSize: 50, accommodationId: widget.accommodation.id);
  }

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.accommodation.name)),
      body: FutureBuilder<List<RoomItem>>(
        future: _roomsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final rooms = snapshot.data ?? const <RoomItem>[];
          if (rooms.isEmpty) {
            return Center(
              child: Text('Chưa có phòng của cơ sở này', style: theme.textTheme.bodyMedium),
            );
          }

          final sorted = [...rooms]
            ..sort((a, b) {
              final aFeatured = (a.hasPromotion || ((a.originalPrice ?? 0) > (a.price ?? 0)));
              final bFeatured = (b.hasPromotion || ((b.originalPrice ?? 0) > (b.price ?? 0)));
              if (aFeatured != bFeatured) return bFeatured ? 1 : -1;
              final ap = a.price ?? double.infinity;
              final bp = b.price ?? double.infinity;
              return ap.compareTo(bp);
            });

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: sorted.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final r = sorted[index];
              return _RoomCard(item: r, resolve: _resolveImageUrl);
            },
          );
        },
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final RoomItem item;
  final String? Function(String?)? resolve;
  const _RoomCard({required this.item, this.resolve});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resolved = resolve?.call(item.imageUrl) ?? item.imageUrl;
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => RoomDetailScreen(room: item)),
        );
      },
      child: Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              bottomLeft: Radius.circular(16),
            ),
            child: SizedBox(
              width: 96,
              height: 80,
              child: (resolved != null && resolved.isNotEmpty)
                  ? Image.network(resolved, fit: BoxFit.cover)
                  : Container(
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.bed, size: 32),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(item.name, style: theme.textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      if (item.hasPromotion)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Tooltip(
                            message: item.promotionDescription ?? item.promotionName ?? 'Khuyến mãi',
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text('Khuyến mãi', style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSecondaryContainer)),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (item.description != null && item.description!.isNotEmpty)
                    Text(item.description!, style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (item.hasPromotion && item.originalPrice != null)
                        Text(
                          _fmtCurrency(item.originalPrice!),
                          style: theme.textTheme.bodySmall?.copyWith(
                            decoration: TextDecoration.lineThrough,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      if (item.hasPromotion && item.originalPrice != null) const SizedBox(width: 8),
                      if (item.price != null)
                        Text(
                          _fmtCurrency(item.price!),
                          style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700),
                        )
                      else
                        Text('Liên hệ', style: theme.textTheme.titleSmall),
                    ],
                  )
                ],
              ),
            ),
          )
        ],
      ),
      ),
    );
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
}
