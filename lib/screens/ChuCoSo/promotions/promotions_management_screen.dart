import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/room.dart';
import '../../../services/promotions_service.dart';

class PromotionsManagementScreen extends StatefulWidget {
  const PromotionsManagementScreen({super.key});

  @override
  State<PromotionsManagementScreen> createState() => _PromotionsManagementScreenState();
}

class _PromotionsManagementScreenState extends State<PromotionsManagementScreen> {
  final _service = PromotionsService();

  final TextEditingController _accommodationIdCtrl = TextEditingController();
  final TextEditingController _promotionIdCtrl = TextEditingController();

  final TextEditingController _codeCtrl = TextEditingController();
  final TextEditingController _checkinCtrl = TextEditingController();
  final TextEditingController _checkoutCtrl = TextEditingController();

  bool _loading = false;
  List<RoomItem> _rooms = [];
  final Set<int> _selectedRoomIds = <int>{};

  @override
  void initState() {
    super.initState();
    _fetchRooms();
  }

  @override
  void dispose() {
    _accommodationIdCtrl.dispose();
    _promotionIdCtrl.dispose();
    _codeCtrl.dispose();
    _checkinCtrl.dispose();
    _checkoutCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchRooms() async {
    setState(() => _loading = true);
    final int? accId = int.tryParse(_accommodationIdCtrl.text.trim());
    final rooms = await _service.fetchRoomsForOwner(accommodationId: accId);
    setState(() {
      _rooms = rooms;
      _selectedRoomIds.clear();
      _loading = false;
    });
  }

  Future<void> _assign(bool assign) async {
    final promoId = int.tryParse(_promotionIdCtrl.text.trim());
    if (promoId == null) {
      _showSnack('Vui lòng nhập ID khuyến mãi hợp lệ');
      return;
    }
    if (_selectedRoomIds.isEmpty) {
      _showSnack('Vui lòng chọn phòng');
      return;
    }
    setState(() => _loading = true);
    try {
      if (assign) {
        final (ok, message, assigned) = await _service.assignPromotion(
          idKhuyenMai: promoId,
          roomIds: _selectedRoomIds.toList(),
        );
        _showSnack(ok ? 'Đã gán cho $assigned phòng' : message);
      } else {
        final (ok, message, removed) = await _service.unassignPromotion(
          idKhuyenMai: promoId,
          roomIds: _selectedRoomIds.toList(),
        );
        _showSnack(ok ? 'Đã bỏ gán ở $removed phòng' : message);
      }
      await _fetchRooms();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toggleSelectAll(bool? value) {
    setState(() {
      if (value == true) {
        _selectedRoomIds.addAll(_rooms.map((e) => e.id));
      } else {
        _selectedRoomIds.clear();
      }
    });
  }

  Future<void> _openPreview(RoomItem room) async {
    _codeCtrl.clear();
    _checkinCtrl.clear();
    _checkoutCtrl.clear();
    Map<String, dynamic>? data;
    bool loading = false;

    Future<void> runPreview() async {
      loading = true;
      setState(() {});
      final (ok, d, message) = await _service.preview(
        roomId: room.id,
        ma: _codeCtrl.text.trim().isEmpty ? null : _codeCtrl.text.trim(),
        checkin: _checkinCtrl.text.trim().isEmpty ? null : _checkinCtrl.text.trim(),
        checkout: _checkoutCtrl.text.trim().isEmpty ? null : _checkoutCtrl.text.trim(),
      );
      if (!ok) {
        if (context.mounted) _showSnack(message);
      }
      data = d;
      loading = false;
      if (context.mounted) setState(() {});
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            String fmtMoney(num? n) => n == null ? '-' : NumberFormat.decimalPattern('vi_VN').format(n);
            final giaGoc = _getNum(data, ['GiaGoc', 'giaGoc']);
            final giaApDung = _getNum(data, ['GiaApDung', 'giaApDung', 'Gia', 'gia']);
            final tenKm = _getString(data, ['TenKhuyenMai', 'tenKhuyenMai', 'Ten', 'ten', 'Name', 'name']);
            final descKm = _getString(data, ['MoTa', 'moTa', 'Description', 'description']);
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 12,
                left: 16,
                right: 16,
                top: 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Xem trước giá - Phòng #${room.id}', style: Theme.of(ctx).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _codeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Mã khuyến mãi (tuỳ chọn)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: loading ? null : () => setSheet(() { _codeCtrl.clear(); }),
                      icon: const Icon(Icons.clear),
                      tooltip: 'Xoá mã',
                    )
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _checkinCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Check-in (yyyy-MM-dd)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _checkoutCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Check-out (yyyy-MM-dd)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: loading ? null : () async { await runPreview(); setSheet(() {}); },
                        icon: const Icon(Icons.visibility),
                        label: const Text('Xem trước'),
                      ),
                      const SizedBox(width: 12),
                      if (loading) const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (data != null) ...[
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Giá gốc'),
                        Text('${fmtMoney(giaGoc)} đ'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Giá áp dụng'),
                        Text('${fmtMoney(giaApDung)} đ', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    if (tenKm != null || descKm != null) ...[
                      const SizedBox(height: 8),
                      Text(tenKm ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                      if (descKm != null) Text(descKm),
                    ],
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  num? _getNum(Map<String, dynamic>? map, List<String> keys) {
    if (map == null) return null;
    for (final k in keys) {
      final v = map[k];
      if (v is num) return v;
      if (v is String) {
        final n = num.tryParse(v);
        if (n != null) return n;
      }
    }
    return null;
  }

  String? _getString(Map<String, dynamic>? map, List<String> keys) {
    if (map == null) return null;
    for (final k in keys) {
      final v = map[k];
      if (v != null) return v.toString();
    }
    return null;
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _fmtMoney(num? n) => n == null ? '-' : NumberFormat.decimalPattern('vi_VN').format(n);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý khuyến mãi phòng'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _fetchRooms,
            icon: const Icon(Icons.refresh),
            tooltip: 'Tải lại',
          )
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _accommodationIdCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Lọc theo ID cơ sở (tuỳ chọn)',
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: (_) => _fetchRooms(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _loading ? null : _fetchRooms,
                      icon: const Icon(Icons.search),
                      label: const Text('Lọc'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promotionIdCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'ID khuyến mãi',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _loading ? null : () => _assign(true),
                      child: const Text('Gán'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: _loading ? null : () => _assign(false),
                      child: const Text('Bỏ gán'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rooms.isEmpty
                    ? const Center(child: Text('Không có phòng'))
                    : Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: Row(
                              children: [
                                Checkbox(
                                  value: _selectedRoomIds.length == _rooms.length && _rooms.isNotEmpty,
                                  onChanged: _toggleSelectAll,
                                ),
                                const SizedBox(width: 4),
                                const Text('Chọn tất cả'),
                                const Spacer(),
                                Text('Đã chọn: ${_selectedRoomIds.length}'),
                              ],
                            ),
                          ),
                          const Divider(height: 1),
                          Expanded(
                            child: ListView.separated(
                              itemCount: _rooms.length,
                              separatorBuilder: (_, __) => const Divider(height: 1),
                              itemBuilder: (ctx, i) {
                                final room = _rooms[i];
                                final selected = _selectedRoomIds.contains(room.id);
                                final hasPromo = room.hasPromotion || ((room.originalPrice ?? 0) > (room.price ?? 0));
                                return ListTile(
                                  leading: Checkbox(
                                    value: selected,
                                    onChanged: (v) {
                                      setState(() {
                                        if (v == true) {
                                          _selectedRoomIds.add(room.id);
                                        } else {
                                          _selectedRoomIds.remove(room.id);
                                        }
                                      });
                                    },
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(child: Text(room.name)),
                                      if (hasPromo)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.red.shade50,
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: Colors.red.shade200),
                                          ),
                                          child: const Text('Khuyến mãi', style: TextStyle(color: Colors.red, fontSize: 12)),
                                        ),
                                    ],
                                  ),
                                  subtitle: Row(
                                    children: [
                                      if (room.originalPrice != null && (room.originalPrice ?? 0) > (room.price ?? 0))
                                        Text('${_fmtMoney(room.originalPrice)} đ', style: const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.grey)),
                                      const SizedBox(width: 6),
                                      Text('${_fmtMoney(room.price)} đ', style: const TextStyle(fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.visibility),
                                    tooltip: 'Xem trước giá',
                                    onPressed: () => _openPreview(room),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}
