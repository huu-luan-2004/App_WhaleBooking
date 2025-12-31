import 'package:flutter/material.dart';

class BookingSuccessScreen extends StatelessWidget {
	final String roomName;
	final DateTimeRange dateRange;
	final int guests;
	final num? totalPrice;
	final String? imageUrl;

	const BookingSuccessScreen({
		super.key,
		required this.roomName,
		required this.dateRange,
		required this.guests,
		this.totalPrice,
		this.imageUrl,
	});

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
		final nights = dateRange.duration.inDays;
		return Scaffold(
			appBar: AppBar(title: const Text('Đặt phòng thành công')),
			body: Center(
				child: Padding(
					padding: const EdgeInsets.all(24),
					child: Column(
						mainAxisSize: MainAxisSize.min,
						children: [
							Container(
								width: 96,
								height: 96,
								decoration: BoxDecoration(
									color: theme.colorScheme.primaryContainer,
									shape: BoxShape.circle,
								),
								child: Icon(Icons.check, color: theme.colorScheme.onPrimaryContainer, size: 56),
							),
							const SizedBox(height: 16),
							Text('Bạn đã đặt phòng thành công!', 
							     style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700), 
							     textAlign: TextAlign.center,
							     overflow: TextOverflow.ellipsis,
							     maxLines: 2),
							const SizedBox(height: 8),
							Text(roomName, 
							     style: theme.textTheme.titleMedium, 
							     textAlign: TextAlign.center,
							     overflow: TextOverflow.ellipsis,
							     maxLines: 2),
							const SizedBox(height: 16),
							Container(
								padding: const EdgeInsets.all(16),
								decoration: BoxDecoration(
									borderRadius: BorderRadius.circular(16),
									border: Border.all(color: theme.colorScheme.outlineVariant),
								),
								child: Column(
									mainAxisSize: MainAxisSize.min,
									crossAxisAlignment: CrossAxisAlignment.start,
									children: [
										_Row(label: 'Ngày', value: '${dateRange.start.day}/${dateRange.start.month} - ${dateRange.end.day}/${dateRange.end.month} ($nights đêm)'),
										_Row(label: 'Số khách', value: '$guests'),
										if (totalPrice != null) _Row(label: 'Tổng tiền', value: _fmtCurrency(totalPrice!)),
									],
								),
							),
							const SizedBox(height: 24),
							SizedBox(
								width: double.infinity,
								height: 48,
								child: FilledButton(
									onPressed: () {
										Navigator.of(context).popUntil((route) => route.isFirst);
									},
									child: const Text('Về trang chủ'),
								),
							),
						],
					),
				),
			),
		);
	}
}

class _Row extends StatelessWidget {
	final String label;
	final String value;
	const _Row({required this.label, required this.value});

	@override
	Widget build(BuildContext context) {
		final theme = Theme.of(context);
		return Padding(
			padding: const EdgeInsets.symmetric(vertical: 6),
			child: Row(
				children: [
					Expanded(child: Text(label, 
					                     style: theme.textTheme.bodyMedium,
					                     overflow: TextOverflow.ellipsis)),
					Flexible(child: Text(value, 
					                     style: theme.textTheme.titleSmall,
					                     overflow: TextOverflow.ellipsis,
					                     textAlign: TextAlign.end)),
				],
			),
		);
	}
}
