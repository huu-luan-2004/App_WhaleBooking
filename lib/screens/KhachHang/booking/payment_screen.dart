import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../services/payment_service.dart';
import '../../../services/booking_service.dart';
import '../customer_home.dart';
import 'payment_webview.dart';

class PaymentScreen extends StatefulWidget {
  final int bookingId;
  final String roomName;
  final DateTimeRange dateRange;
  final int guests;
  final num? totalPrice;
  // Optional: preselect a payment mode and/or hide deposit option for supplemental payments
  final String? initialMode; // 'deposit' | 'full'
  final bool showDepositOption;
  const PaymentScreen({
    super.key,
    required this.bookingId,
    required this.roomName,
    required this.dateRange,
    required this.guests,
    this.totalPrice,
    this.initialMode,
    this.showDepositOption = true,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _service = PaymentService();
  final _bookingSvc = BookingService();
  double? _depositRate; // e.g. 0.3
  String _mode = 'deposit'; // 'deposit' | 'full'
  bool _initializing = true;
  List<Map<String, dynamic>> _transactions = [];

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode ?? 'deposit';
    _load();
  }

  Future<void> _load() async {
    final rate = await _service.getDepositRate();
    setState(() {
      _depositRate = rate ?? 0.3;
      _initializing = false;
    });
    await _refreshTransactions();
  }

  Future<void> _refreshTransactions() async {
    final list = await _service.getBookingPayments(widget.bookingId);
    if (mounted) setState(() => _transactions = list);
  }

  Future<void> _checkAndNavigateIfPaid() async {
    final dp = await _bookingSvc.getBookingById(widget.bookingId);
    if (dp == null) return;
    final code = (dp['TT_MaTrangThai'] ?? dp['maTrangThai'] ?? '').toString();
    final paid = code.toLowerCase().contains('daydu') || code.toLowerCase().contains('dathanh');
    final deposited = code.toLowerCase().contains('coc');
    if (paid || deposited) {
      if (!mounted) return;
      final text = paid ? 'Thanh toán thành công! Đơn đã thanh toán đủ.' : 'Đặt cọc thành công!';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const CustomerHomeScreen(initialIndex: 1)),
        (route) => false,
      );
    }
  }

  Future<void> _startPayment() async {
    // Use new backend endpoints that compute amounts server-side
    (bool ok, PaymentInitData? data, String? message) result;
    if (widget.showDepositOption) {
      if (_mode == 'deposit') {
        result = await _service.initDeposit30(bookingId: widget.bookingId);
      } else {
        // full 100%
        result = await _service.initFullPayment(bookingId: widget.bookingId);
      }
    } else {
      // Thanh toán bổ sung: dùng API đạt 70%
      result = await _service.initSupplement70(bookingId: widget.bookingId);
    }

    final ok = result.$1;
    final data = result.$2;
    final message = result.$3;
    if (!ok || data == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message ?? 'Khởi tạo thanh toán thất bại')));
      return;
    }
    final uri = Uri.tryParse(data.redirectUrl);
    if (uri != null) {
      if (kIsWeb) {
        // Trên web mở tab mới, người dùng thanh toán rồi quay lại bấm Làm mới
        await launchUrl(uri, webOnlyWindowName: '_blank');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã mở cổng thanh toán ở tab mới, vui lòng hoàn tất và bấm "Làm mới".')),
        );
      } else {
        final returned = await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => PaymentWebViewScreen(url: uri.toString())),
        );
        if (!mounted) return;
        if (returned == true) {
          await _refreshTransactions();
          await _checkAndNavigateIfPaid();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã trở lại từ cổng thanh toán. Đã cập nhật trạng thái giao dịch.')));
        }
      }
    }
  }

  // No local amount calculations needed with new APIs

  String _fmtCurrency(num v) {
    final s = v.toStringAsFixed(0);
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final idx = s.length - i;
      buf.write(s[i]);
      if (idx > 1 && idx % 3 == 1) buf.write('.');
    }
    return '${buf.toString()} ₫';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nights = widget.dateRange.duration.inDays;
    final depositText = _depositRate != null && widget.totalPrice != null
        ? 'Thanh toán cọc (${(_depositRate! * 100).toStringAsFixed(0)}%) ~ ${_fmtCurrency(widget.totalPrice! * _depositRate!)}'
        : 'Thanh toán cọc';

    return Scaffold(
      appBar: AppBar(title: const Text('Thanh toán')),
      body: _initializing
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refreshTransactions,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(widget.roomName, 
                       style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                       overflow: TextOverflow.ellipsis,
                       maxLines: 2),
                  const SizedBox(height: 4),
                  Text('${widget.dateRange.start.day}/${widget.dateRange.start.month} - ${widget.dateRange.end.day}/${widget.dateRange.end.month} • $nights đêm • ${widget.guests} khách',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2),
                  if (widget.totalPrice != null) ...[
                    const SizedBox(height: 4),
                    Text('Tổng tiền: ${_fmtCurrency(widget.totalPrice!)}', style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
                  ],

                  const SizedBox(height: 16),
                  if (widget.showDepositOption) ...[
                    Text('Hình thức thanh toán', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    // ignore: deprecated_member_use
                    RadioListTile<String>(
                      value: 'deposit',
                      // ignore: deprecated_member_use
                      groupValue: _mode,
                      title: Text(depositText, 
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 2),
                      // ignore: deprecated_member_use
                      onChanged: (v) => setState(() => _mode = v!),
                    ),
                    // ignore: deprecated_member_use
                    RadioListTile<String>(
                      value: 'full',
                      // ignore: deprecated_member_use
                      groupValue: _mode,
                      title: const Text('Thanh toán 100%'),
                      // ignore: deprecated_member_use
                      onChanged: (v) => setState(() => _mode = v!),
                    ),
                    
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.payments_outlined),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Thanh toán bổ sung phần còn lại cho đơn đặt phòng này',
                              style: theme.textTheme.bodyMedium,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 8),
                  Text('Cổng thanh toán', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  InputDecorator(
                    decoration: const InputDecoration(border: OutlineInputBorder()),
                    child: Row(
                      children: const [
                        Icon(Icons.payment_outlined),
                        SizedBox(width: 8),
                        Text('VNPAY (mặc định)'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: _startPayment,
                      child: const Text('Thanh toán'),
                    ),
                  ),

                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () async {
                      await _refreshTransactions();
                      await _checkAndNavigateIfPaid();
                    },
                    child: const Text('Tôi đã thanh toán (Làm mới)'),
                  ),

                  const SizedBox(height: 16),
                  Text('Lịch sử giao dịch', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  if (_transactions.isEmpty)
                    Text('Chưa có giao dịch', style: theme.textTheme.bodyMedium)
                  else
                    ..._transactions.map((t) => _PaymentTile(item: t)),
                ],
              ),
            ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  final Map<String, dynamic> item;
  const _PaymentTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = (item['TrangThai'] ?? item['trangThai'] ?? item['status'] ?? '').toString();
    final amount = item['SoTien'] ?? item['soTien'] ?? item['amount'];
    String amtStr = '';
    if (amount is num) {
      amtStr = _fmtCurrency(amount);
    } else if (amount is String) {
      final n = num.tryParse(amount);
      if (n != null) amtStr = _fmtCurrency(n);
    }
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0),
      leading: Icon(
        status.toLowerCase().contains('thành') ? Icons.check_circle : status.toLowerCase().contains('thất') ? Icons.cancel : Icons.hourglass_bottom,
        color: status.toLowerCase().contains('thành')
            ? Colors.green
            : status.toLowerCase().contains('thất')
                ? Colors.red
                : theme.colorScheme.primary,
      ),
      title: Text(item['NoiDung']?.toString() ?? item['noiDung']?.toString() ?? 'Giao dịch',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1),
      subtitle: Text('Trạng thái: $status',
                     overflow: TextOverflow.ellipsis,
                     maxLines: 1),
      trailing: amtStr.isNotEmpty ? Text(amtStr, style: theme.textTheme.titleSmall) : null,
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
    return '${buf.toString()} ₫';
  }
}
