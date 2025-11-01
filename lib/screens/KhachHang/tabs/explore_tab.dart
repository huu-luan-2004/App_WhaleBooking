import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
// No environment-specific host logic needed; backend serves absolute image URLs

import '../../../models/accommodation.dart';
import '../../../models/room.dart';
import '../../../services/explore_service.dart';
import '../room/room_detail_screen.dart';
import '../accommodation_rooms_screen.dart';
import '../accommodations_map_screen.dart';
import '../../openstreetmap_test.dart';

class ExploreTab extends StatefulWidget {
  const ExploreTab({super.key});

  @override
  State<ExploreTab> createState() => ExploreTabState();
}

class ExploreTabState extends State<ExploreTab> {
  final _searchCtrl = TextEditingController();
  final _service = ExploreService();

  Future<List<Accommodation>>? _accFuture;
  Future<List<RoomItem>>? _roomsFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final q = _searchCtrl.text.trim();
    setState(() {
      _accFuture = _service.fetchAccommodations(q: q, page: 1, pageSize: 8);
      // Luôn tải tất cả phòng cho mục "Phòng nổi bật" (tăng pageSize để thấy nhiều hơn)
      _roomsFuture = _service.fetchRooms(page: 1, pageSize: 100);
    });
  }

  // Expose search call for parent AppBar
  void performSearch(String query) {
    _searchCtrl.text = query;
    _load();
  }

  Future<void> _refresh() async {
    _load();
    // chờ cả hai future nếu đang có
    final futures = <Future<dynamic>>[];
    if (_accFuture != null) futures.add(_accFuture!);
    if (_roomsFuture != null) futures.add(_roomsFuture!);
    if (futures.isNotEmpty) {
      await Future.wait(futures);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            // Giảm khoảng trống phía trên để phần "nổi bật" xuất hiện sát AppBar hơn
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Bỏ các SizedBox dư thừa phía trên

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Khách sạn nổi bật', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    Row(
                      children: [
                        if (kDebugMode)
                          IconButton(
                            icon: const Icon(Icons.map_outlined),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const OpenStreetMapTestScreen(),
                                ),
                              );
                            },
                            tooltip: 'OpenStreetMap',
                          ),
                        IconButton(
                          icon: const Icon(Icons.map),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const AccommodationsMapScreen(),
                              ),
                            );
                          },
                          tooltip: 'Xem bản đồ',
                        ),
                        IconButton(
                          icon: const Icon(Icons.tune),
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bộ lọc đang phát triển')));
                          },
                        ),
                      ],
                    ),
                  ],
                ),

                FutureBuilder<List<Accommodation>>(
                  future: _accFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const SizedBox(height: 280, child: Center(child: CircularProgressIndicator()));
                    }
                    final accs = snapshot.data ?? const <Accommodation>[];
                    if (accs.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text('Chưa có cơ sở lưu trú', style: theme.textTheme.bodyMedium),
                      );
                    }
                    // Xếp 2 hàng và kéo ngang: gom mỗi 2 cơ sở thành một cột
                    final columns = <List<Accommodation>>[];
                    for (int i = 0; i < accs.length; i += 2) {
                      final end = (i + 2 < accs.length) ? i + 2 : accs.length;
                      columns.add(accs.sublist(i, end));
                    }
                    return SizedBox(
                      height: 280,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: columns.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final col = columns[index];
                          return Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  final a = col[0];
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => AccommodationRoomsScreen(accommodation: a),
                                    ),
                                  );
                                },
                                child: _HotelPill(name: col[0].name, imageUrl: col[0].imageUrl, selected: false),
                              ),
                              const SizedBox(height: 12),
                              if (col.length > 1)
                                InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    final a = col[1];
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => AccommodationRoomsScreen(accommodation: a),
                                      ),
                                    );
                                  },
                                  child: _HotelPill(name: col[1].name, imageUrl: col[1].imageUrl, selected: false),
                                ),
                            ],
                          );
                        },
                      ),
                    );
                  },
                ),

                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Phòng nổi bật', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    IconButton(
                      icon: const Icon(Icons.filter_list),
                      onPressed: () {},
                    )
                  ],
                ),

                FutureBuilder<List<RoomItem>>(
                  future: _roomsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final rooms = snapshot.data ?? const <RoomItem>[];
                    // Đẩy phòng nổi bật (có khuyến mãi/giảm giá) lên trước
                    final sorted = [...rooms]
                      ..sort((a, b) {
                        final aFeatured = (a.hasPromotion || ((a.originalPrice ?? 0) > (a.price ?? 0)));
                        final bFeatured = (b.hasPromotion || ((b.originalPrice ?? 0) > (b.price ?? 0)));
                        if (aFeatured != bFeatured) return bFeatured ? 1 : -1; // featured trước
                        // Nếu cùng trạng thái, ưu tiên giá thấp hơn
                        final ap = a.price ?? double.infinity;
                        final bp = b.price ?? double.infinity;
                        return ap.compareTo(bp);
                      });
                    if (rooms.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text('Chưa có phòng để hiển thị', style: theme.textTheme.bodyMedium),
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: sorted.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final r = sorted[index];
                        return _RoomCard(item: r);
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// SearchBar removed from body; AppBar now hosts search UI

class _HotelPill extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final bool selected;
  const _HotelPill({required this.name, this.imageUrl, this.selected = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? theme.colorScheme.primary : Colors.transparent,
                width: 2,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AspectRatio(
                aspectRatio: 1,
                child: imageUrl != null && imageUrl!.isNotEmpty
                    ? Image.network(
                        imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: const Icon(Icons.hotel, size: 32),
                        ),
                      )
                    : Container(
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: const Icon(Icons.hotel, size: 32),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          )
        ],
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final RoomItem item;
  const _RoomCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                child: (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                    ? Image.network(
                        item.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: const Icon(Icons.bed, size: 32),
                        ),
                      )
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
    // Simple VND formatting without intl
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
