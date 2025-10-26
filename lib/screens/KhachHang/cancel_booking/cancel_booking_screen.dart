import 'package:flutter/material.dart';

import '../../../services/booking_service.dart';
import 'cancel_booking_success_screen.dart';
import 'cancel_reason_widget.dart';

class CancelBookingScreen extends StatefulWidget {
	final int bookingId;
	final Map<String, dynamic>? booking;
	const CancelBookingScreen({super.key, required this.bookingId, this.booking});

	@override
	State<CancelBookingScreen> createState() => _CancelBookingScreenState();
}

class _CancelBookingScreenState extends State<CancelBookingScreen> {
	final _svc = BookingService();
	String? _reason;
	bool _submitting = false;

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

	Future<void> _submit() async {
		setState(() => _submitting = true);
		final (ok, data, message) = await _svc.cancelBooking(bookingId: widget.bookingId, lyDo: _reason, simulateRefund: true);
		if (!mounted) return;
		setState(() => _submitting = false);
		if (!ok) {
			ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message ?? 'Hủy không thành công')));
			return;
		}
		Navigator.of(context).pushReplacement(
			MaterialPageRoute(builder: (_) => CancelBookingSuccessScreen(payload: data ?? const {})),
		);
	}

	@override
	Widget build(BuildContext context) {
		final theme = Theme.of(context);
		final b = widget.booking ?? const {};
		final tenPhong = b['P_TenPhong'] ?? b['tenPhong'] ?? 'Phòng';
		final coSo = b['CS_TenCoSo'] ?? b['tenCoSo'] ?? '';
		final checkIn = DateTime.tryParse((b['NgayNhanPhong'] ?? b['ngayNhanPhong'] ?? '').toString());
		final checkOut = DateTime.tryParse((b['NgayTraPhong'] ?? b['ngayTraPhong'] ?? '').toString());
		final total = () {
			final t = b['TongTien'] ?? b['tongTien'] ?? b['totalPrice'];
			if (t is num) return t.toDouble();
			if (t is String) return double.tryParse(t) ?? 0;
			return 0.0;
		}();

		return Scaffold(
			appBar: AppBar(title: const Text('Hủy đặt phòng')),
			body: ListView(
				padding: const EdgeInsets.all(16),
				children: [
					Card(
						elevation: 0,
						shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: theme.colorScheme.outlineVariant)),
						child: Padding(
							padding: const EdgeInsets.all(12),
							child: Column(
								crossAxisAlignment: CrossAxisAlignment.start,
								children: [
									Text(tenPhong.toString(), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
									if (coSo.toString().isNotEmpty) ...[
										const SizedBox(height: 4),
										Text(coSo.toString(), style: theme.textTheme.bodyMedium),
									],
									if (checkIn != null && checkOut != null) ...[
										const SizedBox(height: 4),
										Text('${checkIn.day}/${checkIn.month} - ${checkOut.day}/${checkOut.month}',
												style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
									],
									if (total > 0) ...[
										const SizedBox(height: 8),
										Row(
											mainAxisAlignment: MainAxisAlignment.spaceBetween,
											children: [
												const Text('Tổng tiền'),
												Text(_fmtCurrency(total), style: theme.textTheme.titleMedium),
											],
										),
									]
								],
							),
						),
					),
					const SizedBox(height: 12),
					CancelReasonWidget(
						onChanged: (v) => _reason = v,
					),
					const SizedBox(height: 24),
					SizedBox(
						width: double.infinity,
						height: 48,
						child: FilledButton.icon(
							onPressed: _submitting ? null : _submit,
							icon: _submitting ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.cancel),
							label: const Text('Xác nhận hủy đơn'),
						),
					),
					const SizedBox(height: 8),
					Text(
						'Sau khi hủy, hệ thống sẽ tạo giao dịch hoàn tiền (mô phỏng) cho các khoản đã thanh toán phù hợp với chính sách.',
						style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
					),
				],
			),
		);
	}
}

