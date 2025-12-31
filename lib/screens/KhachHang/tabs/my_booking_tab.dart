import 'package:flutter/material.dart';
import '../../../services/booking_service.dart';
import '../booking/booking_order_detail_screen.dart';

class MyBookingTab extends StatefulWidget {
	const MyBookingTab({super.key});

	@override
	State<MyBookingTab> createState() => _MyBookingTabState();
}

class _MyBookingTabState extends State<MyBookingTab> {
	late Future<List<Map<String, dynamic>>> _future;
	final _svc = BookingService();

	@override
	void initState() {
		super.initState();
		_future = _svc.getUserBookings();
	}

	Future<void> _refresh() async {
		final list = await _svc.getUserBookings();
		if (mounted) setState(() => _future = Future.value(list));
	}

	@override
	Widget build(BuildContext context) {
		final theme = Theme.of(context);
		return RefreshIndicator(
			onRefresh: _refresh,
			child: FutureBuilder<List<Map<String, dynamic>>>(
				future: _future,
				builder: (context, snap) {
					if (snap.connectionState != ConnectionState.done) {
						return const Center(child: CircularProgressIndicator());
					}
					final items = snap.data ?? [];
					if (items.isEmpty) {
						return ListView(
							padding: const EdgeInsets.all(16),
							children: [
								Center(
									child: Text('Chưa có đơn đặt phòng', style: theme.textTheme.bodyMedium),
								)
							],
						);
					}
					return ListView.separated(
						padding: const EdgeInsets.all(12),
						itemCount: items.length,
						separatorBuilder: (_, __) => const SizedBox(height: 8),
						itemBuilder: (context, i) => _BookingTile(item: items[i]),
					);
				},
			),
		);
	}
}

class _BookingTile extends StatelessWidget {
	final Map<String, dynamic> item;
	const _BookingTile({required this.item});

	@override
	Widget build(BuildContext context) {
		final theme = Theme.of(context);
		final tenPhong = item['P_TenPhong'] ?? item['tenPhong'] ?? 'Phòng';
		final coSo = item['CS_TenCoSo'] ?? item['tenCoSo'] ?? '';
		final ngayNhan = DateTime.tryParse((item['NgayNhanPhong'] ?? item['ngayNhanPhong'] ?? '').toString());
		final ngayTra = DateTime.tryParse((item['NgayTraPhong'] ?? item['ngayTraPhong'] ?? '').toString());
		// Trạng thái và màu sẽ được tính trong trailing để có thể ghi đè text hiển thị.

		String dateStr = '';
		if (ngayNhan != null && ngayTra != null) {
			dateStr = '${ngayNhan.day}/${ngayNhan.month} - ${ngayTra.day}/${ngayTra.month}';
		}

		return Container(
			margin: const EdgeInsets.symmetric(vertical: 4),
			decoration: BoxDecoration(
				gradient: LinearGradient(
					colors: [
						theme.colorScheme.surface,
						theme.colorScheme.primaryContainer.withOpacity(0.05),
					],
					begin: Alignment.topLeft,
					end: Alignment.bottomRight,
				),
				borderRadius: BorderRadius.circular(16),
				border: Border.all(
					color: theme.colorScheme.outlineVariant.withOpacity(0.5),
				),
				boxShadow: [
					BoxShadow(
						color: theme.colorScheme.shadow.withOpacity(0.08),
						blurRadius: 8,
						offset: const Offset(0, 2),
					),
				],
			),
			child: Material(
				color: Colors.transparent,
				child: InkWell(
					borderRadius: BorderRadius.circular(16),
					onTap: () {
						final idRaw = item['Id'] ?? item['id'] ?? item['maDatPhong'] ?? item['ID'] ?? item['MaDatPhong'];
						final id = (idRaw is int) ? idRaw : int.tryParse(idRaw?.toString() ?? '');
						if (id != null) {
							Navigator.of(context).push(
								MaterialPageRoute(
									builder: (_) => BookingOrderDetailScreen(bookingId: id, initialItem: item),
								),
							);
						}
					},
					child: Padding(
						padding: const EdgeInsets.all(16),
						child: Row(
							children: [
								Container(
									padding: const EdgeInsets.all(12),
									decoration: BoxDecoration(
										gradient: LinearGradient(
											colors: [
												theme.colorScheme.primaryContainer,
												theme.colorScheme.primaryContainer.withOpacity(0.6),
											],
										),
										borderRadius: BorderRadius.circular(12),
									),
									child: Icon(
										Icons.hotel,
										color: theme.colorScheme.primary,
										size: 24,
									),
								),
								const SizedBox(width: 16),
								Expanded(
									child: Column(
										crossAxisAlignment: CrossAxisAlignment.start,
										children: [
											Text(
												tenPhong.toString(), 
												style: theme.textTheme.titleMedium?.copyWith(
													fontWeight: FontWeight.w600,
													color: theme.colorScheme.onSurface,
												),
											),
											const SizedBox(height: 4),
											if (coSo.toString().isNotEmpty) 
												Row(
													children: [
														Icon(
															Icons.business,
															size: 16,
															color: theme.colorScheme.onSurfaceVariant,
														),
														const SizedBox(width: 4),
														Expanded(
															child: Text(
																coSo.toString(),
																style: theme.textTheme.bodyMedium?.copyWith(
																	color: theme.colorScheme.onSurfaceVariant,
																),
															),
														),
													],
												),
											const SizedBox(height: 4),
											if (dateStr.isNotEmpty)
												Row(
													children: [
														Icon(
															Icons.calendar_today,
															size: 16,
															color: theme.colorScheme.onSurfaceVariant,
														),
														const SizedBox(width: 4),
														Text(
															dateStr, 
															style: theme.textTheme.bodyMedium?.copyWith(
																color: theme.colorScheme.onSurfaceVariant,
															),
														),
													],
												),
										],
									),
								),
								_buildStatusBadge(),
							],
						),
					),
				),
			),
		);
	}

	Widget _buildStatusBadge() {
		final ttMa = (item['TT_MaTrangThai'] ?? item['maTrangThai'] ?? '').toString().toLowerCase();
		final rawTen = (item['TT_TenTrangThai'] ?? item['tenTrangThai'] ?? '').toString();
		final idRaw2 = item['TT_IdTrangThai'] ?? item['tt_IdTrangThai'] ?? item['IdTrangThai'] ?? item['idTrangThai'] ?? item['TrangThaiId'] ?? item['trangThaiId'];
		final id2 = (idRaw2 is int) ? idRaw2 : int.tryParse(idRaw2?.toString() ?? '');

		String displayTen;
		IconData statusIcon;
		if (id2 == 1 || ttMa == 'chothanhtoancoc') {
			displayTen = 'Chưa thanh toán';
			statusIcon = Icons.schedule;
		} else if (id2 == 4 || ttMa == 'dathanhtoandaydu' || ttMa == 'daydu') {
			displayTen = 'Đã thanh toán đầy đủ';
			statusIcon = Icons.check_circle;
		} else if (id2 == 2 || ttMa == 'dacoc') {
			displayTen = rawTen.isNotEmpty ? rawTen : 'Đã cọc';
			statusIcon = Icons.schedule_send;
		} else {
			displayTen = 'Đã hủy phòng';
			statusIcon = Icons.cancel;
		}

		Color color;
		if (id2 == 4 || ttMa == 'dathanhtoandaydu' || ttMa == 'daydu') {
			color = Colors.green;
		} else if (id2 == 2 || ttMa == 'dacoc') {
			color = Colors.orange;
		} else if (id2 == 1 || ttMa == 'chothanhtoancoc') {
			color = Colors.blue;
		} else {
			color = Colors.red;
		}

		return Column(
			mainAxisSize: MainAxisSize.min,
			children: [
				Container(
					padding: const EdgeInsets.all(8),
					decoration: BoxDecoration(
						gradient: LinearGradient(
							colors: [
								color.withOpacity(0.15),
								color.withOpacity(0.05),
							],
						),
						shape: BoxShape.circle,
						border: Border.all(
							color: color.withOpacity(0.3),
							width: 1,
						),
					),
					child: Icon(
						statusIcon,
						color: color,
						size: 20,
					),
				),
				const SizedBox(height: 4),
				Container(
					padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
					decoration: BoxDecoration(
						gradient: LinearGradient(
							colors: [
								color.withOpacity(0.1),
								color.withOpacity(0.05),
							],
						),
						borderRadius: BorderRadius.circular(12),
						border: Border.all(
							color: color.withOpacity(0.4),
						),
					),
					child: Text(
						displayTen.isNotEmpty ? displayTen : 'Đã hủy phòng', 
						style: TextStyle(
							color: color, 
							fontSize: 11,
							fontWeight: FontWeight.w600,
						),
					),
				),
			],
		);
	}
}


