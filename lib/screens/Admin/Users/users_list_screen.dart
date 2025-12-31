import 'package:flutter/material.dart';

import '../../../services/admin_service.dart';
import '../../../models/admin_user.dart';
import 'user_edit_role_screen.dart';

class UsersListScreen extends StatefulWidget {
  const UsersListScreen({super.key});

  @override
  State<UsersListScreen> createState() => _UsersListScreenState();
}

class _UsersListScreenState extends State<UsersListScreen> {
  final AdminService _adminService = AdminService();
  List<AdminUser> _users = [];
  bool _loading = false;
  String? _error;
  String _searchQuery = '';
  String _selectedRole = 'Tất cả';

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final (ok, users, message) = await _adminService.getAllUsers();
    if (mounted) {
      setState(() {
        _loading = false;
        if (ok && users != null) {
          _users = users;
        } else {
          _error = message ?? 'Lỗi không xác định';
        }
      });
    }
  }

  List<AdminUser> get _filteredUsers {
    var filtered = _users;
    
    // Lọc theo tìm kiếm
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((user) {
        return user.hoTen.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               user.email.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }
    
    // Debug: In ra tất cả vai trò
    print('All user roles: ${_users.map((u) => u.vaiTro).toSet()}');
    
    // Lọc theo vai trò
    if (_selectedRole != 'Tất cả') {
      print('Filtering by role: $_selectedRole');
      filtered = filtered.where((user) {
        bool matches = false;
        
        switch (_selectedRole) {
          case 'Quản trị viên':
            matches = user.vaiTro == 'Admin';
            break;
          case 'Chủ cơ sở':
            matches = user.vaiTro == 'ChuCoSo';
            break;
          case 'Khách hàng':
            matches = user.vaiTro == 'KhachHang';
            break;
        }
        
        print('User ${user.id}: ${user.vaiTro} matches $_selectedRole? $matches');
        return matches;
      }).toList();
    }
    
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      body: Column(
        children: [
          // Search and filter bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant)),
            ),
            child: Column(
              children: [
                // Search field
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Tìm kiếm theo tên hoặc email...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
                const SizedBox(height: 12),
                // Role filter
                Row(
                  children: [
                    Text('Vai trò:', style: theme.textTheme.titleSmall),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: ['Tất cả', 'Quản trị viên', 'Chủ cơ sở', 'Khách hàng'].map((role) {
                            final isSelected = _selectedRole == role;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(role),
                                selected: isSelected,
                                onSelected: (selected) {
                                  setState(() {
                                    _selectedRole = role;
                                  });
                                },
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // User list
          Expanded(
            child: _loading 
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? _ErrorWidget(error: _error!, onRetry: _loadUsers)
                    : _filteredUsers.isEmpty
                        ? _EmptyWidget(hasSearch: _searchQuery.isNotEmpty || _selectedRole != 'Tất cả')
                        : RefreshIndicator(
                            onRefresh: _loadUsers,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _filteredUsers.length,
                              itemBuilder: (context, index) {
                                final user = _filteredUsers[index];
                                return _UserCard(
                                  user: user,
                                  onEditRole: () => _editUserRole(user),
                                  onViewDetails: () => _viewUserDetails(user),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadUsers,
        tooltip: 'Tải lại',
        child: const Icon(Icons.refresh),
      ),
    );
  }

  void _editUserRole(AdminUser user) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => UserEditRoleScreen(user: user),
      ),
    );
    if (result == true) {
      _loadUsers(); // Reload data if role was updated
    }
  }

  void _viewUserDetails(AdminUser user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _UserDetailsSheet(user: user),
    );
  }
}

class _UserCard extends StatelessWidget {
  final AdminUser user;
  final VoidCallback onEditRole;
  final VoidCallback onViewDetails;

  const _UserCard({
    required this.user,
    required this.onEditRole,
    required this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onViewDetails,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 24,
                backgroundImage: user.anhDaiDien != null && user.anhDaiDien!.isNotEmpty
                    ? NetworkImage(user.anhDaiDien!)
                    : null,
                child: user.anhDaiDien == null || user.anhDaiDien!.isEmpty
                    ? Text(
                        user.hoTen.isNotEmpty ? user.hoTen[0].toUpperCase() : 'U',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      )
                    : null,
              ),
              
              const SizedBox(width: 16),
              
              // User info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.hoTen,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.email,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: user.roleColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: user.roleColor.withOpacity(0.3)),
                      ),
                      child: Text(
                        user.displayRole,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: user.roleColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Actions
              IconButton(
                onPressed: onEditRole,
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Chỉnh sửa vai trò',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserDetailsSheet extends StatelessWidget {
  final AdminUser user;

  const _UserDetailsSheet({required this.user});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      minChildSize: 0.5,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurfaceVariant.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              
              // Content
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 32,
                            backgroundImage: user.anhDaiDien != null && user.anhDaiDien!.isNotEmpty
                                ? NetworkImage(user.anhDaiDien!)
                                : null,
                            child: user.anhDaiDien == null || user.anhDaiDien!.isEmpty
                                ? Text(
                                    user.hoTen.isNotEmpty ? user.hoTen[0].toUpperCase() : 'U',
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
                                  user.hoTen,
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: user.roleColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: user.roleColor.withOpacity(0.3)),
                                  ),
                                  child: Text(
                                    user.displayRole,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: user.roleColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Details
                      _DetailItem(
                        icon: Icons.email_outlined,
                        label: 'Email',
                        value: user.email,
                      ),
                      _DetailItem(
                        icon: Icons.phone_outlined,
                        label: 'Số điện thoại',
                        value: user.soDienThoai ?? 'Chưa cập nhật',
                      ),
                      _DetailItem(
                        icon: Icons.calendar_today_outlined,
                        label: 'Ngày tạo',
                        value: '${user.ngayTao.day}/${user.ngayTao.month}/${user.ngayTao.year}',
                      ),
                      _DetailItem(
                        icon: Icons.badge_outlined,
                        label: 'ID người dùng',
                        value: '#${user.id}',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DetailItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorWidget extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _ErrorWidget({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(
            'Đã xảy ra lỗi',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }
}

class _EmptyWidget extends StatelessWidget {
  final bool hasSearch;

  const _EmptyWidget({required this.hasSearch});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasSearch ? Icons.search_off : Icons.people_outline,
            size: 64,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            hasSearch ? 'Không tìm thấy người dùng' : 'Chưa có người dùng',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            hasSearch 
                ? 'Thử thay đổi từ khóa tìm kiếm hoặc bộ lọc'
                : 'Danh sách người dùng sẽ hiển thị ở đây',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
