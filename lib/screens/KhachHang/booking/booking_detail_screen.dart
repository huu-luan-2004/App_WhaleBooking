import 'package:flutter/material.dart';
import '../../../models/room.dart';
import '../../../services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../services/payment_service.dart';
import '../../../services/hold_service.dart';
import '../../../services/booking_service.dart';
import 'payment_webview.dart';
import 'booking_order_detail_screen.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:hotel_booking_app/config/api_config.dart';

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

  Future<void> _pickCheckIn() async {
    final now = DateTime.now();
    final firstDate = DateTime(now.year, now.month, now.day);
    final lastDate = firstDate.add(const Duration(days: 365));
    final init = _range?.start ?? firstDate.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) {
      setState(() {
        final start = DateTime(picked.year, picked.month, picked.day);
        DateTime end = _range?.end ?? start.add(const Duration(days: 1));
        if (!end.isAfter(start)) {
          end = start.add(const Duration(days: 1));
        }
        _range = DateTimeRange(start: start, end: end);
      });
    }
  }

  Future<void> _pickCheckOut() async {
    if (_range == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng chọn ngày nhận phòng trước.')));
      return;
    }
    final now = DateTime.now();
    final firstDate = _range!.start.add(const Duration(days: 1));
    final lastDate = DateTime(now.year, now.month, now.day).add(const Duration(days: 365));
    final init = _range!.end.isAfter(_range!.start)
        ? _range!.end
        : _range!.start.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) {
      setState(() {
        final end = DateTime(picked.year, picked.month, picked.day);
        final start = _range!.start;
        _range = DateTimeRange(start: start, end: end);
      });
    }
  }

  // Removed fancy bottom sheet date range selector in favor of simple pickers

  Future<void> _confirmBooking() async {
    if (_range == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng chọn ngày nhận/trả phòng.')));
      return;
    }
    if (_nameCtrl.text.trim().isEmpty || _phoneCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng nhập họ tên và số điện thoại.')));
      return;
    }

    final start = _range!.start;
    final end = _range!.end;
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    // Acquire a hold first to avoid race conditions and validate availability
    final holdSvc = HoldService();
    final (okHold, holdToken, holdMsg) = await holdSvc.acquireHold(
      roomId: widget.room.id,
      checkIn: start,
      checkOut: end,
      ttlMinutes: 15,
    );
    if (!okHold || holdToken == null || holdToken.isEmpty) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(holdMsg ?? 'Giữ chỗ thất bại, vui lòng thử lại.')));
      }
      return;
    }

    // Close loading to let user choose payment mode
    if (mounted) Navigator.of(context).pop();

    // Let user choose payment method (e.g., VNPay or Pay Later)
    final paymentMode = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: false,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Chọn phương thức thanh toán',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => Navigator.of(ctx).pop('vnpay'),
                  icon: const Icon(Icons.account_balance_wallet_outlined),
                  label: const Text('Thanh toán qua VNPay'),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(ctx).pop('pay-later'),
                  icon: const Icon(Icons.schedule_outlined),
                  label: const Text('Thanh toán sau / tại quầy'),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
                const SizedBox(height: 8),
                Text(
                  'Chọn VNPay để trả online ngay, hoặc Thanh toán sau để tạo đơn và trả sau.',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted) return;
    if (paymentMode == null) {
      // User cancelled selection
      return;
    }

    // Show loading again while initializing payment
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    if (paymentMode == 'pay-later') {
      // Create booking without online payment; mark method and bind hold
      final bookingSvc = BookingService();
      final (okCreate, bookingId, createMsg) = await bookingSvc.createBooking(
        roomId: widget.room.id,
        checkIn: start,
        checkOut: end,
        guests: _guests,
        contactName: name,
        contactPhone: phone,
        totalPrice: totalPrice,
        paymentMethod: 'pay-later',
        holdToken: holdToken,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      if (!(okCreate && bookingId != null)) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(createMsg ?? 'Tạo đơn thất bại')));
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => BookingOrderDetailScreen(bookingId: bookingId!),
        ),
      );
      return;
    }

    // Initialize VNPay payment; server will create booking after successful payment
    final paySvc = PaymentService();
    final (okInit, initData, initMsg) = await paySvc.initDirectPayment(
      roomId: widget.room.id,
      checkIn: start,
      checkOut: end,
      guests: _guests,
      contactName: name,
      contactPhone: phone,
      totalPrice: totalPrice,
      holdToken: holdToken,
      paymentMode: 'vnpay',
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    if (!okInit || initData == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(initMsg ?? 'Khởi tạo thanh toán thất bại')));
      return;
    }
    // Open VNPay in WebView and wait for confirmation
    final returned = await Navigator.of(context).push<int?>(
      MaterialPageRoute(builder: (_) => PaymentWebViewScreen(url: initData.redirectUrl)),
    );
    if (!mounted) return;
    if (returned != null) {
      // Navigate to booking order detail using created id
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => BookingOrderDetailScreen(
            bookingId: returned,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thanh toán chưa hoàn tất hoặc thất bại')),
      );
    }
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
                flex: 2,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nights > 0 ? '$nights đêm' : 'Chưa chọn ngày', 
                         style: theme.textTheme.labelMedium,
                         overflow: TextOverflow.ellipsis),
                    if (totalPrice != null)
                      Text(_fmtCurrency(totalPrice!), 
                           style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w800),
                           overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: _confirmBooking,
                    child: const Text('Xác nhận đặt'),
                  ),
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

                  // Date selection (two separate pickers)
                  Text('Ngày nhận phòng', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _pickCheckIn,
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
                          const Icon(Icons.login),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _range == null
                                  ? 'Chọn ngày nhận phòng'
                                  : '${_range!.start.day}/${_range!.start.month}/${_range!.start.year}',
                              style: theme.textTheme.bodyLarge,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text('Chọn', style: TextStyle(color: theme.colorScheme.primary)),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),
                  Text('Ngày trả phòng', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _pickCheckOut,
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
                          const Icon(Icons.logout),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _range == null
                                  ? 'Chọn ngày trả phòng'
                                  : '${_range!.end.day}/${_range!.end.month}/${_range!.end.year} ($nights đêm)',
                              style: theme.textTheme.bodyLarge,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text('Chọn', style: TextStyle(color: theme.colorScheme.primary)),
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
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Số điện thoại',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                  
                  // Add extra spacing to prevent keyboard overflow
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

}

class _PresetChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PresetChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [theme.colorScheme.primaryContainer, theme.colorScheme.secondaryContainer],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onPrimaryContainer)),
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
