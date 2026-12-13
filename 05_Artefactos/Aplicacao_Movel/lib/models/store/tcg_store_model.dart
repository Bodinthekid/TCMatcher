class TcgStoreModel {
  final String id;
  final String name;
  final double lat;
  final double lon;
  final String address;
  final bool isVerified;
  final String? phone;
  final String? openingHours;

  /// Conta da loja na app (null = loja só do Google Maps).
  final int? storeUserId;

  TcgStoreModel({
    required this.id,
    required this.name,
    required this.lat,
    required this.lon,
    required this.address,
    required this.isVerified,
    this.phone,
    this.openingHours,
    this.storeUserId,
  });

  factory TcgStoreModel.fromJson(Map<String, dynamic> json) {
    final rawLat = json['lat'];
    final rawLon = json['lon'];
    return TcgStoreModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Loja de TCG').toString(),
      lat: rawLat is num
          ? rawLat.toDouble()
          : double.tryParse(rawLat?.toString() ?? '') ?? 0.0,
      lon: rawLon is num
          ? rawLon.toDouble()
          : double.tryParse(rawLon?.toString() ?? '') ?? 0.0,
      address: (json['address'] ?? 'Morada não especificada').toString(),
      isVerified: json['is_verified'] == 1 || json['is_verified'] == true,
      phone: json['phone']?.toString(),
      openingHours: json['opening_hours']?.toString(),
      storeUserId: (json['store_user_id'] as num?)?.toInt(),
    );
  }
}
