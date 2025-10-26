class Accommodation {
  final int id;
  final String name;
  final String? description;
  final String? imageUrl;
  final String? city;

  const Accommodation({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    this.city,
  });

  factory Accommodation.fromJson(Map<String, dynamic> json) {
    T? pick<T>(List<String> keys) {
      for (final k in keys) {
        final v = json[k];
        if (v is T) return v;
        if (T == String && v != null) return v.toString() as T;
      }
      return null;
    }

    final id = pick<int>(['Id', 'id']) ?? int.tryParse((pick<String>(['Id', 'id']) ?? '')) ?? 0;
    final name = pick<String>(['tenCoSo', 'TenCoSo', 'name', 'ten']) ?? 'Cơ sở lưu trú';
  // Prefer absolute URLs if backend includes them
  final image = pick<String>(['absoluteUrl', 'AbsoluteUrl', 'imageUrl', 'ImageUrl', 'anhUrl', 'AnhUrl', 'Anh', 'anh']);
    final desc = pick<String>(['moTa', 'MoTa', 'description']);
    final city = pick<String>(['ThanhPho', 'thanhPho', 'city']);

    return Accommodation(
      id: id,
      name: name,
      description: desc,
      imageUrl: image,
      city: city,
    );
  }
}
