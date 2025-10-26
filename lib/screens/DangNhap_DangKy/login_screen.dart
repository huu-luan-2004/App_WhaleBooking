import 'package:flutter/material.dart';

import 'package:hotel_booking_app/services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  final _emailFocus = FocusNode();
  final _pwFocus = FocusNode();
  final _auth = AuthService();
  bool _loading = false;
  String? _error;
  bool _pwVisible = false;

  Future<void> _login() async {
    setState(() { _loading = true; _error = null; });
    final (ok, role, message) = await _auth.loginWithEmail(_emailCtrl.text.trim(), _pwCtrl.text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pushReplacementNamed(_auth.routeByRole(role));
    } else {
      setState(() { _error = message; });
    }
    setState(() { _loading = false; });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _pwCtrl.dispose();
    _emailFocus.dispose();
    _pwFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đăng nhập')),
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
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'Mật khẩu',
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _pwVisible = !_pwVisible),
                  icon: Icon(_pwVisible ? Icons.visibility_off : Icons.visibility),
                ),
              ),
              obscureText: !_pwVisible,
              onSubmitted: (_) => _login(),
            ),
            const SizedBox(height: 16),
            if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _loading ? null : _login,
              child: _loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Đăng nhập'),
            ),
            TextButton(
              onPressed: _loading ? null : () => Navigator.of(context).pushReplacementNamed('/register'),
              child: const Text('Chưa có tài khoản? Đăng ký'),
            ),
          ],
        ),
      ),
    );
  }
}
