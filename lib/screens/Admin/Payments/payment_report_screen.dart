import 'package:flutter/material.dart';
import '../../../services/admin_service.dart';

class PaymentReportScreen extends StatefulWidget {
  const PaymentReportScreen({super.key});

  @override
  State<PaymentReportScreen> createState() => _PaymentReportScreenState();
}

class _PaymentReportScreenState extends State<PaymentReportScreen> {
  final AdminService _adminService = AdminService();
  Map<String, dynamic>? _reportData;
  bool _loading = false;
  String? _error;
  String _selectedPeriod = 'current_month'; // current_month, current_year, all

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final now = DateTime.now();
      final (ok, data, message) = await _getRevenueData(now);
      
      if (mounted) {
        setState(() {
          _loading = false;
          if (ok && data != null) {
            _reportData = data;
            print('Revenue Data Loaded: $_reportData');
          } else {
            _error = message ?? 'Lỗi tải báo cáo';
          }
        });
      }
    } catch (e) {
      print('Load Report Error: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<(bool, Map<String, dynamic>?, String?)> _getRevenueData(DateTime date) async {
    switch (_selectedPeriod) {
      case 'current_month':
        return await _adminService.getAppRevenue(year: date.year, month: date.month);
      case 'current_year':
        return await _adminService.getAppRevenue(year: date.year);
      case 'all':
      default:
        return await _adminService.getAppRevenue();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Báo cáo Doanh thu'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        elevation: 2,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() {
                _selectedPeriod = value;
              });
              _loadReport();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'current_month',
                child: Text('Tháng hiện tại'),
              ),
              const PopupMenuItem(
                value: 'current_year',
                child: Text('Năm hiện tại'),
              ),
              const PopupMenuItem(
                value: 'all',
                child: Text('Tất cả thời gian'),
              ),
            ],
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return _ErrorWidget(error: _error!, onRetry: _loadReport);
    }

    if (_reportData == null) {
      return const Center(child: Text('Không có dữ liệu'));
    }

    return RefreshIndicator(
      onRefresh: _loadReport,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPeriodSelector(),
            const SizedBox(height: 16),
            _buildSummarySection(),
            const SizedBox(height: 24),
            _buildTransactionTypeAnalysis(),
            const SizedBox(height: 24),
            _buildMonthlyAnalysis(),
            const SizedBox(height: 24),
            _buildTopAccommodations(),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.date_range, color: Colors.blue),
            const SizedBox(width: 8),
            const Text(
              'Thời gian:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: DropdownButton<String>(
                value: _selectedPeriod,
                isExpanded: true,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(
                    value: 'current_month',
                    child: Text('Tháng hiện tại'),
                  ),
                  DropdownMenuItem(
                    value: 'current_year',
                    child: Text('Năm hiện tại'),
                  ),
                  DropdownMenuItem(
                    value: 'all',
                    child: Text('Tất cả thời gian'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedPeriod = value;
                    });
                    _loadReport();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummarySection() {
    final theme = Theme.of(context);
    
    // Lấy dữ liệu từ cấu trúc API mới: data.overview
    final overview = _reportData?['overview'] as Map<String, dynamic>?;
    final kiGianBaoCao = overview?['kiGianBaoCao'] as Map<String, dynamic>?;
    final thongKeBoSung = _reportData?['thongKeBoSung'] as Map<String, dynamic>?;
    
    final tongSoGiaoDich = (overview?['tongSoGiaoDich'] ?? 0);
    final tongGiaTriGiaoDich = (overview?['tongGiaTriGiaoDich']?.toDouble() ?? 0.0);
    final doanhThuApp = (overview?['doanhThuApp']?.toDouble() ?? 0.0);
    final tyLeHoaHong = overview?['tyLeHoaHong']?.toString() ?? '10%';
    final giaoDichTrungBinh = (thongKeBoSung?['giaoDichTrungBinh']?.toDouble() ?? 0.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kỳ báo cáo
        if (kiGianBaoCao != null)
          Card(
            color: Colors.blue.shade50,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today, color: Colors.blue, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Kỳ: ${kiGianBaoCao['tuNgay']} - ${kiGianBaoCao['denNgay']}',
                      style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.blue),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        
        Text(
          'Tổng quan thanh toán',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.5,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            _SummaryCard(
              title: 'Tổng giao dịch',
              value: tongSoGiaoDich.toString(),
              icon: Icons.receipt_long,
              color: Colors.blue,
            ),
            _SummaryCard(
              title: 'Tổng giá trị GD',
              value: '${_formatCurrency(tongGiaTriGiaoDich)} ₫',
              icon: Icons.paid,
              color: Colors.purple,
            ),
            _SummaryCard(
              title: '💰 Doanh thu App ($tyLeHoaHong)',
              value: '${_formatCurrency(doanhThuApp)} ₫',
              icon: Icons.account_balance_wallet,
              color: Colors.green,
            ),
            _SummaryCard(
              title: 'GD trung bình',
              value: '${_formatCurrency(giaoDichTrungBinh)} ₫',
              icon: Icons.trending_up,
              color: Colors.orange,
            ),
          ],
        ),
      ],
    );
  }

  String _formatCurrency(num value) {
    return value.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'), 
      (match) => '${match[1]},'
    );
  }

  // Phân tích theo loại giao dịch
  Widget _buildTransactionTypeAnalysis() {
    final theme = Theme.of(context);
    final theoLoaiGiaoDich = _reportData?['theo_LoaiGiaoDich'] as List<dynamic>? ?? [];
    
    if (theoLoaiGiaoDich.isEmpty) return const SizedBox();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.category, color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  'Phân tích theo loại giao dịch',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: theoLoaiGiaoDich.length,
              separatorBuilder: (context, index) => const Divider(height: 24),
              itemBuilder: (context, index) {
                final item = theoLoaiGiaoDich[index] as Map<String, dynamic>;
                final loaiGiaoDich = item['loaiGiaoDich']?.toString() ?? '';
                final soGiaoDich = item['soGiaoDich'] ?? 0;
                final tongGiaTri = (item['tongGiaTriGiaoDich']?.toDouble() ?? 0.0);
                final doanhThuApp = (item['doanhThuApp']?.toDouble() ?? 0.0);
                
                return Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loaiGiaoDich,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '$soGiaoDich giao dịch',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${_formatCurrency(tongGiaTri)} ₫',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          Text(
                            '→ ${_formatCurrency(doanhThuApp)} ₫',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.green.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // Phân tích theo tháng
  Widget _buildMonthlyAnalysis() {
    final theme = Theme.of(context);
    final theoThang = _reportData?['theo_Thang'] as List<dynamic>? ?? [];
    
    if (theoThang.isEmpty) return const SizedBox();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.calendar_month, color: Colors.purple),
                const SizedBox(width: 8),
                Text(
                  'Phân tích theo tháng',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: MaterialStateProperty.all(Colors.grey.shade100),
                columns: const [
                  DataColumn(label: Text('Tháng', style: TextStyle(fontWeight: FontWeight.w600))),
                  DataColumn(label: Text('Số GD', style: TextStyle(fontWeight: FontWeight.w600)), numeric: true),
                  DataColumn(label: Text('Tổng giá trị', style: TextStyle(fontWeight: FontWeight.w600)), numeric: true),
                  DataColumn(label: Text('Doanh thu App', style: TextStyle(fontWeight: FontWeight.w600)), numeric: true),
                ],
                rows: theoThang.map((item) {
                  final data = item as Map<String, dynamic>;
                  final year = data['year'] ?? 0;
                  final month = data['month'] ?? 0;
                  final soGiaoDich = data['soGiaoDich'] ?? 0;
                  final tongGiaTri = (data['tongGiaTriGiaoDich']?.toDouble() ?? 0.0);
                  final doanhThuApp = (data['doanhThuApp']?.toDouble() ?? 0.0);
                  
                  return DataRow(cells: [
                    DataCell(Text('$month/$year')),
                    DataCell(Text(soGiaoDich.toString())),
                    DataCell(ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 100),
                      child: Text('${_formatCurrency(tongGiaTri)} ₫', overflow: TextOverflow.ellipsis),
                    )),
                    DataCell(ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 100),
                      child: Text(
                        '${_formatCurrency(doanhThuApp)} ₫',
                        style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    )),
                  ]);
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Top cơ sở đóng góp
  Widget _buildTopAccommodations() {
    final theme = Theme.of(context);
    final topCoSo = _reportData?['topCoSoDongGop'] as List<dynamic>? ?? [];
    
    if (topCoSo.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(Icons.business, size: 48, color: Colors.grey),
              const SizedBox(height: 8),
              Text(
                'Chưa có cơ sở nào có giao dịch',
                style: theme.textTheme.bodyLarge?.copyWith(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.emoji_events, color: Colors.amber),
                const SizedBox(width: 8),
                Text(
                  '🏆 Top 10 cơ sở đóng góp',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: topCoSo.length > 10 ? 10 : topCoSo.length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                final item = topCoSo[index] as Map<String, dynamic>;
                final tenCoSo = item['tenCoSo']?.toString() ?? 'N/A';
                final soGiaoDich = item['soGiaoDich'] ?? 0;
                final tongGiaTri = (item['tongGiaTriGiaoDich']?.toDouble() ?? 0.0);
                final doanhThuApp = (item['doanhThuAppTuCoSo']?.toDouble() ?? 0.0);
                final phanTramDongGop = (item['phanTramDongGop']?.toDouble() ?? 0.0);
                
                // Medal colors
                Color? medalColor;
                if (index == 0) medalColor = Colors.amber;
                else if (index == 1) medalColor = Colors.grey.shade400;
                else if (index == 2) medalColor = Colors.brown.shade300;
                
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: medalColor ?? Colors.blue.shade100,
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: medalColor != null ? Colors.white : Colors.blue,
                      ),
                    ),
                  ),
                  title: Text(
                    tenCoSo,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('$soGiaoDich giao dịch • ${_formatCurrency(tongGiaTri)} ₫'),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${_formatCurrency(doanhThuApp)} ₫',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Colors.green.shade700,
                        ),
                      ),
                      Text(
                        '${phanTramDongGop.toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  icon,
                  color: color,
                  size: 20,
                ),
              ],
            ),
            
            const SizedBox(height: 8),
            
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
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
