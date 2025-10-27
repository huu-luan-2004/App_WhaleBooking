class RoomItem {
  final int id;
  final String name;
  final String? description;
  final String? imageUrl;
  final num? price;
  final num? originalPrice;
  final bool hasPromotion;
  final int? accommodationId; // ID cơ sở lưu trú

  const RoomItem({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    this.price,
    this.originalPrice,
    this.hasPromotion = false,
    this.accommodationId,
  });

  factory RoomItem.fromJson(Map<String, dynamic> json) {
    T? pick<T>(List<String> keys) {
      for (final k in keys) {
        final v = json[k];
        if (v is T) return v;
        if (T == String && v != null) return v.toString() as T;
      }
      return null;
    }

    num? pickNum(List<String> keys) {
      for (final k in keys) {
        final v = json[k];
        if (v is num) return v;
        if (v is String) {
          final n = num.tryParse(v);
          if (n != null) return n;
        }
      }
      return null;
    }

    final id = pick<int>(['Id', 'id']) ?? int.tryParse((pick<String>(['Id', 'id']) ?? '')) ?? 0;
    final name = pick<String>(['TenPhong', 'tenPhong', 'name', 'ten']) ?? 'Phòng';
  // Prefer absolute image URL if available
  final image = pick<String>(['absoluteUrl', 'AbsoluteUrl', 'ImageUrl', 'imageUrl', 'Anh', 'anh']);
    final desc = pick<String>(['MoTa', 'moTa', 'description']);
    final price = pickNum(['Gia', 'gia', 'GiaPhong', 'giaPhong']);
    final original = pickNum(['GiaGoc', 'giaGoc']);
    final hasPromo = (json['CoKhuyenMai'] ?? json['coKhuyenMai'] ?? false) == true;
    final accId = pick<int>(['IdCoSo', 'idCoSo', 'CoSoId', 'coSoId', 'accommodationId', 'IdCoSoLuuTru']);

    return RoomItem(
      id: id,
      name: name,
      description: desc,
      imageUrl: image,
      price: price,
      originalPrice: original,
      hasPromotion: hasPromo,
      accommodationId: accId,
    );
  }
}
