// ============================================================
// RecycleRequest model — aligned with backend /api/requests shape
// Backend returns flat fields: title, description, estimated_weight,
// estimated_price, final_price, status, category_id, address,
// latitude, longitude, seller_id, buyer_id, created_at, accepted_at,
// completed_at, cancelled_at, commission_amount, expires_at.
// /:id detail also returns photos[] and offers[].
// ============================================================

class RequestOffer {
  final String id;
  final String requestId;
  final String buyerId;
  final String? buyerName;
  final num? buyerRating;
  final num price;
  final String? message;
  final String status; // pending|accepted|rejected
  final String? createdAt;

  RequestOffer({
    required this.id,
    required this.requestId,
    required this.buyerId,
    this.buyerName,
    this.buyerRating,
    required this.price,
    this.message,
    required this.status,
    this.createdAt,
  });

  factory RequestOffer.fromJson(Map<String, dynamic> j) => RequestOffer(
        id: (j['id'] ?? '').toString(),
        requestId: (j['request_id'] ?? '').toString(),
        buyerId: (j['buyer_id'] ?? '').toString(),
        buyerName: j['buyer_name']?.toString(),
        buyerRating: (j['buyer_rating'] is num) ? j['buyer_rating'] as num : null,
        price: (j['price'] ?? 0) as num,
        message: j['message']?.toString(),
        status: (j['status'] ?? 'pending').toString(),
        createdAt: j['created_at']?.toString(),
      );
}

class RecycleRequest {
  final String id;
  final String sellerId;
  final String? buyerId;
  final String? categoryId;
  final String? categoryName;
  final String? categoryIcon;
  final String title;
  final String description;
  final String status; // open|accepted|in_progress|completed|cancelled
  final num? estimatedWeight;
  final num? estimatedPrice;
  final num? finalWeight;
  final num? finalPrice;
  final num? commissionAmount;
  final String? address;
  final double? latitude;
  final double? longitude;
  final double? distanceKm;
  final List<String> photos;
  final List<RequestOffer> offers;
  final String? createdAt;
  final String? acceptedAt;
  final String? completedAt;
  final String? cancelledAt;
  final String? cancelReason;
  final String? expiresAt;

  RecycleRequest({
    required this.id,
    required this.sellerId,
    this.buyerId,
    this.categoryId,
    this.categoryName,
    this.categoryIcon,
    required this.title,
    required this.description,
    required this.status,
    this.estimatedWeight,
    this.estimatedPrice,
    this.finalWeight,
    this.finalPrice,
    this.commissionAmount,
    this.address,
    this.latitude,
    this.longitude,
    this.distanceKm,
    this.photos = const [],
    this.offers = const [],
    this.createdAt,
    this.acceptedAt,
    this.completedAt,
    this.cancelledAt,
    this.cancelReason,
    this.expiresAt,
  });

  factory RecycleRequest.fromJson(Map<String, dynamic> j, {
    List<dynamic>? photos,
    List<dynamic>? offers,
  }) {
    final rawPhotos = photos ?? (j['photos'] as List?) ?? const [];
    final rawOffers = offers ?? (j['offers'] as List?) ?? const [];

    double? _d(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString());
    }

    return RecycleRequest(
      id: (j['id'] ?? '').toString(),
      sellerId: (j['seller_id'] ?? '').toString(),
      buyerId: j['buyer_id']?.toString(),
      categoryId: j['category_id']?.toString(),
      categoryName: j['category_name']?.toString(),
      categoryIcon: j['category_icon']?.toString(),
      title: (j['title'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      status: (j['status'] ?? 'open').toString(),
      estimatedWeight: (j['estimated_weight'] is num) ? j['estimated_weight'] as num : null,
      estimatedPrice: (j['estimated_price'] is num) ? j['estimated_price'] as num : null,
      finalWeight: (j['final_weight'] is num) ? j['final_weight'] as num : null,
      finalPrice: (j['final_price'] is num) ? j['final_price'] as num : null,
      commissionAmount: (j['commission_amount'] is num) ? j['commission_amount'] as num : null,
      address: j['address']?.toString(),
      latitude: _d(j['latitude']),
      longitude: _d(j['longitude']),
      distanceKm: _d(j['distance_km']),
      photos: rawPhotos.map((e) {
        if (e is String) return e;
        if (e is Map && e['url'] != null) return e['url'].toString();
        return e.toString();
      }).toList(),
      offers: rawOffers
          .map((e) => RequestOffer.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      createdAt: j['created_at']?.toString(),
      acceptedAt: j['accepted_at']?.toString(),
      completedAt: j['completed_at']?.toString(),
      cancelledAt: j['cancelled_at']?.toString(),
      cancelReason: j['cancel_reason']?.toString(),
      expiresAt: j['expires_at']?.toString(),
    );
  }

  bool get isOpen => status == 'open';
  bool get isAccepted => status == 'accepted';
  bool get isInProgress => status == 'in_progress';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';

  String get statusLabel {
    switch (status) {
      case 'open':
        return 'باز';
      case 'accepted':
        return 'پذیرفته‌شده';
      case 'in_progress':
        return 'در حال انجام';
      case 'completed':
        return 'تکمیل‌شده';
      case 'cancelled':
        return 'لغو شده';
      default:
        return status;
    }
  }
}
