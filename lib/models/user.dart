// ============================================================
// User model
// ============================================================
class User {
  final String id;
  final String phone;
  final String name;
  final String role; // seller | buyer | driver
  final String? avatarUrl;
  final String? nationalId;
  final String? email;
  final String? address;
  final String? city;
  final String? province;
  final double? latitude;
  final double? longitude;
  final num ratingAvg;
  final int ratingCount;
  final int completedOrders;
  final int cancelledOrders;
  final num walletBalance;
  final bool isActive;
  final bool isVerified;
  final String? createdAt;
  final String? lastLoginAt;

  User({
    required this.id,
    required this.phone,
    required this.name,
    required this.role,
    this.avatarUrl,
    this.nationalId,
    this.email,
    this.address,
    this.city,
    this.province,
    this.latitude,
    this.longitude,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.completedOrders = 0,
    this.cancelledOrders = 0,
    this.walletBalance = 0,
    this.isActive = true,
    this.isVerified = true,
    this.createdAt,
    this.lastLoginAt,
  });

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: (j['id'] ?? '').toString(),
        phone: (j['phone'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        role: (j['role'] ?? 'seller').toString(),
        avatarUrl: j['avatar_url']?.toString(),
        nationalId: j['national_id']?.toString(),
        email: j['email']?.toString(),
        address: j['address']?.toString(),
        city: j['city']?.toString(),
        province: j['province']?.toString(),
        latitude: (j['latitude'] is num) ? (j['latitude'] as num).toDouble() : null,
        longitude: (j['longitude'] is num) ? (j['longitude'] as num).toDouble() : null,
        ratingAvg: (j['rating_avg'] ?? 0) as num,
        ratingCount: (j['rating_count'] ?? 0) as int,
        completedOrders: (j['completed_orders'] ?? 0) as int,
        cancelledOrders: (j['cancelled_orders'] ?? 0) as int,
        walletBalance: (j['wallet_balance'] ?? 0) as num,
        isActive: (j['is_active'] ?? 1) == 1 || j['is_active'] == true,
        isVerified: (j['is_verified'] ?? 1) == 1 || j['is_verified'] == true,
        createdAt: j['created_at']?.toString(),
        lastLoginAt: j['last_login_at']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'phone': phone,
        'name': name,
        'role': role,
        'avatar_url': avatarUrl,
        'national_id': nationalId,
        'email': email,
        'address': address,
        'city': city,
        'province': province,
        'latitude': latitude,
        'longitude': longitude,
        'rating_avg': ratingAvg,
        'rating_count': ratingCount,
        'completed_orders': completedOrders,
        'cancelled_orders': cancelledOrders,
        'wallet_balance': walletBalance,
        'is_active': isActive,
        'is_verified': isVerified,
        'created_at': createdAt,
        'last_login_at': lastLoginAt,
      };
}
