import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hotel_booking_app/services/auth_service.dart';
import 'package:hotel_booking_app/models/user_profile.dart';
import 'package:hotel_booking_app/screens/KhachHang/profile/edit_profile_screen.dart';
import 'package:hotel_booking_app/screens/KhachHang/profile/change_password_screen.dart';

class ProfileTab extends StatefulWidget {
	const ProfileTab({super.key});

	@override
	State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> with TickerProviderStateMixin {
	Future<(bool ok, UserProfile? data, String? message)>? _future;
	late AnimationController _animationController;
	late Animation<double> _fadeAnimation;
	late Animation<Offset> _slideAnimation;

	String _initials(String name, {int length = 2}) {
		final parts = name.trim().split(RegExp(r"\s+"));
		if (parts.isEmpty) return "?";
		final initials = parts
				.where((p) => p.isNotEmpty)
				.take(length)
				.map((p) => p.characters.first.toUpperCase())
				.join();
		return initials.isEmpty ? "?" : initials;
	}

	void _refresh() {
		setState(() {
			_future = AuthService().getUserProfile();
		});
	}

	@override
	void initState() {

		super.initState();
		_animationController = AnimationController(
			duration: const Duration(milliseconds: 800),
			vsync: this,
		);
		_future = AuthService().getUserProfile();
		_fadeAnimation = Tween<double>(
			begin: 0.0,
			end: 1.0,
		).animate(CurvedAnimation(
			parent: _animationController,
			curve: Curves.easeInOut,
		));
		_slideAnimation = Tween<Offset>(
			begin: const Offset(0, 0.1),
			end: Offset.zero,
		).animate(CurvedAnimation(
			parent: _animationController,
			curve: Curves.easeOutCubic,
		));
		_animationController.forward();
	}

	@override
	void dispose() {
		_animationController.dispose();
		super.dispose();
	}

	@override
	Widget build(BuildContext context) {
		final user = FirebaseAuth.instance.currentUser;
		final theme = Theme.of(context);
		final colorScheme = theme.colorScheme;

		return FadeTransition(
			opacity: _fadeAnimation,
			child: SlideTransition(
				position: _slideAnimation,
				child: CustomScrollView(
					slivers: [
						// Header với gradient background
						SliverToBoxAdapter(
							child: Container(
								height: 280,
								decoration: BoxDecoration(
									gradient: LinearGradient(
										begin: Alignment.topCenter,
										end: Alignment.bottomCenter,
										colors: [
											colorScheme.primaryContainer.withOpacity(0.8),
											colorScheme.primary.withOpacity(0.1),
										],
									),
								),
								child: FutureBuilder<(bool ok, UserProfile? data, String? message)>(
									future: _future,
									builder: (context, snapshot) {
										if (snapshot.connectionState == ConnectionState.waiting) {
											return const Center(child: CircularProgressIndicator());
										}

										final rec = snapshot.data;
										final profile = rec?.$2;
										final displayName = (profile != null && profile.name.trim().isNotEmpty)
											? profile.name
											: ((user?.displayName?.trim().isNotEmpty == true) ? user!.displayName!.trim() : 'Khách hàng');
										final email = profile?.email ?? (user?.email ?? 'Chưa cập nhật');

										return SafeArea(
											child: Padding(
												padding: const EdgeInsets.all(24),
												child: Column(
													mainAxisAlignment: MainAxisAlignment.center,
													children: [
														// Avatar với shadow
														Container(
															decoration: BoxDecoration(
																shape: BoxShape.circle,
																boxShadow: [
																	BoxShadow(
																		color: colorScheme.shadow.withOpacity(0.2),
																		blurRadius: 20,
																		offset: const Offset(0, 10),
																	),
																],
															),
															child: Stack(
																children: [
																	CircleAvatar(
																		radius: 50,
																		backgroundColor: colorScheme.surface,
																		backgroundImage: (profile?.avatarUrl != null && profile!.avatarUrl!.isNotEmpty)
																			? NetworkImage(profile.avatarUrl!)
																			: null,
																		child: (profile?.avatarUrl == null || profile!.avatarUrl!.isEmpty)
																			? Text(
																				_initials(displayName),
																				style: TextStyle(
																					fontSize: 32,
																					fontWeight: FontWeight.w600,
																					color: colorScheme.primary,
																				),
																			)
																			: null,
																	),
																	Positioned(
																		bottom: 0,
																		right: 0,
																		child: Container(
																			decoration: BoxDecoration(
																				color: colorScheme.primary,
																				shape: BoxShape.circle,
																				border: Border.all(
																					color: colorScheme.surface,
																					width: 3,
																				),
																			),
																			child: IconButton(
																				onPressed: () async {
																					final changed = await Navigator.of(context).push<bool>(
																						MaterialPageRoute(builder: (_) => const EditProfileScreen()),
																					);
																					if (changed == true && mounted) {
																						_refresh();
																					}
																				},
																				icon: Icon(
																					Icons.edit,
																					color: colorScheme.onPrimary,
																					size: 20,
																				),
																			),
																		),
																	),
																],
															),
														),
														const SizedBox(height: 16),
														// Tên người dùng
														Text(
															displayName,
															style: theme.textTheme.headlineSmall?.copyWith(
																fontWeight: FontWeight.bold,
																color: colorScheme.onSurface,
															),
															textAlign: TextAlign.center,
														),
														const SizedBox(height: 8),
														// Email với icon
														Row(
															mainAxisAlignment: MainAxisAlignment.center,
															children: [
																Icon(
																	Icons.email_outlined,
																	size: 18,
																	color: colorScheme.onSurfaceVariant,
																),
																const SizedBox(width: 8),
																Flexible(
																	child: Text(
																		email,
																		style: theme.textTheme.bodyMedium?.copyWith(
																			color: colorScheme.onSurfaceVariant,
																		),
																		textAlign: TextAlign.center,
																	),
																),
															],
														),
													],
												),
											),
										);
									},
								),
							),
						),

						// Thống kê cá nhân
						SliverToBoxAdapter(
							child: Padding(
								padding: const EdgeInsets.all(16),
								child: Card(
									elevation: 0,
									shape: RoundedRectangleBorder(
										borderRadius: BorderRadius.circular(20),
										side: BorderSide(color: colorScheme.outlineVariant.withOpacity(0.5)),
									),
									child: Padding(
										padding: const EdgeInsets.all(20),
										child: Column(
											crossAxisAlignment: CrossAxisAlignment.start,
											children: [
												Text(
													'Thống kê của tôi',
													style: theme.textTheme.titleLarge?.copyWith(
														fontWeight: FontWeight.bold,
													),
												),
												const SizedBox(height: 16),
												Row(
													children: [
														Expanded(
															child: _StatCard(
																icon: Icons.hotel_outlined,
																label: 'Đặt phòng',
																value: '12',
																color: Colors.blue,
															),
														),
														const SizedBox(width: 12),
														Expanded(
															child: _StatCard(
																icon: Icons.star_outline,
																label: 'Đánh giá',
																value: '8',
																color: Colors.orange,
															),
														),
														const SizedBox(width: 12),
														Expanded(
															child: _StatCard(
																icon: Icons.loyalty_outlined,
																label: 'Điểm tích lũy',
																value: '240',
																color: Colors.purple,
															),
														),
													],
												),
											],
										),
									),
								),
							),
						),


						// Menu Settings sang trọng
						SliverToBoxAdapter(
							child: Padding(
								padding: const EdgeInsets.all(16),
								child: Card(
									elevation: 0,
									shape: RoundedRectangleBorder(
										borderRadius: BorderRadius.circular(20),
										side: BorderSide(color: colorScheme.outlineVariant.withOpacity(0.5)),
									),
									child: Column(
										children: [
											_ModernListTile(
												leading: Container(
													padding: const EdgeInsets.all(8),
													decoration: BoxDecoration(
														color: Colors.blue.withOpacity(0.1),
														borderRadius: BorderRadius.circular(12),
													),
													child: const Icon(Icons.person_outline, color: Colors.blue),
												),
												title: 'Thông tin cá nhân',
												subtitle: 'Quản lý thông tin tài khoản',
												onTap: () async {
													final changed = await Navigator.of(context).push<bool>(
														MaterialPageRoute(builder: (_) => const EditProfileScreen()),
													);
													if (changed == true && mounted) {
														_refresh();
													}
												},
											),
											const Divider(height: 1),
											_ModernListTile(
												leading: Container(
													padding: const EdgeInsets.all(8),
													decoration: BoxDecoration(
														color: Colors.green.withOpacity(0.1),
														borderRadius: BorderRadius.circular(12),
													),
													child: const Icon(Icons.receipt_long_outlined, color: Colors.green),
												),
												title: 'Đơn đặt của tôi',
												subtitle: 'Xem lịch sử đặt phòng',
												onTap: () {
													ScaffoldMessenger.of(context).showSnackBar(
														const SnackBar(content: Text('Chuyển sang tab "Đơn đặt" để xem.')),
													);
												},
											),
											const Divider(height: 1),
											_ModernListTile(
												leading: Container(
													padding: const EdgeInsets.all(8),
													decoration: BoxDecoration(
														color: Colors.orange.withOpacity(0.1),
														borderRadius: BorderRadius.circular(12),
													),
													child: const Icon(Icons.lock_outline, color: Colors.orange),
												),
												title: 'Bảo mật',
												subtitle: 'Đổi mật khẩu và cài đặt bảo mật',
												onTap: () {
													Navigator.of(context).push(
														MaterialPageRoute(
															builder: (context) => const ChangePasswordScreen(),
														),
													);
												},
											),
											const Divider(height: 1),
											_ModernListTile(
												leading: Container(
													padding: const EdgeInsets.all(8),
													decoration: BoxDecoration(
														color: Colors.purple.withOpacity(0.1),
														borderRadius: BorderRadius.circular(12),
													),
													child: const Icon(Icons.settings_outlined, color: Colors.purple),
												),
												title: 'Cài đặt ứng dụng',
												subtitle: 'Ngôn ngữ, thông báo, quyền riêng tư',
												onTap: () {
													_showSettingsBottomSheet(context);
												},
											),
											const Divider(height: 1),
											_ModernListTile(
												leading: Container(
													padding: const EdgeInsets.all(8),
													decoration: BoxDecoration(
														color: Colors.teal.withOpacity(0.1),
														borderRadius: BorderRadius.circular(12),
													),
													child: const Icon(Icons.info_outline, color: Colors.teal),
												),
												title: 'Về ứng dụng',
												subtitle: 'Phiên bản, điều khoản, chính sách',
												onTap: () {
													_showAboutDialog(context);
												},
											),
										],
									),
								),
							),
						),

						// Logout button
						SliverToBoxAdapter(
							child: Padding(
								padding: const EdgeInsets.all(16),
								child: ElevatedButton.icon(
									onPressed: () async {
										final confirmed = await _showLogoutDialog(context);
										if (confirmed == true) {
											await AuthService().logout();
											if (!context.mounted) return;
											Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
										}
									},
									style: ElevatedButton.styleFrom(
										backgroundColor: Colors.red.shade50,
										foregroundColor: Colors.red.shade700,
										minimumSize: const Size(double.infinity, 56),
										shape: RoundedRectangleBorder(
											borderRadius: BorderRadius.circular(16),
										),
										side: BorderSide(color: Colors.red.shade200),
									),
									icon: const Icon(Icons.logout),
									label: const Text(
										'Đăng xuất',
										style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
									),
								),
							),
						),

						// Bottom padding
						const SliverToBoxAdapter(child: SizedBox(height: 32)),
					],
				),
			),
		);
	}

	void _showSettingsBottomSheet(BuildContext context) {
		showModalBottomSheet(
			context: context,
			isScrollControlled: true,
			backgroundColor: Colors.transparent,
			builder: (context) => Container(
				decoration: const BoxDecoration(
					color: Colors.white,
					borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
				),
				padding: const EdgeInsets.all(20),
				child: Column(
					mainAxisSize: MainAxisSize.min,
					crossAxisAlignment: CrossAxisAlignment.start,
					children: [
						Center(
							child: Container(
								width: 40,
								height: 4,
								decoration: BoxDecoration(
									color: Colors.grey.shade300,
									borderRadius: BorderRadius.circular(2),
								),
							),
						),
						const SizedBox(height: 20),
						Text(
							'Cài đặt ứng dụng',
							style: Theme.of(context).textTheme.headlineSmall?.copyWith(
								fontWeight: FontWeight.bold,
							),
						),
						const SizedBox(height: 20),
						ListTile(
							leading: const Icon(Icons.language),
							title: const Text('Ngôn ngữ'),
							subtitle: const Text('Tiếng Việt'),
							trailing: const Icon(Icons.chevron_right),
							onTap: () {
								Navigator.pop(context);
								ScaffoldMessenger.of(context).showSnackBar(
									const SnackBar(content: Text('Tính năng đổi ngôn ngữ đang phát triển')),
								);
							},
						),
						ListTile(
							leading: const Icon(Icons.notifications_outlined),
							title: const Text('Thông báo'),
							subtitle: const Text('Quản lý thông báo push'),
							trailing: Switch(
								value: true,
								onChanged: (value) {
									Navigator.pop(context);
									ScaffoldMessenger.of(context).showSnackBar(
										SnackBar(content: Text(value ? 'Bật thông báo' : 'Tắt thông báo')),
									);
								},
							),
						),
						ListTile(
							leading: const Icon(Icons.privacy_tip_outlined),
							title: const Text('Quyền riêng tư'),
							subtitle: const Text('Cài đặt quyền riêng tư'),
							trailing: const Icon(Icons.chevron_right),
							onTap: () {
								Navigator.pop(context);
								ScaffoldMessenger.of(context).showSnackBar(
									const SnackBar(content: Text('Cài đặt quyền riêng tư đang phát triển')),
								);
							},
						),
						const SizedBox(height: 20),
					],
				),
			),
		);
	}

	void _showAboutDialog(BuildContext context) {
		showDialog(
			context: context,
			builder: (context) => AlertDialog(
				shape: RoundedRectangleBorder(
					borderRadius: BorderRadius.circular(20),
				),
				title: const Row(
					children: [
						Icon(Icons.info_outline, color: Colors.blue),
						SizedBox(width: 12),
						Text('Về ứng dụng'),
					],
				),
				content: Column(
					mainAxisSize: MainAxisSize.min,
					crossAxisAlignment: CrossAxisAlignment.start,
					children: [
						const Text('Whale Booking'),
						const SizedBox(height: 8),
						Text(
							'Phiên bản: 1.0.0',
							style: Theme.of(context).textTheme.bodyMedium?.copyWith(
								color: Colors.grey.shade600,
							),
						),
						const SizedBox(height: 16),
						const Text('Ứng dụng đặt phòng khách sạn thông minh với giao diện hiện đại và tính năng toàn diện.'),
						const SizedBox(height: 16),
						const Text('© 2024 Whale Booking. All rights reserved.'),
					],
				),
				actions: [
					TextButton(
						onPressed: () => Navigator.pop(context),
						child: const Text('Đóng'),
					),
					TextButton(
						onPressed: () {
							Navigator.pop(context);
							ScaffoldMessenger.of(context).showSnackBar(
								const SnackBar(content: Text('Điều khoản sử dụng đang phát triển')),
							);
						},
						child: const Text('Điều khoản'),
					),
				],
			),
		);
	}

	Future<bool?> _showLogoutDialog(BuildContext context) {
		return showDialog<bool>(
			context: context,
			builder: (context) => AlertDialog(
				shape: RoundedRectangleBorder(
					borderRadius: BorderRadius.circular(20),
				),
				title: const Row(
					children: [
						Icon(Icons.logout, color: Colors.red),
						SizedBox(width: 12),
						Text('Xác nhận đăng xuất'),
					],
				),
				content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi ứng dụng?'),
				actions: [
					TextButton(
						onPressed: () => Navigator.pop(context, false),
						child: const Text('Hủy'),
					),
					ElevatedButton(
						onPressed: () => Navigator.pop(context, true),
						style: ElevatedButton.styleFrom(
							backgroundColor: Colors.red,
							foregroundColor: Colors.white,
						),
						child: const Text('Đăng xuất'),
					),
				],
			),
		);
	}
}

class _StatCard extends StatelessWidget {
	final IconData icon;
	final String label;
	final String value;
	final Color color;

	const _StatCard({
		required this.icon,
		required this.label,
		required this.value,
		required this.color,
	});

	@override
	Widget build(BuildContext context) {
		return Container(
			padding: const EdgeInsets.all(16),
			decoration: BoxDecoration(
				color: color.withOpacity(0.1),
				borderRadius: BorderRadius.circular(16),
				border: Border.all(color: color.withOpacity(0.2)),
			),
			child: Column(
				children: [
					Container(
						padding: const EdgeInsets.all(8),
						decoration: BoxDecoration(
							color: color.withOpacity(0.2),
							shape: BoxShape.circle,
						),
						child: Icon(icon, color: color, size: 24),
					),
					const SizedBox(height: 8),
					Text(
						value,
						style: TextStyle(
							fontSize: 20,
							fontWeight: FontWeight.bold,
							color: color,
						),
					),
					const SizedBox(height: 4),
					Text(
						label,
						style: TextStyle(
							fontSize: 12,
							color: color,
							fontWeight: FontWeight.w500,
						),
						textAlign: TextAlign.center,
					),
				],
			),
		);
	}
}

class _QuickActionButton extends StatelessWidget {
	final IconData icon;
	final String label;
	final Color color;
	final VoidCallback onTap;

	const _QuickActionButton({
		required this.icon,
		required this.label,
		required this.color,
		required this.onTap,
	});

	@override
	Widget build(BuildContext context) {
		return InkWell(
			onTap: onTap,
			borderRadius: BorderRadius.circular(16),
			child: Container(
				padding: const EdgeInsets.all(16),
				child: Column(
					children: [
						Container(
							padding: const EdgeInsets.all(12),
							decoration: BoxDecoration(
								color: color.withOpacity(0.1),
								shape: BoxShape.circle,
								border: Border.all(color: color.withOpacity(0.2)),
							),
							child: Icon(icon, color: color, size: 28),
						),
						const SizedBox(height: 8),
						Text(
							label,
							style: TextStyle(
								fontSize: 12,
								color: color,
								fontWeight: FontWeight.w600,
							),
							textAlign: TextAlign.center,
						),
					],
				),
			),
		);
	}
}

class _ModernListTile extends StatelessWidget {
	final Widget leading;
	final String title;
	final String subtitle;
	final VoidCallback onTap;

	const _ModernListTile({
		required this.leading,
		required this.title,
		required this.subtitle,
		required this.onTap,
	});

	@override
	Widget build(BuildContext context) {
		final theme = Theme.of(context);
		
		return ListTile(
			contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
			leading: leading,
			title: Text(
				title,
				style: theme.textTheme.titleMedium?.copyWith(
					fontWeight: FontWeight.w600,
				),
			),
			subtitle: Text(
				subtitle,
				style: theme.textTheme.bodyMedium?.copyWith(
					color: theme.colorScheme.onSurfaceVariant,
				),
			),
			trailing: Icon(
				Icons.chevron_right,
				color: theme.colorScheme.onSurfaceVariant,
			),
			onTap: onTap,
		);
	}
}