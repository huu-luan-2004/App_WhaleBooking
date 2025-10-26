class UserProfile {
  final int? id;
  final String name;
  final String? email;
  final String? phone;
  final String? avatarUrl;

  const UserProfile({
    this.id,
    required this.name,
    this.email,
    this.phone,
    this.avatarUrl,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    String pickString(List<String> keys) {
      for (final k in keys) {
        final v = json[k];
        if (v != null) return v.toString();
      }
      return '';
    }

    int? pickInt(List<String> keys) {
      for (final k in keys) {
        final v = json[k];
        if (v is int) return v;
        if (v is String) {
          final p = int.tryParse(v);
          if (p != null) return p;
        }
      }
      return null;
    }

    return UserProfile(
      id: pickInt(['Id', 'id', 'userId', 'UserId']),
      name: pickString(['hoTen', 'HoTen', 'ten', 'Ten', 'name', 'fullName']).trim().isEmpty
          ? 'Khách hàng'
          : pickString(['hoTen', 'HoTen', 'ten', 'Ten', 'name', 'fullName']).trim(),
      email: pickString(['email', 'Email']).trim().isEmpty ? null : pickString(['email', 'Email']).trim(),
      phone: pickString(['soDienThoai', 'SoDienThoai', 'phone', 'Phone']).trim().isEmpty
          ? null
          : pickString(['soDienThoai', 'SoDienThoai', 'phone', 'Phone']).trim(),
      // Prefer absolute URL if provided by API, then avatarUrl, then anhDaiDien
      avatarUrl: pickString(['absoluteUrl', 'avatarUrl', 'anhDaiDien', 'AnhDaiDien', 'avatar', 'Avatar', 'photoUrl']).trim().isEmpty
          ? null
          : pickString(['absoluteUrl', 'avatarUrl', 'anhDaiDien', 'AnhDaiDien', 'avatar', 'Avatar', 'photoUrl']).trim(),
    );
  }
}
