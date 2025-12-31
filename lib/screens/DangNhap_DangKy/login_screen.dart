import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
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
  bool _loadingGoogle = false;
  String? _error;
  bool _pwVisible = false;

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final (ok, role, message) = await _auth.loginWithEmail(_emailCtrl.text.trim(), _pwCtrl.text);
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

  Future<void> _loginWithGoogle() async {
    setState(() {
      _loadingGoogle = true;
      _error = null;
    });
    final (ok, role, message) = await _auth.loginWithGoogle();
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pushReplacementNamed(_auth.routeByRole(role));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message ?? 'Đăng nhập Google thất bại')),
      );
    }
    setState(() {
      _loadingGoogle = false;
    });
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
    final brandGold = const Color(0xFFD4AF37);
    final brandNavy = const Color(0xFF0F1A27);
    return Scaffold(
      body: SafeArea(
        child: Container(
        // Make background exactly match logo background color (brandNavy)
        color: brandNavy,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Logo & Tagline
                  Column(
                    children: [
                      Image.asset(
                        'assets/branding/whale_logo.png',
                        height: 160,
                        fit: BoxFit.contain,
                        errorBuilder: (c, e, s) => Icon(Icons.bubble_chart, size: 100, color: brandGold.withOpacity(0.9)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Đặt phòng thông minh • Trải nghiệm sang trọng',
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(color: Colors.white70, fontWeight: FontWeight.w500),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          // Removed white border to avoid standout outline
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                        child: Column(
                          children: [
                            TextField(
                              controller: _emailCtrl,
                              focusNode: _emailFocus,
                              textInputAction: TextInputAction.next,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                labelText: 'Email',
                                labelStyle: const TextStyle(color: Colors.white70),
                                filled: false,
                                fillColor: Colors.transparent,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.transparent),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.transparent),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: brandGold, width: 1.5),
                                ),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              ),
                              onSubmitted: (_) => _pwFocus.requestFocus(),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _pwCtrl,
                              focusNode: _pwFocus,
                              textInputAction: TextInputAction.done,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                labelText: 'Mật khẩu',
                                labelStyle: const TextStyle(color: Colors.white70),
                                filled: false,
                                fillColor: Colors.transparent,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.transparent),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.transparent),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: brandGold, width: 1.5),
                                ),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() => _pwVisible = !_pwVisible),
                                  icon: Icon(_pwVisible ? Icons.visibility_off : Icons.visibility, color: Colors.white70),
                                ),
                              ),
                              obscureText: !_pwVisible,
                              onSubmitted: (_) => _login(),
                            ),
                            const SizedBox(height: 16),
                            if (_error != null)
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(.12),
                                  border: Border.all(color: Colors.red.withOpacity(.35)),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(_error!, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600)),
                              ),
                            ElevatedButton(
                              onPressed: _loading ? null : _login,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: brandGold,
                                foregroundColor: brandNavy,
                                shape: const StadiumBorder(),
                                minimumSize: const Size.fromHeight(48),
                                elevation: 2,
                              ),
                              child: _loading
                                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Text('Đăng nhập', style: TextStyle(fontWeight: FontWeight.w700)),
                            ),
                            TextButton(
                              onPressed: _loading ? null : () => Navigator.of(context).pushReplacementNamed('/register'),
                              child: const Text('Chưa có tài khoản? Đăng ký', style: TextStyle(color: Colors.white)),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: const [
                                Expanded(child: Divider(color: Colors.white24)),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 10),
                                  child: Text('hoặc', style: TextStyle(color: Colors.white70)),
                                ),
                                Expanded(child: Divider(color: Colors.white24)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _loadingGoogle ? null : _loginWithGoogle,
                              icon: const FaIcon(FontAwesomeIcons.google, color: Color(0xFF4285F4)),
                              label: _loadingGoogle
                                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Text('Đăng nhập bằng Google'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                backgroundColor: Colors.transparent,
                                side: const BorderSide(color: Colors.transparent),
                                minimumSize: const Size.fromHeight(46),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: _loadingGoogle
                                  ? null
                                  : () {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Đăng nhập bằng Facebook đang phát triển')),
                                      );
                                    },
                              icon: const FaIcon(FontAwesomeIcons.facebook, color: Color(0xFF1877F2)),
                              label: const Text('Đăng nhập bằng Facebook'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                backgroundColor: Colors.transparent,
                                side: const BorderSide(color: Colors.transparent),
                                minimumSize: const Size.fromHeight(46),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      )),
    );
  }
}
