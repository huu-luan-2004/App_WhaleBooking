import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../../../services/payment_service.dart';

class PaymentWebViewScreen extends StatefulWidget {
  final String url;
  const PaymentWebViewScreen({super.key, required this.url});

  @override
  State<PaymentWebViewScreen> createState() => _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState extends State<PaymentWebViewScreen> {
  late final WebViewController _controller;
  double _progress = 0;
  final _service = PaymentService();
  bool _confirming = false;
  bool _confirmed = false;
  String? _statusText;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) => setState(() => _progress = p / 100.0),
          onUrlChange: (change) {
            final url = change.url ?? '';
            if (url.contains('vnp_') && url.contains('vnp_SecureHash')) {
              _handleVnPayCallback(url);
            }
            if (url.contains('/api/payments/vnpay-return')) {
              // Không mở trang return nữa; tự xác nhận và ở lại WebView
              _handleVnPayCallback(url);
            }
          },
          onNavigationRequest: (req) {
            // Khi VNPAY redirect về API /api/payments/vnpay-return → đóng webview
            if (req.url.contains('/api/payments/vnpay-return')) {
              // Không điều hướng và không mở bên ngoài; chỉ xác nhận backend
              _handleVnPayCallback(req.url);
              return NavigationDecision.prevent;
            }
            // Trường hợp điện thoại thật: đọc URL có vnp_* và forward tới vnpay-confirm (không đóng WebView)
            if (req.url.contains('vnp_') && req.url.contains('vnp_SecureHash')) {
              _handleVnPayCallback(req.url);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));

    // Android: cho phép mixed content để nhận redirect http://10.0.2.2:5000 từ trang https của VNPAY
    // Android: cố gắng bật debugging; mixed-content có thể không có trong phiên bản plugin hiện tại
    final platformCtrl = _controller.platform;
    if (platformCtrl is AndroidWebViewController) {
      AndroidWebViewController.enableDebugging(true);
      // If your version exposes setMixedContentMode, prefer allowing it.
      // This code path is guarded by analyzer; if unavailable, it's ignored.
      try {
        // ignore: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
        // platformCtrl.setMixedContentMode(AndroidMixedContentMode.alwaysAllow);
      } catch (_) {}
    }
  }

  Future<void> _handleVnPayCallback(String url) async {
    if (_confirming) return;
    setState(() {
      _confirming = true;
      _statusText = 'Đang xác nhận thanh toán...';
    });
    final (ok, data, msg) = await _service.vnpayConfirmFromRawUrl(url);
    if (!mounted) return;
    setState(() {
      _confirming = false;
      _confirmed = ok;
      _statusText = ok ? 'Đã xác nhận thanh toán thành công.' : (msg ?? 'Xác nhận thanh toán thất bại');
    });
    if (ok) {
      // Nếu server trả về id đặt phòng, chuyển cho caller
      final id = _extractBookingId(data);
      if (id != null) {
        Navigator.of(context).pop(id);
      } else {
        Navigator.of(context).pop(true);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_statusText!)));
    }
  }

  int? _extractBookingId(Map<String, dynamic>? data) {
    if (data == null) return null;
    final id = data['idDatPhong'] ?? data['bookingId'] ?? data['id'] ?? data['maDatPhong'];
    if (id is int) return id;
    return int.tryParse(id?.toString() ?? '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cổng thanh toán'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: _progress < 1
              ? LinearProgressIndicator(value: _progress)
              : const SizedBox.shrink(),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_confirming || _confirmed || (_statusText != null && _statusText!.isNotEmpty))
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          if (_confirming) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                          if (_confirming) const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _statusText ?? '',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                      if (_confirmed) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 44,
                          child: FilledButton(
                            onPressed: () => Navigator.of(context).pop(true),
                            child: const Text('Hoàn tất thanh toán'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
