// ============================================================
// RecycleRequest model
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
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is RequestOffer &&
            runtimeType == other.runtimeType &&
            id == other.id;
  }

  @override
  int get hashCode => Object.hash(id, createdAt);
}

class RecycleRequestItem {
  final String categoryId;
  final String categoryName;
  final String categoryIcon;
  final num quantity;
  final num unitWeight;
  final num unitPrice;
  final num total;
  RecycleRequestItem({
    required this.categoryId,
    required this.categoryName,
    required this.categoryIcon,
    required this.quantity,
    required this.unitWeight,
    required this.unitPrice,
    required this.total,
  });
  factory RecycleRequestItem.fromJson(Map<String, dynamic> j) =>
      RecycleRequestItem(
        categoryId: (j['category_id'] ?? '').toString(),
        categoryName: (j['name'] ?? '').toString(),
        categoryIcon: j["icon"] ?? '',
        quantity: (j['quantity'] ?? 0) as num,
        unitWeight: double.tryParse(j['unit_weight'] ?? "0") ?? 0 as num,
        unitPrice: double.tryParse(j['unit_price'] ?? "0") ?? 0 as num,
        total: (j['total'] ?? 0) as num,
      );
  Map<String, dynamic> toJson() => {
    'category_id': categoryId,
    'category_name': categoryName,
    'quantity': quantity,
    'unit_price': unitPrice,
    'total': total,
  };
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is RecycleRequestItem &&
            runtimeType == other.runtimeType &&
            categoryName == other.categoryName;
  }

  @override
  int get hashCode => Object.hash(categoryName, categoryId);
}

class RecycleRequest {
  final String id;
  final String userId;
  final String? sellerId;
  final String? buyerId;
  final String status; // pending|accepted|in_progress|completed|cancelled
  final num? estimatedWeight;
  final num? estimatedPrice;
  final num? finalWeight;
  final num? finalPrice;
  final num? commissionAmount;
  final String? title;
  final String? note;
  final double? latitude;
  final double? longitude;
  final String? address;
  final num totalAmount;
  final num commission;
  final num netAmount;
  final Set<RecycleRequestItem> items;
  final Set<RequestOffer> offers;
  final List<String> photos;
  final String? scheduledAt;
  final String? createdAt;
  final String? completedAt;

  RecycleRequest({
    required this.id,
    required this.title,
    required this.userId,
    this.sellerId,
    this.buyerId,
    required this.status,
    this.estimatedWeight,
    this.estimatedPrice,
    this.finalWeight,
    this.finalPrice,
    this.commissionAmount,
    this.note,
    this.latitude,
    this.longitude,
    this.address,
    required this.totalAmount,
    required this.commission,
    required this.netAmount,
    required this.items,
    required this.offers,
    required this.photos,
    this.scheduledAt,
    this.createdAt,
    this.completedAt,
  });

  factory RecycleRequest.fromJson(Map<String, dynamic> j) {
    final rawPhotos = (j['photos'] as List?) ?? const [];
    return RecycleRequest(
      id: (j['id'] ?? '').toString(),
      title: (j["title"] ?? '').toString(),
      userId: (j['user_id'] ?? '').toString(),
      sellerId: j['seller_id']?.toString(),
      buyerId: j['buyer_id']?.toString(),
      status: (j['status'] ?? 'pending').toString(),
      estimatedWeight: (j['estimated_weight'] is num)
          ? j['estimated_weight'] as num
          : null,
      estimatedPrice: (j['estimated_price'] is num)
          ? j['estimated_price'] as num
          : null,
      finalWeight: (j['final_weight'] is num) ? j['final_weight'] as num : null,
      finalPrice: (j['final_price'] is num) ? j['final_price'] as num : null,
      note: j['note']?.toString(),
      latitude: (j['latitude'] is num)
          ? (j['latitude'] as num).toDouble()
          : null,
      longitude: (j['longitude'] is num)
          ? (j['longitude'] as num).toDouble()
          : null,
      commissionAmount: (j['commission_amount'] is num)
          ? j['commission_amount'] as num
          : null,
      address: j['address']?.toString(),
      totalAmount: (j['total_amount'] ?? j["estimated_price"] ?? 0) as num,
      commission: (j['commission'] ?? 0) as num,
      netAmount: (j['net_amount'] ?? 0) as num,
      items: {},
      offers: {},
      photos: rawPhotos.map((e) => e.toString()).toList(),
      scheduledAt: j['scheduled_at']?.toString(),
      createdAt: j['created_at']?.toString(),
      completedAt: j['completed_at']?.toString(),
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
