import 'package:flutter/material.dart';

import '../../../services/admin_service.dart';
import '../../../models/admin_booking.dart';

class BookingListScreen extends StatefulWidget {
  const BookingListScreen({super.key});

  @override
  State<BookingListScreen> createState() => _BookingListScreenState();
}

class _BookingListScreenState extends State<BookingListScreen> {
  final AdminService _adminService = AdminService();
  List<AdminBooking> _bookings = [];
  bool _loading = false;
  String? _error;
  String _searchQuery = '';
  String _selectedStatus = 'Tất cả';

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final (ok, bookings, message) = await _adminService.getEnhancedBookings(pageSize: 50);
    if (mounted) {
      setState(() {
        _loading = false;
        if (ok && bookings != null) {
          _bookings = bookings;
        } else {
          _error = message ?? 'Lỗi không xác định';
        }
      });
    }
  }

  List<AdminBooking> get _filteredBookings {
    var filtered = _bookings;
    
    // Debug: Print all status values
    print('All booking statuses: ${_bookings.map((b) => b.trangThai).toSet()}');
    
    // Lọc theo tìm kiếm
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((booking) {
        return booking.tenKhachHang.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               booking.maGiaoDich.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               booking.tenCoSo.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               booking.tenPhong.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }
    
    // Lọc theo trạng thái
    if (_selectedStatus != 'Tất cả') {
      print('Filtering by status: $_selectedStatus');
      filtered = filtered.where((booking) {
        bool matches = false;
        
        switch (_selectedStatus) {
          case 'Đã xác nhận':
            matches = booking.trangThai == '1' || booking.trangThai == 'DA_XAC_NHAN';
            break;
          case 'Đã cọc':
            matches = booking.trangThai == '2' || booking.trangThai == 'DA_COC' || booking.trangThai == 'DEPOSITED';
            break;
          case 'Đã thanh toán đủ':
            matches = booking.trangThai == '4' || booking.trangThai == 'DA_THANH_TOAN' || booking.trangThai == 'FULLY_PAID';
            break;
          case 'Hoàn thành':
            matches = booking.trangThai == '5' || booking.trangThai == 'HOAN_THANH';
            break;
          case 'Đã hủy':
            // Try multiple possible values for cancelled status
            matches = booking.trangThai == '6' || 
                     booking.trangThai == '3' || 
                     booking.trangThai == '7' ||
                     booking.trangThai == 'DA_HUY' ||
                     booking.trangThai == 'CANCELLED' ||
                     booking.trangThai == 'HUY';
            break;
          default:
            matches = false;
        }
        
        print('Booking ${booking.id}: ${booking.trangThai} matches $_selectedStatus? $matches');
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
                    hintText: 'Tìm kiếm theo tên KH, mã GD, cơ sở...',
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
                // Status filter dropdown  
                Row(
                  children: [
                    Text('Lọc:', style: theme.textTheme.bodySmall),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 140,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceVariant.withOpacity(0.1),
                          border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: DropdownButton<String>(
                          value: _selectedStatus,
                          isExpanded: true,
                          underline: const SizedBox(),
                          icon: Icon(Icons.expand_more, size: 16),
                          items: ['Tất cả', 'Đã xác nhận', 'Đã cọc', 'Đã thanh toán đủ', 'Hoàn thành', 'Đã hủy']
                              .map((status) => DropdownMenuItem<String>(
                                    value: status,
                                    child: Text(
                                      status,
                                      style: theme.textTheme.bodySmall,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: (String? newValue) {
                            if (newValue != null) {
                              setState(() {
                                _selectedStatus = newValue;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Booking list
          Expanded(
            child: _loading 
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? _ErrorWidget(error: _error!, onRetry: _loadBookings)
                    : _filteredBookings.isEmpty
                        ? _EmptyWidget(hasSearch: _searchQuery.isNotEmpty || _selectedStatus != 'Tất cả')
                        : RefreshIndicator(
                            onRefresh: _loadBookings,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _filteredBookings.length,
                              itemBuilder: (context, index) {
                                final booking = _filteredBookings[index];
                                return _BookingCard(
                                  booking: booking,
                                  onUpdateStatus: () => _updateBookingStatus(booking),
                                  onCancel: () => _cancelBooking(booking),
                                  onViewDetails: () => _viewBookingDetails(booking),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadBookings,
        tooltip: 'Tải lại',
        child: const Icon(Icons.refresh),
      ),
    );
  }

  void _updateBookingStatus(AdminBooking booking) {
    if (!booking.canUpdateStatus) return;
    
    showDialog(
      context: context,
      builder: (context) => _BookingStatusDialog(
        booking: booking,
        onStatusChanged: (newStatus) async {
          final (ok, message) = await _adminService.updateBookingStatus(booking.id, newStatus);
          if (ok) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(message ?? 'Cập nhật trạng thái thành công')),
            );
            _loadBookings();
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(message ?? 'Cập nhật trạng thái thất bại'),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          }
        },
      ),
    );
  }

  void _cancelBooking(AdminBooking booking) async {
    if (!booking.canCancel) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận hủy đặt phòng'),
        content: Text('Bạn có chắc chắn muốn hủy đặt phòng "${booking.maGiaoDich}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Không'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Hủy đặt phòng'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final (ok, message) = await _adminService.cancelBooking(booking.id);
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message ?? 'Hủy đặt phòng thành công')),
        );
        _loadBookings();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message ?? 'Hủy đặt phòng thất bại'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  void _viewBookingDetails(AdminBooking booking) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _BookingDetailsSheet(booking: booking),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final AdminBooking booking;
  final VoidCallback onUpdateStatus;
  final VoidCallback onCancel;
  final VoidCallback onViewDetails;

  const _BookingCard({
    required this.booking,
    required this.onUpdateStatus,
    required this.onCancel,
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
                          booking.maGiaoDich,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          booking.tenKhachHang,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (booking.emailKhachHang.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            booking.emailKhachHang,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
                            ),
                          ),
                        ],
                        if (booking.soDienThoaiKhachHang != null && booking.soDienThoaiKhachHang!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            booking.soDienThoaiKhachHang!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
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
                      color: booking.statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: booking.statusColor.withOpacity(0.3)),
                    ),
                    child: Text(
                      booking.displayStatus,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: booking.statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 12),
              
              // Booking details
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${booking.tenCoSo} - ${booking.tenPhong}', style: theme.textTheme.bodySmall),
                        const SizedBox(height: 2),
                        Text(
                          '${booking.ngayCheckIn.day}/${booking.ngayCheckIn.month} - ${booking.ngayCheckOut.day}/${booking.ngayCheckOut.month}',
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${booking.tongTien.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]},')} ₫',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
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
                    'Tạo: ${booking.ngayTao.day}/${booking.ngayTao.month}/${booking.ngayTao.year}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (booking.canUpdateStatus)
                        TextButton.icon(
                          onPressed: onUpdateStatus,
                          icon: const Icon(Icons.edit, size: 16),
                          label: const Text('Cập nhật'),
                        ),
                      if (booking.canCancel)
                        TextButton.icon(
                          onPressed: onCancel,
                          icon: const Icon(Icons.cancel, size: 16),
                          label: const Text('Hủy'),
                          style: TextButton.styleFrom(
                            foregroundColor: theme.colorScheme.error,
                          ),
                        ),
                    ],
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

class _BookingStatusDialog extends StatefulWidget {
  final AdminBooking booking;
  final Function(String) onStatusChanged;

  const _BookingStatusDialog({
    required this.booking,
    required this.onStatusChanged,
  });

  @override
  State<_BookingStatusDialog> createState() => _BookingStatusDialogState();
}

class _BookingStatusDialogState extends State<_BookingStatusDialog> {
  late String _selectedStatus;
  bool _loading = false;

  final List<Map<String, String>> _statusOptions = [
    {'value': 'CHO_XAC_NHAN', 'display': 'Chờ xác nhận'},
    {'value': 'DA_XAC_NHAN', 'display': 'Đã xác nhận'},
    {'value': 'DA_THANH_TOAN', 'display': 'Đã thanh toán'},
    {'value': 'HOAN_THANH', 'display': 'Hoàn thành'},
    {'value': 'DA_HUY', 'display': 'Đã hủy'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.booking.trangThai;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return AlertDialog(
      title: const Text('Cập nhật trạng thái đặt phòng'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Đơn đặt: ${widget.booking.maGiaoDich}'),
          const SizedBox(height: 16),
          Text('Chọn trạng thái mới:', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          ..._statusOptions.map((status) {
            return RadioListTile<String>(
              title: Text(status['display']!),
              value: status['value']!,
              groupValue: _selectedStatus,
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedStatus = value;
                  });
                }
              },
              contentPadding: EdgeInsets.zero,
            );
          }),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          onPressed: _loading || _selectedStatus == widget.booking.trangThai
              ? null
              : () async {
                  setState(() {
                    _loading = true;
                  });
                  await widget.onStatusChanged(_selectedStatus);
                  if (mounted) {
                    Navigator.pop(context);
                  }
                },
          child: _loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Cập nhật'),
        ),
      ],
    );
  }
}

// Duplicate widgets from other screens
class _BookingDetailsSheet extends StatelessWidget {
  final AdminBooking booking;

  const _BookingDetailsSheet({required this.booking});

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
                              booking.maGiaoDich,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: booking.statusColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: booking.statusColor.withOpacity(0.3)),
                            ),
                            child: Text(
                              booking.displayStatus,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: booking.statusColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Customer details
                      Text('Thông tin khách hàng', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Text('Tên: ${booking.tenKhachHang}'),
                      Text('Email: ${booking.emailKhachHang}'),
                      
                      const SizedBox(height: 16),
                      
                      // Booking details
                      Text('Chi tiết đặt phòng', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Text('Cơ sở: ${booking.tenCoSo}'),
                      Text('Phòng: ${booking.tenPhong}'),
                      Text('Check-in: ${booking.ngayCheckIn.day}/${booking.ngayCheckIn.month}/${booking.ngayCheckIn.year}'),
                      Text('Check-out: ${booking.ngayCheckOut.day}/${booking.ngayCheckOut.month}/${booking.ngayCheckOut.year}'),
                      Text('Số đêm: ${booking.soNgay}'),
                      Text('Tổng tiền: ${booking.tongTien.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]},')} ₫'),
                      Text('Ngày tạo: ${booking.ngayTao.day}/${booking.ngayTao.month}/${booking.ngayTao.year}'),
                      
                      if (booking.ghiChu != null && booking.ghiChu!.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text('Ghi chú', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Text(booking.ghiChu!),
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
            hasSearch ? Icons.search_off : Icons.receipt_long_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            hasSearch ? 'Không tìm thấy đặt phòng' : 'Chưa có đặt phòng',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            hasSearch 
                ? 'Thử thay đổi từ khóa tìm kiếm hoặc bộ lọc'
                : 'Danh sách đặt phòng sẽ hiển thị ở đây',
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
