// ============================================================
// RecycleRequest model
// ============================================================

import 'dart:collection';

class RequestOffer {
  final String id;
  final String requestId;
  final String buyerId;
  final String? buyerName;
  final num? buyerRating;
  final num? buyerRatingCount;
  final num price;
  final num weight;
  String? message;
  final String status; // pending|accepted|rejected
  final String? createdAt;

  RequestOffer({
    required this.id,
    required this.requestId,
    required this.buyerId,
    this.buyerName,
    this.buyerRating,
    this.buyerRatingCount = 0,
    required this.price,
    required this.weight,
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
    buyerRatingCount: (j['buyer_rating_count'] is num)
        ? j['buyer_rating'] as num
        : null,
    price: (j['price'] ?? 0) as num,
    weight: (j['weight'] ?? 0) as num,
    message: j['last_message']?.toString(),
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
  final String subCategoryId;
  final String categoryName;
  final String subCategoryName;
  final String categoryIcon;
  final num quantity;
  final num unitPrice;
  final num total;
  num unitWeight;

  RecycleRequestItem({
    required this.categoryId,
    required this.subCategoryId,
    required this.categoryName,
    required this.subCategoryName,
    required this.categoryIcon,
    required this.quantity,
    required this.unitWeight,
    required this.unitPrice,
    required this.total,
  });
  factory RecycleRequestItem.fromJson(Map<String, dynamic> j) =>
      RecycleRequestItem(
        categoryId: (j['category_id'] ?? '').toString(),
        subCategoryId: (j['sub_category_id'] ?? '').toString(),
        categoryName: (j['name'] ?? '').toString(),
        subCategoryName: (j['sub_category_name'] ?? '').toString(),
        categoryIcon: j["icon"] ?? '',
        quantity: (j['quantity'] ?? 0) as num,
        unitWeight: double.tryParse(j['unit_weight'] ?? "0") ?? 0 as num,
        unitPrice: double.tryParse(j['unit_price'] ?? "0") ?? 0 as num,
        total: (j['total'] ?? 0) as num,
      );
  Map<String, dynamic> toJson() => {
    'category_id': categoryId,
    "sub_category_id": subCategoryId,
    'category_name': categoryName,
    'subcategory_name': subCategoryName,
    'quantity': quantity,
    'unit_weight': unitWeight,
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
  final String? sellerName;
  final String? buyerId;
  final String? buyerName;
  final String status; // pending|accepted|in_progress|completed|cancelled
  num? estimatedWeight;
  final num? estimatedPrice;
  final num? finalPrice;
  final num? commissionAmount;
  final String? title;
  final String? note;
  final LinkedHashSet<double?> latitude;
  final LinkedHashSet<double?> longitude;
  final num totalAmount;
  final num commission;
  final num netAmount;
  final Set<RecycleRequestItem> items;
  final Set<RequestOffer> offers;
  final List<String> photos;
  final String? scheduledAt;
  final String? createdAt;
  final String? completedAt;

  final num? finalWeight;
  Set<String> address;
  var sellerRated;
  var buyerRated;

  RecycleRequest({
    required this.id,
    required this.title,
    required this.userId,
    this.sellerId,
    this.sellerName,
    this.buyerId,
    this.buyerName,
    required this.status,
    this.estimatedWeight,
    this.estimatedPrice,
    this.finalWeight,
    this.finalPrice,
    this.commissionAmount,
    this.note,
    required this.latitude,
    required this.longitude,
    required this.address,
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
      sellerName: j['seller_name']?.toString(),
      buyerId: j['buyer_id']?.toString(),
      buyerName: j['buyer_name']?.toString(),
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
      latitude:
          <double>{(j['latitude'] as num?)?.toDouble() ?? 35.6997}
              as LinkedHashSet<double>,
      longitude:
          <double>{(j['longitude'] as num?)?.toDouble() ?? 51.3372}
              as LinkedHashSet<double>,
      commissionAmount: (j['commission_amount'] is num)
          ? j['commission_amount'] as num
          : null,
      address: {j['address'] ?? ""},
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
