import 'package:flutter/material.dart';

import '../customer_home.dart';

class CancelBookingSuccessScreen extends StatelessWidget {
	final Map<String, dynamic> payload;
	const CancelBookingSuccessScreen({super.key, required this.payload});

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
		final huy = (payload['huy'] ?? payload['cancel']) as Map<String, dynamic>?;
		final refund = (payload['refund'] ?? payload['hoanTien']) as Map<String, dynamic>?;
		final booking = (payload['datPhong'] ?? payload['booking']) as Map<String, dynamic>?;

		final tenPhong = booking?['P_TenPhong'] ?? booking?['tenPhong'] ?? '';
		final coSo = booking?['CS_TenCoSo'] ?? booking?['tenCoSo'] ?? '';
		final checkIn = DateTime.tryParse((booking?['NgayNhanPhong'] ?? booking?['ngayNhanPhong'] ?? '').toString());
		final checkOut = DateTime.tryParse((booking?['NgayTraPhong'] ?? booking?['ngayTraPhong'] ?? '').toString());

		final soGioConLai = huy?['SoGioConLai'] ?? huy?['soGioConLai'];
		final tienPhat = refund?['TienPhat'] ?? refund?['tienPhat'];
		final tienHoan = refund?['TienHoanLai'] ?? refund?['tienHoanLai'];

		String? fmtPhat;
		if (tienPhat is num) fmtPhat = _fmtCurrency(tienPhat);
		if (tienPhat is String) {
			final n = num.tryParse(tienPhat);
			if (n != null) fmtPhat = _fmtCurrency(n);
		}
		String? fmtHoan;
		if (tienHoan is num) fmtHoan = _fmtCurrency(tienHoan);
		if (tienHoan is String) {
			final n = num.tryParse(tienHoan);
			if (n != null) fmtHoan = _fmtCurrency(n);
		}

		return Scaffold(
			appBar: AppBar(title: const Text('Đã hủy đơn')),
			body: ListView(
				padding: const EdgeInsets.all(16),
				children: [
					Container(
						padding: const EdgeInsets.all(16),
						decoration: BoxDecoration(
							color: Colors.green.withValues(alpha: 0.08),
							border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
							borderRadius: BorderRadius.circular(12),
						),
						child: Row(
							crossAxisAlignment: CrossAxisAlignment.start,
							children: const [
								Icon(Icons.check_circle, color: Colors.green, size: 28),
								SizedBox(width: 12),
								Expanded(child: Text('Đơn đặt phòng đã được hủy thành công. Thông tin hoàn tiền như bên dưới.')),
							],
						),
					),
					const SizedBox(height: 16),
					if (tenPhong.toString().isNotEmpty)
						ListTile(
							contentPadding: EdgeInsets.zero,
							title: Text(tenPhong.toString(), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
							subtitle: Column(
								crossAxisAlignment: CrossAxisAlignment.start,
								children: [
									if (coSo.toString().isNotEmpty) Text(coSo.toString()),
									if (checkIn != null && checkOut != null)
										Text('${checkIn.day}/${checkIn.month} - ${checkOut.day}/${checkOut.month}',
												style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
								],
							),
						),

					const SizedBox(height: 8),
					if (soGioConLai != null)
						Row(
							mainAxisAlignment: MainAxisAlignment.spaceBetween,
							children: [
								const Text('Thời gian còn lại (giờ)'),
								Text(soGioConLai.toString(), style: theme.textTheme.titleMedium),
							],
						),
					const SizedBox(height: 8),
					if (fmtPhat != null)
						Row(
							mainAxisAlignment: MainAxisAlignment.spaceBetween,
							children: [
								const Text('Tiền phạt'),
								Text(fmtPhat, style: theme.textTheme.titleMedium?.copyWith(color: Colors.red)),
							],
						),
					const SizedBox(height: 8),
					if (fmtHoan != null)
						Row(
							mainAxisAlignment: MainAxisAlignment.spaceBetween,
							children: [
								const Text('Tiền hoàn lại'),
								Text(fmtHoan, style: theme.textTheme.titleMedium?.copyWith(color: Colors.green)),
							],
						),

					const SizedBox(height: 24),
					SizedBox(
						width: double.infinity,
						height: 48,
						child: FilledButton(
							onPressed: () {
								Navigator.of(context).pushAndRemoveUntil(
									MaterialPageRoute(builder: (_) => const CustomerHomeScreen(initialIndex: 1)),
									(route) => false,
								);
							},
							child: const Text('Về Đơn của tôi'),
						),
					),
				],
			),
		);
	}
}

