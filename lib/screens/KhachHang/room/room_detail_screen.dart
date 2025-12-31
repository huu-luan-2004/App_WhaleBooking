import 'package:flutter/material.dart';
import '../../../models/room.dart';
import '../../../services/promotions_service.dart';
import '../booking/booking_detail_screen.dart';
import '../../../widgets/room_location_widget.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:hotel_booking_app/config/api_config.dart';
import 'dart:math' as math;
import '../../../services/room_service.dart';
import '../../../services/accommodation_service.dart';
import '../../../services/explore_service.dart';
import '../../../services/ratings_service.dart';
import '../../../services/booking_service.dart';

class RoomDetailScreen extends StatelessWidget {
  final RoomItem room;
  const RoomDetailScreen({super.key, required this.room});

  String _baseOrigin() => ApiConfig.baseOrigin;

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
  final hasDiscount = room.hasPromotion && room.originalPrice != null;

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
                      Expanded(
                        child: Row(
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
                      ),
                      if (room.hasPromotion)
                        Tooltip(
                          message: room.promotionDescription ?? room.promotionName ?? 'Khuyến mãi',
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text('Khuyến mãi', style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSecondaryContainer)),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _openPreview(context),
                      icon: const Icon(Icons.visibility_outlined),
                      label: const Text('Xem trước giá (mã khuyến mãi)'),
                    ),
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
                  // Đánh giá phòng
                  Text('Đánh giá', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  _RoomRatingsSection(roomId: room.id),
                  const SizedBox(height: 16),
                  // Phòng ở gần (theo địa chỉ lân cận)
                  Text('Phòng ở gần', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  NearbyRoomsSection(currentRoom: room),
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

class _RoomRatingsSection extends StatefulWidget {
  final int roomId;
  const _RoomRatingsSection({super.key, required this.roomId});

  @override
  State<_RoomRatingsSection> createState() => _RoomRatingsSectionState();
}

class _RoomRatingsSectionState extends State<_RoomRatingsSection> {
  final RatingsService _service = RatingsService();
  final BookingService _bookingSvc = BookingService();
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _summary;
  List<Map<String, dynamic>> _ratings = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await _service.getRoomRatings(roomId: widget.roomId, page: 1, limit: 5);
      setState(() {
        _summary = (data?['summary'] as Map?)?.cast<String, dynamic>();
        _ratings = (data?['ratings'] as List? ?? [])
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList();
        _loading = false;
      });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<List<Map<String, dynamic>>> _getEligibleBookings() async {
    // Only allow ratings if user has a booking for this room and has already checked out
    final list = await _bookingSvc.getUserBookings();
    final now = DateTime.now();
    List<Map<String, dynamic>> eligible = [];
    for (final b in list) {
      final roomIdFields = [
        b['IdPhong'], b['idPhong'], b['RoomId'], b['roomId'], b['P_IdPhong'],
      ];
      int? rid;
      for (final v in roomIdFields) {
        if (v is int) { rid = v; break; }
        if (v is String) { final p = int.tryParse(v); if (p != null) { rid = p; break; } }
      }
      if (rid != widget.roomId) continue;
      final endRaw = (b['NgayTraPhong'] ?? b['ngayTraPhong'] ?? b['CheckOut'] ?? b['checkOut'])?.toString();
      final end = DateTime.tryParse(endRaw ?? '');
      if (end != null && now.isAfter(end)) {
        eligible.add(b);
      }
    }
    return eligible;
  }

  void _openCreateDialog() {
    int rating = 5;
    final commentCtrl = TextEditingController();
    bool isAnon = false;
    int? selectedBookingId;
    () async {
      final eligible = await _getEligibleBookings();
      if (!mounted) return;
      if (eligible.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bạn chỉ có thể đánh giá sau khi đã trả phòng.')));
        return;
      }
      // Preselect first eligible booking
      selectedBookingId = _extractBookingId(eligible.first);
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (ctx) {
          final theme = Theme.of(ctx);
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SafeArea(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: StatefulBuilder(
                    builder: (ctx, setState) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Viết đánh giá', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Text('Chọn đơn đã trả phòng', style: theme.textTheme.bodySmall),
                        const SizedBox(height: 6),
                        DropdownButton<int>(
                          value: selectedBookingId,
                          isExpanded: true,
                          items: eligible.map((b) {
                            final id = _extractBookingId(b);
                            final ci = DateTime.tryParse((b['NgayNhanPhong'] ?? b['ngayNhanPhong'] ?? b['CheckIn'] ?? b['checkIn'] ?? '').toString());
                            final co = DateTime.tryParse((b['NgayTraPhong'] ?? b['ngayTraPhong'] ?? b['CheckOut'] ?? b['checkOut'] ?? '').toString());
                            final label = (ci != null && co != null)
                                ? 'Đơn #$id • ${ci.day}/${ci.month} - ${co.day}/${co.month}'
                                : 'Đơn #$id';
                            return DropdownMenuItem<int>(value: id, child: Text(label));
                          }).toList(),
                          onChanged: (v) => setState(() => selectedBookingId = v),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Text('Điểm:'),
                            const SizedBox(width: 12),
                            DropdownButton<int>(
                              value: rating,
                              items: List.generate(5, (i) => i+1)
                                  .map((v) => DropdownMenuItem<int>(value: v, child: Text('$v')))
                                  .toList(),
                              onChanged: (v) { if (v != null) setState(() => rating = v); },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: commentCtrl,
                          minLines: 2,
                          maxLines: 5,
                          decoration: const InputDecoration(
                            labelText: 'Nhận xét (tùy chọn)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Checkbox(value: isAnon, onChanged: (v) => setState(() => isAnon = v ?? false)),
                            const Text('Ẩn danh')
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () async {
                              if (rating < 1 || rating > 5) {
                                ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Điểm phải từ 1 đến 5')));
                                return;
                              }
                              if (selectedBookingId == null) {
                                ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Vui lòng chọn đơn đã trả phòng')));
                                return;
                              }
                              final (ok, _, msg) = await _service.createRating(
                                roomId: widget.roomId,
                                rating: rating,
                                comment: commentCtrl.text.trim().isNotEmpty ? commentCtrl.text.trim() : null,
                                isAnonymous: isAnon,
                                bookingId: selectedBookingId,
                              );
                              if (!mounted) return;
                              if (ok) {
                                Navigator.of(ctx).pop();
                                _load();
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã gửi đánh giá')));
                              } else {
                                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(msg ?? 'Gửi đánh giá thất bại')));
                              }
                            },
                            child: const Text('Gửi đánh giá'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
    }();
  }

  int? _extractBookingId(Map<String, dynamic> b) {
    final v = b['Id'] ?? b['id'] ?? b['BookingId'] ?? b['bookingId'] ?? b['MaDatPhong'] ?? b['maDatPhong'];
    if (v is int) return v;
    if (v is String) return int.tryParse(v);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_loading) return const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()));
    if (_error != null) return Text(_error!, style: TextStyle(color: theme.colorScheme.error));

    final avg = (_summary?['averageRating'] ?? _summary?['avg'] ?? _summary?['Average'])?.toString();
    final total = (_summary?['totalRatings'] ?? _summary?['total'])?.toString();
    final dist = (_summary?['ratingStats'] ?? _summary?['distribution']) as Map?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Điểm trung bình: ${avg ?? '-'}', style: theme.textTheme.bodyMedium),
                  Text('Tổng đánh giá: ${total ?? '0'}', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: _openCreateDialog,
              icon: const Icon(Icons.rate_review_outlined),
              label: const Text('Viết đánh giá'),
            )
          ],
        ),
        const SizedBox(height: 8),
        if (dist != null && dist.isNotEmpty) ...[
          ...[5,4,3,2,1].map((star) {
            final count = (dist['$star'] ?? dist[star] ?? 0);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  SizedBox(width: 40, child: Text('$star★')),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: ((count is num) && (total != null && num.tryParse(total!) != null) && num.tryParse(total!)! > 0)
                          ? (count.toDouble() / num.tryParse(total!)!.toDouble())
                          : 0.0,
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(count.toString()),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
        ],
        if (_ratings.isEmpty) Text('Chưa có đánh giá', style: theme.textTheme.bodyMedium) else ..._ratings.map((r) => _RatingTile(item: r)),
      ],
    );
  }
}

class _RatingTile extends StatelessWidget {
  final Map<String, dynamic> item;
  const _RatingTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = item['TenNguoiDung'] ?? item['tenNguoiDung'] ?? (item['IsAnonymous'] == true ? 'Ẩn danh' : 'Khách');
    final comment = item['Comment'] ?? item['comment'] ?? '';
    final rating = item['Rating'] ?? item['rating'] ?? 0;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0),
      leading: CircleAvatar(child: Text(rating.toString())),
      title: Text(name.toString(), overflow: TextOverflow.ellipsis),
      subtitle: comment.toString().isNotEmpty ? Text(comment.toString(), maxLines: 2, overflow: TextOverflow.ellipsis) : null,
    );
  }
}

extension on RoomDetailScreen {
  void _openPreview(BuildContext context) {
    final service = PromotionsService();
    final theme = Theme.of(context);
    final maCtrl = TextEditingController();
    DateTime now = DateTime.now();
    DateTime checkin = now;
    DateTime checkout = now.add(const Duration(days: 1));
    Map<String, dynamic>? result;
    bool loading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            Future<void> pickDate(bool isCheckin) async {
              final init = isCheckin ? checkin : checkout;
              final picked = await showDatePicker(
                context: ctx,
                initialDate: init,
                firstDate: DateTime.now().subtract(const Duration(days: 0)),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (picked != null) {
                setState(() {
                  if (isCheckin) {
                    checkin = picked;
                    if (!checkout.isAfter(checkin)) checkout = checkin.add(const Duration(days: 1));
                  } else {
                    checkout = picked.isAfter(checkin) ? picked : checkin.add(const Duration(days: 1));
                  }
                });
              }
            }

            String fmtDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0') }';
            String fmtCurrency(num v) {
              final s = v.toStringAsFixed(0);
              final buf = StringBuffer();
              for (int i = 0; i < s.length; i++) {
                final idx = s.length - i;
                buf.write(s[i]);
                if (idx > 1 && idx % 3 == 1) buf.write('.');
              }
              return '${buf.toString()} ₫';
            }

            Future<void> doPreview() async {
              setState(() => loading = true);
              final (ok, data, message) = await service.preview(
                roomId: room.id,
                ma: maCtrl.text.trim().isEmpty ? null : maCtrl.text.trim(),
                checkin: fmtDate(checkin),
                checkout: fmtDate(checkout),
              );
              setState(() {
                loading = false;
                result = ok ? data : {'error': message};
              });
            }

            Widget resultView() {
              if (loading) return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
              if (result == null) return const SizedBox.shrink();
              if (result!['error'] != null) {
                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(result!['error'].toString(), style: TextStyle(color: theme.colorScheme.error)),
                );
              }
              final giaGoc = (result!['GiaGoc'] ?? result!['giaGoc']) as num?;
              final giaApDung = (result!['GiaApDung'] ?? result!['giaApDung']) as num?;
              final coKm = (result!['CoKhuyenMai'] ?? result!['coKhuyenMai']) == true;
              final soDem = (result!['SoDem'] ?? result!['soDem']) as num?;
              final km = result!['KhuyenMai'] as Map?;
              final kmName = km != null ? (km['Ten'] ?? km['ten'] ?? km['Name'] ?? km['name'])?.toString() : null;
              final kmDesc = km != null ? (km['MoTa'] ?? km['moTa'] ?? km['Description'] ?? km['description'])?.toString() : null;
              final giam = (giaGoc != null && giaApDung != null) ? (giaGoc - giaApDung) : null;
              final percent = (giaGoc != null && giaApDung != null && giaGoc > 0) ? ((giam! / giaGoc) * 100) : null;

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (giaGoc != null)
                      Text('Giá gốc: ${fmtCurrency(giaGoc)}', style: const TextStyle(decoration: TextDecoration.lineThrough)),
                    if (giaApDung != null) ...[
                      const SizedBox(height: 4),
                      Text('Giá áp dụng: ${fmtCurrency(giaApDung)}', style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w700)),
                    ],
                    if (giam != null && giam > 0) ...[
                      const SizedBox(height: 4),
                      Text('Giảm: ${fmtCurrency(giam)} ${percent != null ? '(${percent.toStringAsFixed(0)}%)' : ''}'),
                    ],
                    if (soDem != null) ...[
                      const SizedBox(height: 4),
                      Text('Số đêm: $soDem'),
                    ],
                    if (coKm && (kmName != null || kmDesc != null)) ...[
                      const SizedBox(height: 8),
                      Text('Khuyến mãi: ${kmName ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      if (kmDesc != null) Text(kmDesc),
                    ],
                  ],
                ),
              );
            }

            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: SafeArea(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Xem trước giá', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),
                        TextField(
                          controller: maCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Mã khuyến mãi (tùy chọn)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => pickDate(true),
                                child: Text('Check‑in: ${fmtDate(checkin)}'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => pickDate(false),
                                child: Text('Check‑out: ${fmtDate(checkout)}'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: loading ? null : doPreview,
                            child: const Text('Tính giá'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        resultView(),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class NearbyRoomsSection extends StatefulWidget {
  final RoomItem currentRoom;
  const NearbyRoomsSection({super.key, required this.currentRoom});

  @override
  State<NearbyRoomsSection> createState() => _NearbyRoomsSectionState();
}

class _NearbyRoomsSectionState extends State<NearbyRoomsSection> {
  final RoomService _roomService = RoomService();
  final AccommodationService _accService = AccommodationService();
  final ExploreService _exploreService = ExploreService();

  bool _loading = true;
  String? _error;
  List<(_RoomWithAcc acc, RoomItem room)> _items = [];

  @override
  void initState() {
    super.initState();
    _loadNearby();
  }

  // Haversine distance in kilometers
  double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371.0; // Earth radius (km)
    final dLat = _deg2rad(lat2 - lat1);
    final dLon = _deg2rad(lon2 - lon1);
    final a = (math.sin(dLat / 2) * math.sin(dLat / 2)) +
        math.cos(_deg2rad(lat1)) * math.cos(_deg2rad(lat2)) * (math.sin(dLon / 2) * math.sin(dLon / 2));
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return R * c;
  }

  double _deg2rad(double deg) => deg * (math.pi / 180.0);

  Future<void> _loadNearby() async {
    try {
      setState(() {
        _loading = true;
        _error = null;
      });

      // 1) Xác định city của phòng hiện tại thông qua cơ sở lưu trú
      // Lấy accommodationId từ phòng hoặc từ chi tiết phòng
      int? accId = widget.currentRoom.accommodationId;
      RoomDetailWithLocation? detail;
      if (accId == null || accId == 0) {
        detail = await _roomService.fetchRoomById(widget.currentRoom.id);
        accId = detail?.idCoSoLuuTru;
      }

      String? targetCity;
      // Thử tìm city qua danh sách accommodations (public) có trường city
      final accList = await _exploreService.fetchAccommodations(page: 1, pageSize: 200);
      if (accId != null && accId > 0) {
        // Tìm bản ghi accommodation tương ứng để lấy city
        var found = null as dynamic;
        for (final a in accList) {
          if (a.id == accId) { found = a; break; }
        }
        if (found != null) {
          targetCity = (found as dynamic).city?.trim();
        }
      }
      // Nếu vẫn chưa có, suy luận bằng khoảng cách (fallback)
  if (targetCity == null || targetCity.isEmpty) {
        // Nếu chưa có detail thì lấy để có toạ độ cho fallback
        detail ??= await _roomService.fetchRoomById(widget.currentRoom.id);
        if (detail == null) {
          setState(() {
            _loading = false;
            _items = [];
          });
          return;
        }

        await _loadByDistanceFallback(detail);
        return;
      }

      // 2) Lọc các cơ sở cùng city
  final cityLower = targetCity.toLowerCase();
      final accsSameCity = accList.where((a) => (a.city ?? '').toLowerCase() == cityLower).toList();
      if (accsSameCity.isEmpty) {
        // Fallback qua khoảng cách nếu không có city match
        detail ??= await _roomService.fetchRoomById(widget.currentRoom.id);
        if (detail != null) {
          await _loadByDistanceFallback(detail);
          return;
        }
        setState(() {
          _loading = false;
          _items = [];
        });
        return;
      }

      // 3) Lấy phòng theo từng cơ sở trong thành phố đó
      final collected = <(_RoomWithAcc, RoomItem)>[];
      for (final acc in accsSameCity) {
        final rooms = await _exploreService.fetchRooms(accommodationId: acc.id, page: 1, pageSize: 5);
        for (final r in rooms) {
          if (r.id == widget.currentRoom.id) continue; // loại trừ phòng hiện tại
          collected.add((_RoomWithAcc(acc.id, acc.name, acc.city ?? ''), r));
        }
        if (collected.length >= 12) break; // giới hạn tổng số hiển thị
      }

      setState(() {
        _items = collected;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = 'Đã xảy ra lỗi: $e';
      });
    }
  }

  Future<void> _loadByDistanceFallback(RoomDetailWithLocation detail) async {
    // Lấy danh sách cơ sở có toạ độ, chọn các cơ sở gần nhất theo bán kính 10km
    final accs = await _accService.fetchAccommodationsWithLocation(page: 1, pageSize: 100);
    if (accs.isEmpty) {
      setState(() {
        _loading = false;
        _items = [];
      });
      return;
    }

    final withDist = accs
        .map((a) => (
              acc: a,
              dist: _distanceKm(detail.viDo, detail.kinhDo, a.viDo, a.kinhDo),
            ))
        .where((e) => e.dist.isFinite && e.dist >= 0)
        .toList()
      ..sort((a, b) => a.dist.compareTo(b.dist));

    final nearbyAccs = withDist.where((e) => e.dist <= 10.0).take(5).toList();
    if (nearbyAccs.isEmpty) {
      setState(() {
        _loading = false;
        _items = [];
      });
      return;
    }

    final collected = <(_RoomWithAcc, RoomItem)>[];
    for (final e in nearbyAccs) {
      final rooms = await _exploreService.fetchRooms(accommodationId: e.acc.id, page: 1, pageSize: 3);
      for (final r in rooms) {
        if (r.id == widget.currentRoom.id) continue;
        collected.add((_RoomWithAcc(e.acc.id, e.acc.tenCoSo, e.acc.fullAddress), r));
      }
      if (collected.length >= 8) break;
    }

    setState(() {
      _items = collected;
      _loading = false;
    });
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

    if (_loading) {
      return const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
      );
    }
    if (_items.isEmpty) {
  return const Text('Không có phòng nào ở gần.');
    }

    return Column(
      children: _items.map((pair) {
        final acc = pair.$1; // _RoomWithAcc
        final r = pair.$2; // RoomItem
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => RoomDetailScreen(room: r)),
              );
            },
            child: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Ảnh
                  ClipRRect(
                    borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), bottomLeft: Radius.circular(12)),
                    child: SizedBox(
                      width: 110,
                      height: 80,
                      child: (r.imageUrl != null && r.imageUrl!.isNotEmpty)
                          ? Image.network(r.imageUrl!, fit: BoxFit.cover)
                          : Container(color: theme.colorScheme.surface, child: const Icon(Icons.bed, size: 28)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Nội dung
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          if (r.price != null)
                            Text(_fmtCurrency(r.price!), style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.location_on_outlined, size: 16),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  acc.address,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _RoomWithAcc {
  final int id;
  final String name;
  final String address;
  const _RoomWithAcc(this.id, this.name, this.address);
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
