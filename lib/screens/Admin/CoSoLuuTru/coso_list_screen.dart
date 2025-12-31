import 'package:flutter/material.dart';

import '../../../services/admin_service.dart';
import '../../../models/admin_accommodation.dart';
import 'coso_approve_reject_screen.dart';

class CoSoListScreen extends StatefulWidget {
  const CoSoListScreen({super.key});

  @override
  State<CoSoListScreen> createState() => _CoSoListScreenState();
}

class _CoSoListScreenState extends State<CoSoListScreen> {
  final AdminService _adminService = AdminService();
  List<AdminAccommodation> _accommodations = [];
  bool _loading = false;
  String? _error;
  String _searchQuery = '';
  String _selectedStatus = 'Tất cả';

  @override
  void initState() {
    super.initState();
    _loadAccommodations();
  }

  Future<void> _loadAccommodations() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final (ok, accommodations, message) = await _adminService.getAllAccommodations();
    if (mounted) {
      setState(() {
        _loading = false;
        if (ok && accommodations != null) {
          _accommodations = accommodations;
        } else {
          _error = message ?? 'Lỗi không xác định';
        }
      });
    }
  }

  List<AdminAccommodation> get _filteredAccommodations {
    var filtered = _accommodations;
    
    // Lọc theo tìm kiếm
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((accommodation) {
        return accommodation.tenCoSo.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               accommodation.diaChi.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               (accommodation.tenChuCoSo?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);
      }).toList();
    }
    
    // Debug: Print all accommodation statuses
    print('All accommodation statuses: ${_accommodations.map((a) => a.trangThai).toSet()}');
    
    // Lọc theo trạng thái
    if (_selectedStatus != 'Tất cả') {
      print('Filtering by status: $_selectedStatus');
      filtered = filtered.where((accommodation) {
        print('Accommodation ${accommodation.id}: ${accommodation.trangThai} == $_selectedStatus? ${accommodation.trangThai == _selectedStatus}');
        return accommodation.trangThai == _selectedStatus;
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
                    hintText: 'Tìm kiếm theo tên cơ sở, địa chỉ...',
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
                // Status filter
                Row(
                  children: [
                    Text('Trạng thái:', style: theme.textTheme.titleSmall),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: ['Tất cả', 'Chờ duyệt', 'Đã duyệt', 'Từ chối'].map((status) {
                            final isSelected = _selectedStatus == status;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(status),
                                selected: isSelected,
                                onSelected: (selected) {
                                  setState(() {
                                    _selectedStatus = status;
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
          
          // Accommodation list
          Expanded(
            child: _loading 
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? _ErrorWidget(error: _error!, onRetry: _loadAccommodations)
                    : _filteredAccommodations.isEmpty
                        ? _EmptyWidget(hasSearch: _searchQuery.isNotEmpty || _selectedStatus != 'Tất cả')
                        : RefreshIndicator(
                            onRefresh: _loadAccommodations,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _filteredAccommodations.length,
                              itemBuilder: (context, index) {
                                final accommodation = _filteredAccommodations[index];
                                return _AccommodationCard(
                                  accommodation: accommodation,
                                  onAction: () => _showActionDialog(accommodation),
                                  onViewDetails: () => _viewAccommodationDetails(accommodation),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadAccommodations,
        tooltip: 'Tải lại',
        child: const Icon(Icons.refresh),
      ),
    );
  }

  void _showActionDialog(AdminAccommodation accommodation) {
    if (accommodation.isPending) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CoSoApproveRejectScreen(accommodation: accommodation),
        ),
      ).then((updated) {
        if (updated == true) _loadAccommodations();
      });
    } else {
      _viewAccommodationDetails(accommodation);
    }
  }

  void _viewAccommodationDetails(AdminAccommodation accommodation) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _AccommodationDetailsSheet(accommodation: accommodation),
    );
  }
}

class _AccommodationCard extends StatelessWidget {
  final AdminAccommodation accommodation;
  final VoidCallback onAction;
  final VoidCallback onViewDetails;

  const _AccommodationCard({
    required this.accommodation,
    required this.onAction,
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          accommodation.tenCoSo,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          accommodation.diaChi,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (accommodation.tenChuCoSo != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Chủ cơ sở: ${accommodation.tenChuCoSo}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  
                  // Status badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: accommodation.statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: accommodation.statusColor.withOpacity(0.3)),
                    ),
                    child: Text(
                      accommodation.displayStatus,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accommodation.statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 12),
              
              // Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Tạo: ${accommodation.ngayTao.day}/${accommodation.ngayTao.month}/${accommodation.ngayTao.year}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  
                  if (accommodation.isPending)
                    ElevatedButton.icon(
                      onPressed: onAction,
                      icon: const Icon(Icons.approval, size: 16),
                      label: const Text('Duyệt'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        minimumSize: Size.zero,
                      ),
                    )
                  else
                    TextButton(
                      onPressed: onViewDetails,
                      child: const Text('Xem chi tiết'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccommodationDetailsSheet extends StatelessWidget {
  final AdminAccommodation accommodation;

  const _AccommodationDetailsSheet({required this.accommodation});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return DraggableScrollableSheet(
      initialChildSize: 0.8,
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
                          Expanded(
                            child: Text(
                              accommodation.tenCoSo,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: accommodation.statusColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: accommodation.statusColor.withOpacity(0.3)),
                            ),
                            child: Text(
                              accommodation.displayStatus,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: accommodation.statusColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Details
                      _DetailItem(
                        icon: Icons.location_on_outlined,
                        label: 'Địa chỉ',
                        value: accommodation.diaChi,
                      ),
                      if (accommodation.tenChuCoSo != null)
                        _DetailItem(
                          icon: Icons.person_outline,
                          label: 'Chủ cơ sở',
                          value: accommodation.tenChuCoSo!,
                        ),
                      _DetailItem(
                        icon: Icons.calendar_today_outlined,
                        label: 'Ngày tạo',
                        value: '${accommodation.ngayTao.day}/${accommodation.ngayTao.month}/${accommodation.ngayTao.year}',
                      ),
                      if (accommodation.ngayDuyet != null)
                        _DetailItem(
                          icon: Icons.check_circle_outline,
                          label: 'Ngày duyệt',
                          value: '${accommodation.ngayDuyet!.day}/${accommodation.ngayDuyet!.month}/${accommodation.ngayDuyet!.year}',
                        ),
                      if (accommodation.lyDoTuChoi != null && accommodation.lyDoTuChoi!.isNotEmpty)
                        _DetailItem(
                          icon: Icons.cancel_outlined,
                          label: 'Lý do từ chối',
                          value: accommodation.lyDoTuChoi!,
                        ),
                      _DetailItem(
                        icon: Icons.tag_outlined,
                        label: 'ID cơ sở',
                        value: '#${accommodation.id}',
                      ),
                      if (accommodation.moTa != null && accommodation.moTa!.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Mô tả',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          accommodation.moTa!,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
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
            hasSearch ? Icons.search_off : Icons.business_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            hasSearch ? 'Không tìm thấy cơ sở' : 'Chưa có cơ sở lưu trú',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            hasSearch 
                ? 'Thử thay đổi từ khóa tìm kiếm hoặc bộ lọc'
                : 'Danh sách cơ sở lưu trú sẽ hiển thị ở đây',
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
