import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:hotel_booking_app/services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _emailCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailFocus = FocusNode();
  final _pwFocus = FocusNode();
  final _nameFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _auth = AuthService();
  bool _loading = false;
  String? _error;
  bool _pwVisible = false;

  // Chuẩn hóa SĐT VN: bỏ ký tự thừa, đổi +84/84 -> 0
  String _normalizeVnPhone(String input) {
    var p = input.replaceAll(RegExp(r'[^0-9+]'), '');
    if (p.startsWith('+84')) p = '0${p.substring(3)}';
    if (p.startsWith('84')) p = '0${p.substring(2)}';
    return p;
  }

  // Kiểm tra SĐT VN: 0[3|5|7|8|9] + 8 số (tổng 10 số)
  bool _isValidVnPhone(String normalized) {
    final re = RegExp(r'^0(3|5|7|8|9)\d{8}$');
    return re.hasMatch(normalized);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _pwCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailFocus.dispose();
    _pwFocus.dispose();
    _nameFocus.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    // Validation bắt buộc: email, mật khẩu, họ tên, số điện thoại
    final email = _emailCtrl.text.trim();
    final pw = _pwCtrl.text;
    final name = _nameCtrl.text.trim();
    var phone = _phoneCtrl.text.trim();

    if (email.isEmpty) {
      setState(() {
        _error = 'Vui lòng nhập email';
        _loading = false;
      });
      _emailFocus.requestFocus();
      return;
    }
    if (pw.isEmpty) {
      setState(() {
        _error = 'Vui lòng nhập mật khẩu';
        _loading = false;
      });
      _pwFocus.requestFocus();
      return;
    }
    if (name.isEmpty) {
      setState(() {
        _error = 'Vui lòng nhập họ tên';
        _loading = false;
      });
      _nameFocus.requestFocus();
      return;
    }
    if (phone.isEmpty) {
      setState(() {
        _error = 'Vui lòng nhập số điện thoại';
        _loading = false;
      });
      _phoneFocus.requestFocus();
      return;
    }

    // Chuẩn hóa và kiểm tra theo định dạng VN
    phone = _normalizeVnPhone(phone);
    if (!_isValidVnPhone(phone)) {
      setState(() {
        _error = 'Số điện thoại không hợp lệ (VN)';
        _loading = false;
      });
      _phoneFocus.requestFocus();
      return;
    }

    final (ok, role, message) = await _auth.registerWithEmail(
      email,
      pw,
      hoTen: name,
      soDienThoai: phone,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pushReplacementNamed(_auth.routeByRole(role));
    } else {
      setState(() {
        _error = message;
      });
    }
    setState(() {
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đăng ký')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _emailCtrl,
              focusNode: _emailFocus,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Email'),
              onSubmitted: (_) => _pwFocus.requestFocus(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pwCtrl,
              focusNode: _pwFocus,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Mật khẩu',
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _pwVisible = !_pwVisible),
                  icon: Icon(_pwVisible ? Icons.visibility_off : Icons.visibility),
                ),
              ),
              obscureText: !_pwVisible,
              onSubmitted: (_) => _nameFocus.requestFocus(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              focusNode: _nameFocus,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Họ tên'),
              onSubmitted: (_) => _phoneFocus.requestFocus(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneCtrl,
              focusNode: _phoneFocus,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: 'Số điện thoại'),
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
              ],
              onSubmitted: (_) => _register(),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _loading ? null : _register,
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Đăng ký'),
            ),
            TextButton(
              onPressed:
                  _loading ? null : () => Navigator.of(context).pushReplacementNamed('/login'),
              child: const Text('Đã có tài khoản? Đăng nhập'),
            )
          ],
        ),
      ),
    );
  }
}
