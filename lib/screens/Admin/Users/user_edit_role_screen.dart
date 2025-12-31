import 'package:flutter/material.dart';

import '../../../services/admin_service.dart';
import '../../../models/admin_user.dart';

class UserEditRoleScreen extends StatefulWidget {
  final AdminUser user;

  const UserEditRoleScreen({super.key, required this.user});

  @override
  State<UserEditRoleScreen> createState() => _UserEditRoleScreenState();
}

class _UserEditRoleScreenState extends State<UserEditRoleScreen> {
  final AdminService _adminService = AdminService();
  late String _selectedRole;
  bool _loading = false;

  final List<Map<String, String>> _roles = [
    {'value': 'KhachHang', 'display': 'Khách hàng', 'description': 'Có thể đặt phòng và quản lý đơn đặt của mình'},
    {'value': 'ChuCoSo', 'display': 'Chủ cơ sở', 'description': 'Quản lý cơ sở lưu trú, phòng và đơn đặt'},
    {'value': 'Admin', 'display': 'Quản trị viên', 'description': 'Toàn quyền quản lý hệ thống'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.user.vaiTro;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasChanged = _selectedRole != widget.user.vaiTro;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chỉnh sửa vai trò'),
        actions: [
          if (hasChanged)
            TextButton(
              onPressed: _loading ? null : _updateRole,
              child: _loading 
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Lưu'),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User info card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundImage: widget.user.anhDaiDien != null && widget.user.anhDaiDien!.isNotEmpty
                          ? NetworkImage(widget.user.anhDaiDien!)
                          : null,
                      child: widget.user.anhDaiDien == null || widget.user.anhDaiDien!.isEmpty
                          ? Text(
                              widget.user.hoTen.isNotEmpty ? widget.user.hoTen[0].toUpperCase() : 'U',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            )
                          : null,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.user.hoTen,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            widget.user.email,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: widget.user.roleColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: widget.user.roleColor.withOpacity(0.3)),
                            ),
                            child: Text(
                              'Hiện tại: ${widget.user.displayRole}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: widget.user.roleColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Role selection
            Text(
              'Chọn vai trò mới',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Lựa chọn vai trò sẽ quyết định quyền hạn của người dùng trong hệ thống.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Role options
            ..._roles.map((role) => _RoleOption(
              value: role['value']!,
              title: role['display']!,
              description: role['description']!,
              selected: _selectedRole == role['value'],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedRole = value;
                  });
                }
              },
            )),
            
            const SizedBox(height: 24),
            
            // Warning if changing to admin
            if (_selectedRole == 'Admin' && widget.user.vaiTro != 'Admin')
              Card(
                color: theme.colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Cảnh báo quan trọng',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: theme.colorScheme.onErrorContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Vai trò Quản trị viên có toàn quyền trong hệ thống. Hãy cân nhắc kỹ trước khi thay đổi.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onErrorContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            
            const SizedBox(height: 32),
            
            // Save button
            if (hasChanged)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _updateRole,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _loading
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 8),
                            Text('Đang cập nhật...'),
                          ],
                        )
                      : const Text('Cập nhật vai trò'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateRole() async {
    setState(() {
      _loading = true;
    });

    final (ok, message) = await _adminService.updateUserRole(widget.user.id, _selectedRole);
    
    if (mounted) {
      setState(() {
        _loading = false;
      });

      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message ?? 'Cập nhật vai trò thành công')),
        );
        Navigator.of(context).pop(true); // Return true to indicate success
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message ?? 'Cập nhật vai trò thất bại'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }
}

class _RoleOption extends StatelessWidget {
  final String value;
  final String title;
  final String description;
  final bool selected;
  final ValueChanged<String?>? onChanged;

  const _RoleOption({
    required this.value,
    required this.title,
    required this.description,
    required this.selected,
    this.onChanged,
  });

  Color _getRoleColor() {
    switch (value) {
      case 'Admin':
        return const Color(0xFFE91E63); // Pink
      case 'ChuCoSo':
        return const Color(0xFF2196F3); // Blue
      case 'KhachHang':
        return const Color(0xFF4CAF50); // Green
      default:
        return const Color(0xFF9E9E9E); // Grey
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final roleColor = _getRoleColor();
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: selected ? 2 : 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? roleColor : theme.colorScheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: RadioListTile<String>(
        value: value,
        groupValue: selected ? value : null,
        onChanged: onChanged,
        activeColor: roleColor,
        title: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: roleColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: selected ? roleColor : null,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(left: 16, top: 4),
          child: Text(
            description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }
}
