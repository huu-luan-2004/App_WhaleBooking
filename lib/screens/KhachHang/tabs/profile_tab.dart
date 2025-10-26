import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hotel_booking_app/services/auth_service.dart';
import 'package:hotel_booking_app/models/user_profile.dart';
import 'package:hotel_booking_app/screens/KhachHang/profile/edit_profile_screen.dart';

class ProfileTab extends StatefulWidget {
	const ProfileTab({super.key});

	@override
	State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
	Future<(bool ok, UserProfile? data, String? message)>? _future;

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
		_future = AuthService().getUserProfile();
	}

	@override
	Widget build(BuildContext context) {
		final user = FirebaseAuth.instance.currentUser;

		return SafeArea(
			child: SingleChildScrollView(
				padding: const EdgeInsets.all(16),
				child: Column(
					crossAxisAlignment: CrossAxisAlignment.stretch,
					children: [
									FutureBuilder<(bool ok, UserProfile? data, String? message)>(
										future: _future,
										builder: (context, snapshot) {
											final theme = Theme.of(context);
											final outline = theme.colorScheme.outlineVariant;
											Widget content;
											if (snapshot.connectionState == ConnectionState.waiting) {
												content = const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
											} else if (snapshot.hasError) {
												content = Padding(
													padding: const EdgeInsets.all(16),
													child: Text('Lỗi tải hồ sơ: ${snapshot.error}', style: theme.textTheme.bodyMedium),
												);
											} else {
												  final rec = snapshot.data;
												  final ok = rec?.$1 ?? false;
												  final profile = rec?.$2;
												  final message = rec?.$3;
												  final displayName = (profile != null && profile.name.trim().isNotEmpty)
													  ? profile.name
														: ((user?.displayName?.trim().isNotEmpty == true) ? user!.displayName!.trim() : 'Khách hàng');
												final phone = profile?.phone ?? (user?.phoneNumber ?? 'Chưa cập nhật');
												final email = profile?.email ?? (user?.email ?? 'Chưa cập nhật');

												  if (!ok && message != null) {
													// hiển thị thông báo nhưng vẫn render với fallback
													WidgetsBinding.instance.addPostFrameCallback((_) {
														if (context.mounted) {
															ScaffoldMessenger.of(context).showSnackBar(
																							SnackBar(content: Text(message)),
															);
														}
													});
												}

												content = Padding(
													padding: const EdgeInsets.all(16),
													child: Row(
														children: [
															CircleAvatar(
																radius: 32,
																backgroundImage: (profile?.avatarUrl != null && profile!.avatarUrl!.isNotEmpty)
																	? NetworkImage(profile.avatarUrl!)
																	: null,
																child: (profile?.avatarUrl == null || profile!.avatarUrl!.isEmpty)
																	? Text(
																		_initials(displayName),
																		style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
																	  )
																	: null,
															),
															const SizedBox(width: 16),
															Expanded(
																child: Column(
																	crossAxisAlignment: CrossAxisAlignment.start,
																	children: [
																		Text(
																			displayName,
																			style: theme.textTheme.titleLarge,
																			overflow: TextOverflow.ellipsis,
																		),
																		const SizedBox(height: 8),
																		Row(
																			children: [
																				Icon(Icons.phone_outlined, size: 16, color: theme.colorScheme.onSurfaceVariant),
																				const SizedBox(width: 6),
																				Expanded(
																					child: Text(
																						phone,
																						style: theme.textTheme.bodyMedium?.copyWith(
																									color: theme.colorScheme.onSurfaceVariant,
																								),
																						overflow: TextOverflow.ellipsis,
																					),
																				),
																			],
																		),
																		const SizedBox(height: 4),
																		Row(
																			children: [
																				Icon(Icons.email_outlined, size: 16, color: theme.colorScheme.onSurfaceVariant),
																				const SizedBox(width: 6),
																				Expanded(
																					child: Text(
																						email,
																						style: theme.textTheme.bodyMedium?.copyWith(
																									color: theme.colorScheme.onSurfaceVariant,
																								),
																						overflow: TextOverflow.ellipsis,
																					),
																				),
																			],
																		),
																	],
																),
															),
															const SizedBox(width: 8),
															OutlinedButton.icon(
																onPressed: () async {
																	final changed = await Navigator.of(context).push<bool>(
																		MaterialPageRoute(builder: (_) => const EditProfileScreen()),
																	);
																	if (changed == true && mounted) {
																		_refresh();
																	}
																},
																icon: const Icon(Icons.edit_outlined),
																label: const Text('Chỉnh sửa'),
															),
														],
													),
												);
											}

											return Card(
												elevation: 0,
												shape: RoundedRectangleBorder(
													borderRadius: BorderRadius.circular(16),
													side: BorderSide(color: outline),
												),
												child: content,
											);
										},
									),

						const SizedBox(height: 16),

						// Quick actions / settings
						Card(
							elevation: 0,
							shape: RoundedRectangleBorder(
								borderRadius: BorderRadius.circular(16),
								side: BorderSide(
									color: Theme.of(context).colorScheme.outlineVariant,
								),
							),
							child: Column(
								children: [
									ListTile(
										leading: const Icon(Icons.badge_outlined),
										title: const Text('Thông tin cá nhân'),
										trailing: const Icon(Icons.chevron_right),
										onTap: () {
											ScaffoldMessenger.of(context).showSnackBar(
												const SnackBar(content: Text('Đi tới thông tin cá nhân (đang phát triển)')),
											);
										},
									),
									const Divider(height: 1),
									ListTile(
										leading: const Icon(Icons.receipt_long_outlined),
										title: const Text('Đơn đặt của tôi'),
										subtitle: const Text('Xem lịch sử đặt phòng'),
										trailing: const Icon(Icons.chevron_right),
										onTap: () {
											ScaffoldMessenger.of(context).showSnackBar(
												const SnackBar(content: Text('Chuyển sang tab "Đơn đặt" để xem.')),
											);
										},
									),
									const Divider(height: 1),
									ListTile(
										leading: const Icon(Icons.settings_outlined),
										title: const Text('Cài đặt'),
										trailing: const Icon(Icons.chevron_right),
										onTap: () {
											ScaffoldMessenger.of(context).showSnackBar(
												const SnackBar(content: Text('Mục cài đặt đang phát triển.')),
											);
										},
									),
									const Divider(height: 1),
									ListTile(
										leading: const Icon(Icons.support_agent_outlined),
										title: const Text('Trung tâm hỗ trợ'),
										trailing: const Icon(Icons.chevron_right),
										onTap: () {
											ScaffoldMessenger.of(context).showSnackBar(
												const SnackBar(content: Text('Liên hệ hỗ trợ: support@example.com')),
											);
										},
									),
								],
							),
						),

						const SizedBox(height: 16),

						FilledButton.icon(
							onPressed: () async {
								await AuthService().logout();
								if (!context.mounted) return;
								Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
							},
							icon: const Icon(Icons.logout),
							label: const Text('Đăng xuất'),
						),
					],
				),
			),
		);
	}
}

