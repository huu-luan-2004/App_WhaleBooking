import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import '../../../services/auth_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String? _email;
  String? _avatarUrl;

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final (ok, profile, message) = await AuthService().getUserProfile();
    final user = FirebaseAuth.instance.currentUser;

    if (!mounted) return;
    if (!ok && message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }

  final p = profile;
    _nameCtrl.text = p?.name ?? (user?.displayName ?? '');
    _phoneCtrl.text = p?.phone ?? (user?.phoneNumber ?? '');
    _email = p?.email ?? user?.email;
  _avatarUrl = p?.avatarUrl;

    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();

    final (ok, message) = await AuthService().updateUserProfile(hoTen: name, soDienThoai: phone);

    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cập nhật hồ sơ thành công')));
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message ?? 'Cập nhật thất bại')));
    }
  }

  Future<void> _pickAndUploadAvatar() async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(source: ImageSource.gallery, maxWidth: 2048, imageQuality: 90);
    if (xfile == null) return;
    setState(() => _saving = true);
    final bytes = await xfile.readAsBytes();
    final (ok, avatarUrl, message) = await AuthService().uploadAvatarBytes(bytes, xfile.name, contentType: _inferContentType(xfile.name));
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      final bust = DateTime.now().millisecondsSinceEpoch;
      final nextUrl = (avatarUrl ?? _avatarUrl) ?? '';
      // Add cache-busting query so latest image loads immediately
      final withBust = nextUrl.isEmpty ? nextUrl : (nextUrl.contains('?') ? '$nextUrl&v=$bust' : '$nextUrl?v=$bust');
      setState(() => _avatarUrl = withBust);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cập nhật ảnh đại diện thành công')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message ?? 'Tải ảnh thất bại')));
    }
  }

  Future<void> _deleteAvatar() async {
    setState(() => _saving = true);
    final (ok, message) = await AuthService().deleteAvatar();
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      setState(() => _avatarUrl = null);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã xóa ảnh đại diện')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message ?? 'Xóa ảnh thất bại')));
    }
  }

  String _inferContentType(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    return 'application/octet-stream';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chỉnh sửa hồ sơ'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 40,
                            backgroundImage: (_avatarUrl != null && _avatarUrl!.isNotEmpty)
                                ? NetworkImage(_avatarUrl!)
                                : null,
                            child: (_avatarUrl == null || _avatarUrl!.isEmpty)
                                ? const Icon(Icons.person_outline, size: 40)
                                : null,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Material(
                              color: Theme.of(context).colorScheme.primary,
                              shape: const CircleBorder(),
                              child: IconButton(
                                onPressed: _saving ? null : _pickAndUploadAvatar,
                                icon: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                                constraints: const BoxConstraints.tightFor(width: 36, height: 36),
                                padding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Đổi ảnh đại diện',
                              ),
                            ),
                          )
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_avatarUrl != null && _avatarUrl!.isNotEmpty)
                      Align(
                        alignment: Alignment.center,
                        child: TextButton.icon(
                          onPressed: _saving ? null : _deleteAvatar,
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Xóa ảnh đại diện'),
                        ),
                      ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Họ và tên',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Vui lòng nhập họ tên';
                        if (v.trim().length < 2) return 'Họ tên quá ngắn';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Số điện thoại',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      keyboardType: TextInputType.phone,
                      validator: (v) {
                        final s = v?.trim() ?? '';
                        if (s.isEmpty) return 'Vui lòng nhập số điện thoại';
                        if (s.length < 9) return 'Số điện thoại không hợp lệ';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: _email ?? '',
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.save_outlined),
                        label: const Text('Lưu thay đổi'),
                      ),
                    )
                  ],
                ),
              ),
            ),
    );
  }
}
