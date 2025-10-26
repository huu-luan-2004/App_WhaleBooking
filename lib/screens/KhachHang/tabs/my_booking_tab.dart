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

		return Card(
				child: ListTile(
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
				title: Text(tenPhong.toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
				subtitle: Column(
					crossAxisAlignment: CrossAxisAlignment.start,
					children: [
						if (coSo.toString().isNotEmpty) Text(coSo.toString()),
						if (dateStr.isNotEmpty) Text(dateStr, style: theme.textTheme.bodySmall),
					],
				),
						trailing: () {
							final ttMa = (item['TT_MaTrangThai'] ?? item['maTrangThai'] ?? '').toString().toLowerCase();
							final rawTen = (item['TT_TenTrangThai'] ?? item['tenTrangThai'] ?? '').toString();
							final idRaw2 = item['TT_IdTrangThai'] ?? item['tt_IdTrangThai'] ?? item['IdTrangThai'] ?? item['idTrangThai'] ?? item['TrangThaiId'] ?? item['trangThaiId'];
							final id2 = (idRaw2 is int) ? idRaw2 : int.tryParse(idRaw2?.toString() ?? '');

							String displayTen;
							if (id2 == 1 || ttMa == 'chothanhtoancoc') {
								displayTen = 'Chưa thanh toán';
							} else if (id2 == 4 || ttMa == 'dathanhtoandaydu' || ttMa == 'daydu') {
								displayTen = 'Đã thanh toán đầy đủ';
							} else if (id2 == 2 || ttMa == 'dacoc') {
								displayTen = rawTen.isNotEmpty ? rawTen : 'Đã cọc';
							} else {
								// Theo yêu cầu: hiển thị 'Đã hủy phòng' thay cho 'Đang xử lý'
								displayTen = 'Đã hủy phòng';
							}

							Color color;
							if (id2 == 4 || ttMa == 'dathanhtoandaydu' || ttMa == 'daydu') {
								color = Colors.green;
							} else if (id2 == 2 || ttMa == 'dacoc') {
								color = Colors.orange;
							} else if (id2 == 1 || ttMa == 'chothanhtoancoc') {
								// "Chưa thanh toán" -> xanh nước biển
								color = Colors.lightBlue;
							} else {
								// Mặc định coi là đã hủy -> màu đỏ
								color = Colors.red;
							}

							return Container(
					padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
					decoration: BoxDecoration(
								color: color.withValues(alpha: 0.1),
						borderRadius: BorderRadius.circular(12),
								border: Border.all(color: color.withValues(alpha: 0.4)),
					),
					child: Text(displayTen.isNotEmpty ? displayTen : 'Đã hủy phòng', style: TextStyle(color: color, fontSize: 12)),
					);
						}(),
			),
		);
	}
}


