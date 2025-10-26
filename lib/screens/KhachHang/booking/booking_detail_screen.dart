import 'package:flutter/material.dart';
import '../../../models/room.dart';
import '../../../services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'payment_screen.dart';
import '../../../services/booking_service.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

class BookingDetailScreen extends StatefulWidget {
  final RoomItem room;
  const BookingDetailScreen({super.key, required this.room});

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  DateTimeRange? _range;
  int _guests = 2;
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _loadingProfile = true;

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

  int get nights => _range == null ? 0 : _range!.duration.inDays;

  num? get totalPrice {
    if (widget.room.price == null || nights == 0) return null;
    return widget.room.price! * nights;
  }

  @override
  void initState() {
    super.initState();
    _prefillContact();
  }

  Future<void> _prefillContact() async {
    try {
      final auth = AuthService();
      final (ok, data, _) = await auth.getUserProfile();
      if (ok && data != null) {
        _nameCtrl.text = data.name;
        if (data.phone != null && data.phone!.trim().isNotEmpty) {
          _phoneCtrl.text = data.phone!.trim();
        }
      } else {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
            _nameCtrl.text = user.displayName!.trim();
          }
          if (user.phoneNumber != null && user.phoneNumber!.trim().isNotEmpty) {
            _phoneCtrl.text = user.phoneNumber!.trim();
          }
        }
      }
    } catch (_) {
      // ignore
    } finally {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final initStart = now.add(const Duration(days: 1));
    final initEnd = now.add(const Duration(days: 2));
    final result = await showDateRangePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDateRange: _range ?? DateTimeRange(start: initStart, end: initEnd),
    );
    if (result != null) setState(() => _range = result);
  }

  Future<void> _confirmBooking() async {
    if (_range == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng chọn ngày nhận/trả phòng.')));
      return;
    }
    if (_nameCtrl.text.trim().isEmpty || _phoneCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng nhập họ tên và số điện thoại.')));
      return;
    }

    final svc = BookingService();
    final start = _range!.start;
    final end = _range!.end;
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final result = await svc.createBooking(
      roomId: widget.room.id,
      checkIn: start,
      checkOut: end,
      guests: _guests,
      contactName: name,
      contactPhone: phone,
      totalPrice: totalPrice,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    final (ok, id, message) = result;
    if (!ok || id == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message ?? 'Tạo đơn thất bại')));
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PaymentScreen(
          bookingId: id,
          roomName: widget.room.name,
          dateRange: _range!,
          guests: _guests,
          totalPrice: totalPrice,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resolved = _resolveImageUrl(widget.room.imageUrl);

    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết đặt phòng')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nights > 0 ? '$nights đêm' : 'Chưa chọn ngày', style: theme.textTheme.labelMedium),
                    if (totalPrice != null)
                      Text(_fmtCurrency(totalPrice!), style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _confirmBooking,
                  child: const Text('Xác nhận đặt'),
                ),
              )
            ],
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
                  Text(widget.room.name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  if (widget.room.price != null)
                    Text(_fmtCurrency(widget.room.price!), style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),

                  // Date range
                  Text('Ngày nhận - trả phòng', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _pickDates,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.colorScheme.outlineVariant),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_month_outlined),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                _range == null
                  ? 'Chọn ngày'
                  : '${_range!.start.day}/${_range!.start.month} - ${_range!.end.day}/${_range!.end.month} ($nights đêm)',
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                          Text('Thay đổi', style: TextStyle(color: theme.colorScheme.primary)),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  // Guests
                  Text('Số khách', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => setState(() => _guests = (_guests > 1) ? _guests - 1 : 1),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text('$_guests', style: theme.textTheme.titleMedium),
                      IconButton(
                        onPressed: () => setState(() => _guests++),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  // Contact
                  Text('Thông tin liên hệ', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Họ và tên',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Số điện thoại',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (_loadingProfile) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: theme.colorScheme.primary)),
                        const SizedBox(width: 8),
                        Text('Đang tải thông tin liên hệ...', style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),

                  // Summary
                  Text('Tóm tắt', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  _SummaryRow(label: 'Số đêm', value: nights > 0 ? '$nights' : '-'),
                  _SummaryRow(label: 'Số khách', value: '$_guests'),
                  _SummaryRow(label: 'Đơn giá', value: widget.room.price != null ? _fmtCurrency(widget.room.price!) : 'Liên hệ'),
                  _SummaryRow(label: 'Tổng tiền', value: totalPrice != null ? _fmtCurrency(totalPrice!) : '-'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(value, style: theme.textTheme.titleSmall),
        ],
      ),
    );
  }
}
