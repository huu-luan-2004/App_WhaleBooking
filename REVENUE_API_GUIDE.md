# 📊 Hướng dẫn sử dụng API Doanh thu App - Flutter Implementation

API tính doanh thu của app từ hoa hồng 10% của các giao dịch thanh toán.

---

## 🔗 API Endpoints

### 1. API Chính (Yêu cầu Admin)
```
GET /api/payments/app-revenue
```
**Yêu cầu:** Token đăng nhập với role Admin

### 2. API Demo (Không yêu cầu đăng nhập)
```
GET /api/payments/app-revenue-demo
```
**Mục đích:** Test nhanh, không cần authentication

---

## 📋 Tham số Query

### Cách 1: Theo khoảng thời gian tùy chỉnh
```
GET /api/payments/app-revenue?fromDate=2025-11-01&toDate=2025-11-15
```
- `fromDate`: Ngày bắt đầu (yyyy-MM-dd)
- `toDate`: Ngày kết thúc (yyyy-MM-dd)

### Cách 2: Theo tháng cụ thể
```
GET /api/payments/app-revenue?year=2025&month=11
```
- `year`: Năm (số nguyên)
- `month`: Tháng (1-12)

### Cách 3: Theo năm
```
GET /api/payments/app-revenue?year=2025
```
- `year`: Năm cần xem báo cáo

### Cách 4: Demo với period
```
GET /api/payments/app-revenue-demo?period=month
```
- `period`: `month` (tháng hiện tại) | `quarter` (quý hiện tại) | `year` (năm hiện tại)

**Mặc định:** Nếu không truyền tham số nào, API sẽ lấy dữ liệu tháng hiện tại

---

## 📊 Cấu trúc Response

```json
{
  "success": true,
  "message": "📊 Báo cáo doanh thu app từ 01/11/2025 đến 30/11/2025",
  "data": {
    "overview": {
      "kiGianBaoCao": {
        "tuNgay": "01/11/2025",
        "denNgay": "30/11/2025"
      },
      "tongSoGiaoDich": 4,
      "tongGiaTriGiaoDich": 1147500.00,
      "tyLeHoaHong": "10%",
      "doanhThuApp": 114750.0000,
      "doanhThuAppFormatted": "114.750 VND"
    },
    "theo_LoaiGiaoDich": [
      {
        "loaiGiaoDich": "Thanh toán",
        "soGiaoDich": 1,
        "tongGiaTriGiaoDich": 382500.00,
        "doanhThuApp": 38250.0000
      }
    ],
    "theo_Thang": [
      {
        "year": 2025,
        "month": 11,
        "soGiaoDich": 4,
        "tongGiaTriGiaoDich": 1147500.00,
        "doanhThuApp": 114750.0000
      }
    ],
    "topCoSoDongGop": [
      {
        "idCoSoLuuTru": 1,
        "tenCoSo": "Khách sạn ABC",
        "soGiaoDich": 5,
        "tongGiaTriGiaoDich": 5000000.00,
        "doanhThuAppTuCoSo": 500000.0000,
        "phanTramDongGop": 43.56
      }
    ],
    "thongKeBoSung": {
      "giaoDichTrungBinh": 286875,
      "doanhThuAppTrungBinhMoiGiaoDich": 28688,
      "soCoSoCoGiaoDich": 0
    }
  }
}
```

---

## 💻 Flutter Implementation

### 1. AdminService - API Integration

```dart
// lib/services/admin_service.dart

Future<(bool ok, Map<String, dynamic>? revenue, String? message)> getAppRevenue({
  String? fromDate,
  String? toDate,
  int? year,
  int? month,
}) async {
  try {
    final headers = await _getHeaders();
    
    // Build query parameters
    Map<String, String> queryParams = {};
    if (fromDate != null && toDate != null) {
      queryParams['fromDate'] = fromDate;
      queryParams['toDate'] = toDate;
    } else if (year != null && month != null) {
      queryParams['year'] = year.toString();
      queryParams['month'] = month.toString();
    } else if (year != null) {
      queryParams['year'] = year.toString();
    }
    
    final uri = Uri.parse('$_baseUrl/payments/app-revenue')
        .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
    
    final res = await http.get(uri, headers: headers);
    final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
    
    if (res.statusCode == 200 && body is Map<String, dynamic> && body['success'] == true) {
      final data = body['data'] as Map<String, dynamic>? ?? <String, dynamic>{};
      return (true, data, body['message']?.toString());
    }

    final message = body is Map 
        ? (body['message']?.toString() ?? 'Lấy báo cáo doanh thu thất bại') 
        : 'Lấy báo cáo doanh thu thất bại';
    return (false, null, message);
  } catch (e) {
    return (false, null, e.toString());
  }
}

// API Demo (không cần auth)
Future<(bool ok, Map<String, dynamic>? revenue, String? message)> getAppRevenueDemo({
  String period = 'month'
}) async {
  try {
    final uri = Uri.parse('$_baseUrl/payments/app-revenue-demo')
        .replace(queryParameters: {'period': period});
    
    final res = await http.get(uri);
    final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
    
    if (res.statusCode == 200 && body is Map<String, dynamic> && body['success'] == true) {
      final data = body['data'] as Map<String, dynamic>? ?? <String, dynamic>{};
      return (true, data, body['message']?.toString());
    }

    final message = body is Map 
        ? (body['message']?.toString() ?? 'Lấy báo cáo demo thất bại') 
        : 'Lấy báo cáo demo thất bại';
    return (false, null, message);
  } catch (e) {
    return (false, null, e.toString());
  }
}
```

### 2. Payment Report Screen - UI Implementation

```dart
// lib/screens/Admin/Payments/payment_report_screen.dart

class _PaymentReportScreenState extends State<PaymentReportScreen> {
  final AdminService _adminService = AdminService();
  Map<String, dynamic>? _reportData;
  bool _loading = false;
  String? _error;
  String _selectedPeriod = 'current_month';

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
          } else {
            _error = message ?? 'Lỗi tải báo cáo';
          }
        });
      }
    } catch (e) {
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
        return await _adminService.getAppRevenue(
          year: date.year, 
          month: date.month
        );
      case 'current_year':
        return await _adminService.getAppRevenue(year: date.year);
      case 'all':
      default:
        return await _adminService.getAppRevenue();
    }
  }
}
```

### 3. Hiển thị dữ liệu Overview

```dart
Widget _buildSummarySection() {
  final overview = _reportData?['overview'] as Map<String, dynamic>?;
  final kiGianBaoCao = overview?['kiGianBaoCao'] as Map<String, dynamic>?;
  final thongKeBoSung = _reportData?['thongKeBoSung'] as Map<String, dynamic>?;
  
  final tongSoGiaoDich = (overview?['tongSoGiaoDich'] ?? 0);
  final tongGiaTriGiaoDich = (overview?['tongGiaTriGiaoDich']?.toDouble() ?? 0.0);
  final doanhThuApp = (overview?['doanhThuApp']?.toDouble() ?? 0.0);
  final tyLeHoaHong = overview?['tyLeHoaHong']?.toString() ?? '10%';
  
  return Column(
    children: [
      // Kỳ báo cáo
      if (kiGianBaoCao != null)
        Text('Kỳ: ${kiGianBaoCao['tuNgay']} - ${kiGianBaoCao['denNgay']}'),
      
      // Summary cards
      _SummaryCard(
        title: '💰 Doanh thu App ($tyLeHoaHong)',
        value: '${_formatCurrency(doanhThuApp)} ₫',
        icon: Icons.account_balance_wallet,
        color: Colors.green,
      ),
      
      _SummaryCard(
        title: 'Tổng giao dịch',
        value: tongSoGiaoDich.toString(),
        icon: Icons.receipt_long,
        color: Colors.blue,
      ),
    ],
  );
}
```

### 4. Hiển thị theo loại giao dịch

```dart
Widget _buildTransactionTypeAnalysis() {
  final theoLoaiGiaoDich = _reportData?['theo_LoaiGiaoDich'] as List<dynamic>? ?? [];
  
  return ListView.builder(
    itemCount: theoLoaiGiaoDich.length,
    itemBuilder: (context, index) {
      final item = theoLoaiGiaoDich[index] as Map<String, dynamic>;
      final loaiGiaoDich = item['loaiGiaoDich']?.toString() ?? '';
      final soGiaoDich = item['soGiaoDich'] ?? 0;
      final tongGiaTri = (item['tongGiaTriGiaoDich']?.toDouble() ?? 0.0);
      final doanhThuApp = (item['doanhThuApp']?.toDouble() ?? 0.0);
      
      return ListTile(
        title: Text(loaiGiaoDich),
        subtitle: Text('$soGiaoDich giao dịch'),
        trailing: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('${_formatCurrency(tongGiaTri)} ₫'),
            Text(
              '→ ${_formatCurrency(doanhThuApp)} ₫',
              style: TextStyle(color: Colors.green),
            ),
          ],
        ),
      );
    },
  );
}
```

### 5. Top 10 cơ sở đóng góp

```dart
Widget _buildTopAccommodations() {
  final topCoSo = _reportData?['topCoSoDongGop'] as List<dynamic>? ?? [];
  
  return ListView.builder(
    itemCount: topCoSo.length > 10 ? 10 : topCoSo.length,
    itemBuilder: (context, index) {
      final item = topCoSo[index] as Map<String, dynamic>;
      final tenCoSo = item['tenCoSo']?.toString() ?? 'N/A';
      final soGiaoDich = item['soGiaoDich'] ?? 0;
      final doanhThuApp = (item['doanhThuAppTuCoSo']?.toDouble() ?? 0.0);
      final phanTramDongGop = (item['phanTramDongGop']?.toDouble() ?? 0.0);
      
      return ListTile(
        leading: CircleAvatar(child: Text('${index + 1}')),
        title: Text(tenCoSo),
        subtitle: Text('$soGiaoDich giao dịch'),
        trailing: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${_formatCurrency(doanhThuApp)} ₫',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            Text('${phanTramDongGop.toStringAsFixed(1)}%'),
          ],
        ),
      );
    },
  );
}
```

---

## 🧪 Test trong Flutter

### Test với PowerShell

```powershell
# Test API chính (cần token)
Invoke-RestMethod -Uri "http://localhost:5000/api/payments/app-revenue?year=2025&month=11" `
  -Method GET `
  -Headers @{"Authorization"="Bearer YOUR_TOKEN"} | ConvertTo-Json -Depth 5

# Test API demo
Invoke-RestMethod -Uri "http://localhost:5000/api/payments/app-revenue-demo?period=month" `
  -Method GET | ConvertTo-Json -Depth 5
```

### Debug trong Flutter

```dart
// Thêm debug logging vào AdminService
print('GET Revenue API: $uri');
print('Revenue Response Status: ${res.statusCode}');
print('Revenue Response Body: ${res.body}');
```

---

## 📈 Features Implemented

### ✅ Tổng quan doanh thu
- Kỳ báo cáo (từ ngày - đến ngày)
- Tổng số giao dịch
- Tổng giá trị giao dịch
- Tỷ lệ hoa hồng (10%)
- **Doanh thu App** (highlighted)
- Giao dịch trung bình

### ✅ Phân tích theo loại giao dịch
- Loại giao dịch (Thanh toán, Thanh toán cọc, Thanh toán bổ sung, Hoàn tiền)
- Số lượng giao dịch mỗi loại
- Tổng giá trị
- Doanh thu App từ mỗi loại

### ✅ Phân tích theo tháng
- Hiển thị dạng bảng
- Theo tháng/năm
- Số giao dịch
- Tổng giá trị
- Doanh thu App

### ✅ Top 10 cơ sở đóng góp
- Xếp hạng với medal (🥇🥈🥉)
- Tên cơ sở
- Số giao dịch
- Tổng giá trị giao dịch
- Doanh thu App từ cơ sở
- % đóng góp

### ✅ Bộ lọc thời gian
- Tháng hiện tại
- Năm hiện tại
- Tất cả thời gian
- Dropdown và PopupMenu

---

## 🎨 UI Components

### Summary Cards
- GridView 2 columns
- Icon + Title + Value
- Color-coded (Blue, Purple, Green, Orange)

### Transaction Type Analysis
- Card layout
- List với separator
- 2-column layout (type | values)

### Monthly Analysis
- DataTable với horizontal scroll
- Header row highlighted
- Formatted currency

### Top Accommodations
- Ranked list với medals
- CircleAvatar với số thứ tự
- Color-coded ranks (Gold, Silver, Bronze)

---

## ⚠️ Lưu ý

1. **Authentication:**
   - API chính yêu cầu token Admin
   - Token được lưu trong `flutter_secure_storage`
   - Auto-inject vào headers qua `_getHeaders()`

2. **Error Handling:**
   - Kiểm tra `success: true` trong response
   - Hiển thị error message từ API
   - Loading state với CircularProgressIndicator
   - Retry button khi có lỗi

3. **Performance:**
   - Sử dụng khoảng thời gian hợp lý
   - ListView với `shrinkWrap` và `NeverScrollableScrollPhysics`
   - DataTable với horizontal scroll

4. **Data Formatting:**
   - Currency: Regex format với dấu phẩy
   - Percentage: toStringAsFixed(1)
   - Date: dd/MM/yyyy format

---

## 🚀 File Structure

```
lib/
├── services/
│   └── admin_service.dart          # API integration
├── screens/
│   └── Admin/
│       └── Payments/
│           └── payment_report_screen.dart  # Main UI
└── models/
    └── (no model needed - using Map)
```

---

## 🔧 Dependencies Used

```yaml
dependencies:
  http: ^1.2.2              # HTTP requests
  flutter_secure_storage: ^9.2.2  # Token storage
```

No additional packages needed! ✅

---

## 📊 Sample Output

### Tháng 11/2025:
- ✅ Tổng giao dịch: **4**
- ✅ Tổng giá trị: **1,147,500 VND**
- ✅ Doanh thu app (10%): **114,750 VND**
- ✅ GD trung bình: **286,875 VND**

### Theo loại giao dịch:
1. **Thanh toán**: 382,500 VND → 38,250 VND
2. **Thanh toán cọc**: 114,750 VND → 11,475 VND
3. **Thanh toán bổ sung**: 267,750 VND → 26,775 VND
4. **Hoàn tiền**: 382,500 VND → 38,250 VND

---

## 💡 Tips

1. **Refresh:** Pull-to-refresh để tải lại dữ liệu
2. **Filter:** Dùng PopupMenu để chọn kỳ báo cáo
3. **Scroll:** SingleChildScrollView cho toàn màn hình
4. **Debug:** Xem console log để theo dõi API calls
5. **Demo:** Dùng API demo để test không cần đăng nhập

---

Made with ❤️ for Whale Booking App 🐋
