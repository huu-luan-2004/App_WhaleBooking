import 'package:flutter/material.dart';
import '../../../services/booking_service.dart';
import '../../../services/payment_service.dart';
import 'payment_screen.dart';
import '../cancel_booking/cancel_booking_screen.dart';
import '../../../widgets/room_location_widget.dart';

class BookingOrderDetailScreen extends StatefulWidget {
  final int bookingId;
  final Map<String, dynamic>? initialItem;
  const BookingOrderDetailScreen({super.key, required this.bookingId, this.initialItem});

  @override
  State<BookingOrderDetailScreen> createState() => _BookingOrderDetailScreenState();
}

class _BookingOrderDetailScreenState extends State<BookingOrderDetailScreen> {
  final _bookingSvc = BookingService();
  final _paymentSvc = PaymentService();

  Map<String, dynamic>? _booking;
  List<Map<String, dynamic>> _payments = [];
  bool _loading = true;
  double? _depositRate; // e.g. 0.3 for 30%

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final b = await _bookingSvc.getBookingById(widget.bookingId) ?? widget.initialItem;
    final p = await _paymentSvc.getBookingPayments(widget.bookingId);
    final r = await _paymentSvc.getDepositRate();
    if (!mounted) return;
    setState(() {
      _booking = b?.cast<String, dynamic>();
      _payments = p;
      _loading = false;
      _depositRate = r ?? _depositRate; // keep previous if null
    });
  }

  // Removed helper methods to simplify; status is derived inline in build()

  num? _parseMoney(dynamic raw) {
    if (raw is num) return raw;
    if (raw is String) {
      final digitsOnly = raw.replaceAll(RegExp(r'[^0-9]'), '');
      if (digitsOnly.isEmpty) return null;
      return num.tryParse(digitsOnly);
    }
    return null;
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

  num get _totalPrice {
    final b = _booking;
    final t = b?['TongTien'] ?? b?['tongTien'] ?? b?['totalPrice'] ?? b?['GiaTong'] ?? b?['giaTong'];
    return _parseMoney(t) ?? 0;
  }

  num get _paidAmount {
    num sum = 0;
    for (final p in _payments) {
      final status = (p['TrangThai'] ?? p['trangThai'] ?? p['status'] ?? '').toString().toLowerCase();
      if (status.contains('thành') || status.contains('success') || status.contains('ok')) {
        final a = p['SoTien'] ?? p['soTien'] ?? p['amount'];
        final val = _parseMoney(a);
        if (val != null) sum += val;
      }
    }
    return sum;
  }

  // Try to read already-paid and remaining from booking payload directly (avoids 401 on payments list)
  // Paid amount displayed is derived from transactions list below

  // No longer needed for payment calculation; kept totals just for display

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final b = _booking ?? widget.initialItem ?? {};
    final tenPhong = b['P_TenPhong'] ?? b['tenPhong'] ?? 'Phòng';
    final coSo = b['CS_TenCoSo'] ?? b['tenCoSo'] ?? '';
    final int? roomId = () {
      final v = b['IdPhong'] ?? b['idPhong'] ?? b['RoomId'] ?? b['roomId'] ?? b['P_IdPhong'];
      if (v is int) return v;
      if (v is String) return int.tryParse(v);
      return null;
    }();
    final guests = b['SoKhach'] ?? b['soKhach'] ?? b['guests'];
    final checkIn = DateTime.tryParse((b['NgayNhanPhong'] ?? b['ngayNhanPhong'] ?? '').toString());
    final checkOut = DateTime.tryParse((b['NgayTraPhong'] ?? b['ngayTraPhong'] ?? '').toString());

    // Derive status inline (id, code, text)
    final int? statusId = () {
      final v = b['TT_IdTrangThai'] ?? b['idTrangThai'] ?? b['IdTrangThai'];
      if (v is int) return v;
      if (v is String) return int.tryParse(v);
      return null;
    }();
    final String statusCode = ((b['TT_MaTrangThai'] ?? b['maTrangThai']) ?? '').toString().toLowerCase();
    final String statusText = (b['TT_TenTrangThai'] ?? b['tenTrangThai'] ?? '').toString();

    final bool isPaidFull = statusId == 4 || statusCode == 'dathanhtoandaydu' || statusCode == 'daydu';
    final bool isDepositedOnly = !isPaidFull && (statusId == 2 || statusCode == 'dacoc');
    final bool isPendingPayNow = statusId == 1 || statusCode == 'chothanhtoancoc';

    // Theo yêu cầu: nếu không thuộc các trạng thái thanh toán ở trên, hiển thị như 'Đã hủy phòng' màu đỏ
    Color statusColor;
    bool treatAsCanceled = false;
    if (isPaidFull) {
      statusColor = Colors.green;
    } else if (isDepositedOnly) {
      statusColor = Colors.orange;
    } else if (isPendingPayNow) {
      // "Chưa thanh toán" -> xanh nước biển
      statusColor = Colors.lightBlue;
    } else {
      statusColor = Colors.red;
      treatAsCanceled = true;
    }

    final remaining = (_totalPrice - _paidAmount);

    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết đơn đặt phòng')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tenPhong.toString(), 
                                 style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                                 overflow: TextOverflow.ellipsis,
                                 maxLines: 2),
                            const SizedBox(height: 4),
                            if (coSo.toString().isNotEmpty) 
                              Text(coSo.toString(), 
                                   style: theme.textTheme.bodyMedium,
                                   overflow: TextOverflow.ellipsis,
                                   maxLines: 1),
                            if (checkIn != null && checkOut != null)
                              Text(
                                '${checkIn.day}/${checkIn.month} - ${checkOut.day}/${checkOut.month}${guests != null ? ' • $guests khách' : ''}',
                                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                          ],
                        ),
                      ),
                      // Map display text: id=1 -> 'Chưa thanh toán'
                      Builder(
                        builder: (context) {
                          String displayText;
                          if (statusId == 1) {
                            displayText = 'Chưa thanh toán';
                          } else if (treatAsCanceled) {
                            displayText = 'Đã hủy phòng';
                          } else {
                            displayText = statusText;
                          }
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.1),
                              border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              (displayText.isNotEmpty ? displayText : 'Trạng thái'),
                              style: TextStyle(color: statusColor, fontSize: 12),
                            ),
                          );
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),
                  // Khách sạn & Bản đồ vị trí (giống chi tiết phòng)
                  if (coSo.toString().isNotEmpty) ...[
                    Text('Khách sạn', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(coSo.toString(), style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 10),
                  ],
                  Builder(builder: (context) {
                    if (roomId == null) {
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: theme.colorScheme.outlineVariant),
                        ),
                        child: Text('Không tìm thấy vị trí phòng để hiển thị bản đồ.',
                            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      );
                    }
                    return RoomLocationWidget(roomId: roomId, mapHeight: 220);
                  }),
                  const SizedBox(height: 16),
                  if (_totalPrice > 0) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Tổng tiền', style: theme.textTheme.titleMedium),
                        Text(_fmtCurrency(_totalPrice), style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Đã thanh toán'),
                        Text(_fmtCurrency(_paidAmount), style: theme.textTheme.bodyMedium),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Còn lại'),
                        Text(_fmtCurrency(remaining > 0 ? remaining : 0), style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ],

                  const SizedBox(height: 16),
                  if (isPaidFull)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: const [
                          Icon(Icons.check_circle, color: Colors.green),
                          SizedBox(width: 8),
                          Expanded(child: Text('Đã thanh toán đầy đủ. Cảm ơn bạn!',
                                                   overflow: TextOverflow.ellipsis,
                                                   maxLines: 2)),
                        ],
                      ),
                    )
                  else if (isDepositedOnly)
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: () {
                          final range = (checkIn != null && checkOut != null)
                              ? DateTimeRange(start: checkIn, end: checkOut)
                              : DateTimeRange(start: DateTime.now(), end: DateTime.now().add(const Duration(days: 1)));
                          // Bổ sung để đủ 100%: dùng API init-full
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PaymentScreen(
                                bookingId: widget.bookingId,
                                roomName: tenPhong.toString(),
                                dateRange: range,
                                guests: (guests is int) ? guests : int.tryParse(guests?.toString() ?? '') ?? 1,
                                totalPrice: _totalPrice > 0 ? _totalPrice : null,
                                initialMode: 'full',
                                showDepositOption: false,
                              ),
                            ),
                          );
                        },
                        child: const Text('Thanh toán bổ sung'),
                      ),
                    )
                  else if (isPendingPayNow) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: () {
                          final range = (checkIn != null && checkOut != null)
                              ? DateTimeRange(start: checkIn, end: checkOut)
                              : DateTimeRange(start: DateTime.now(), end: DateTime.now().add(const Duration(days: 1)));
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PaymentScreen(
                                bookingId: widget.bookingId,
                                roomName: tenPhong.toString(),
                                dateRange: range,
                                guests: (guests is int) ? guests : int.tryParse(guests?.toString() ?? '') ?? 1,
                                totalPrice: _totalPrice > 0 ? _totalPrice : null,
                                // Mặc định cho phép chọn Cọc hoặc 100%
                                initialMode: 'deposit',
                                showDepositOption: true,
                              ),
                            ),
                          );
                        },
                        child: const Text('Thanh toán ngay',
                                          overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ]
                  else ...[
                    // Các trạng thái khác: coi như huỷ -> không hiển thị nút thanh toán.
                  ],

                  const SizedBox(height: 16),
                  Text('Lịch sử giao dịch', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  if (_payments.isEmpty)
                    Text('Chưa có giao dịch', style: theme.textTheme.bodyMedium)
                  else
                    ..._payments.map((t) => _PaymentTile(item: t)),

                  const SizedBox(height: 24),
                  // Hủy đặt phòng (cho phép khi chưa hủy)
                  if (!(statusCode.contains('huy') || statusText.toLowerCase().contains('hủy')))
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.cancel_outlined),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CancelBookingScreen(
                                bookingId: widget.bookingId,
                                booking: b,
                              ),
                            ),
                          ).then((value) {
                            _load();
                          });
                        },
                        label: const Text('Hủy đặt phòng'),
                      ),
                    ),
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
   