// ============================================================
// RecycleRequest model
// ============================================================

import 'dart:collection';

import 'package:namaki_plus/config/api_config.dart';

class RequestOffer {
  final String id;
  final String requestId;
  final String buyerId;
  final String? buyerName;
  final num? buyerRating;
  final num? buyerRatingCount;
  final num price;
  final num weight;
  final String address;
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
    required this.address,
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
    buyerName: ApiConfig.isSupabase
        ? j["buyer"]["name"]
        : j['buyer_name']?.toString(),
    buyerRating: (j['buyer_rating'] is num) ? j['buyer_rating'] as num : null,
    buyerRatingCount: (j['buyer_rating_count'] is num)
        ? j['buyer_rating'] as num
        : null,
    address: ApiConfig.isSupabase
        ? j["address"]["address"]
        : j["address"] ?? "",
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
  Map<String, dynamic> toJson() => {
    'id': id,
    'request_id': requestId,
    'buyer_id': buyerId,
    'buyer_name': buyerName,
    'buyer_rating': buyerRating,
    'buyer_rating_count': buyerRatingCount,
    'price': price,
    'weight': weight,
    'address': address,
    'last_message': message,
    'status': status,
    'created_at': createdAt,
  };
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
      ApiConfig.isSupabase
      ? RecycleRequestItem(
          categoryId: (j['categories']['id'] ?? '').toString(),
          subCategoryId: (j['subcategories']['id'] ?? '').toString(),
          categoryName: (j['categories']['name'] ?? '').toString(),
          subCategoryName: (j['subcategories']['name'] ?? '').toString(),
          categoryIcon: j['categories']["icon"] ?? '',
          quantity: (j['quantity'] ?? 0) as num,
          unitWeight: double.tryParse(j['unit_weight'] ?? "0") ?? 0 as num,
          unitPrice: double.tryParse(j['unit_price'] ?? "0") ?? 0 as num,
          total: (j['total'] ?? 0) as num,
        )
      : RecycleRequestItem(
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
  final String? sellerPhone;
  final String? buyerId;
  final String? buyerName;
  final String? buyerPhone;
  final String status; // pending|accepted|in_progress|completed|cancelled
  final num unseenCount;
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
  final num? sellerRatingAverge;
  final num? sellerRatingCount;
  final num? buyerRatingAverge;
  final num? buyerRatingCount;
  RecycleRequest({
    required this.id,
    required this.title,
    required this.userId,
    this.sellerId,
    this.sellerName,
    this.sellerPhone,
    this.buyerId,
    this.buyerName,
    this.buyerPhone,
    required this.status,
    this.estimatedWeight,
    this.estimatedPrice,
    this.finalWeight,
    this.finalPrice,
    this.commissionAmount,
    this.unseenCount = 0,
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
    this.sellerRatingAverge,
    this.sellerRatingCount,
    this.buyerRatingAverge,
    this.buyerRatingCount,
  });

  factory RecycleRequest.fromJson(Map<String, dynamic> j) {
    final rawPhotos = (j['photos'] as List?) ?? const [];
    return RecycleRequest(
      id: (j['id'] ?? '').toString(),
      title: (j["title"] ?? '').toString(),
      userId: (j['user_id'] ?? '').toString(),
      sellerId: ApiConfig.isSupabase
          ? (j["seller"]?["id"] ?? "0").toString()
          : j['seller_id']?.toString(),
      sellerName: ApiConfig.isSupabase
          ? j["seller"]["name"]
          : j['seller_name']?.toString(),
      sellerPhone: ApiConfig.isSupabase
          ? (j["seller"]?["phone"] ?? j['seller_phone'])?.toString()
          : (j['seller_phone'] ?? j["seller"]?["phone"])?.toString(),
      sellerRatingAverge: ApiConfig.isSupabase
          ? j["seller"]["rating_avg"]
          : j["buyer_avg"],
      sellerRatingCount: ApiConfig.isSupabase
          ? j["seller"]["rating_count"]
          : j["buyer_count"],
      buyerRatingAverge: ApiConfig.isSupabase
          ? (j["buyer"]?["rating_avg"] ?? 0).toDouble()
          : j["buyer_avg"],
      buyerRatingCount: ApiConfig.isSupabase
          ? (j["buyer"]?["rating_count"] ?? 0).toDouble()
          : j["buyer_count"],
      buyerId: ApiConfig.isSupabase
          ? (j["buyer"]?["id"] ?? '').toString()
          : j['buyer_id']?.toString(),
      buyerName: ApiConfig.isSupabase
          ? (j["buyer"]?["name"] ?? "").toString()
          : j['buyer_name']?.toString(),
      buyerPhone: ApiConfig.isSupabase
          ? (j["buyer"]?["phone"] ?? j['buyer_phone'])?.toString()
          : (j['buyer_phone'] ?? j["buyer"]?["phone"])?.toString(),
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
      unseenCount: (j['unseen_message_count'] is num)
          ? j['unseen_message_count']
          : 0,
      latitude: ApiConfig.isSupabase
          ? LinkedHashSet.from(
              (j['recycle_requests_address'] as List<dynamic>)
                  .map((e) => (e['latitude'] as num?)?.toDouble())
                  .toList(),
            )
          : <double>{(j['latitude'] as num?)?.toDouble() ?? 35.6997}
                as LinkedHashSet<double>,
      longitude: ApiConfig.isSupabase
          ? LinkedHashSet.from(
              (j['recycle_requests_address'] as List<dynamic>)
                  .map((e) => (e['longitude'] as num?)?.toDouble())
                  .toList(),
            )
          : <double>{(j['longitude'] as num?)?.toDouble() ?? 51.3372}
                as LinkedHashSet<double>,
      commissionAmount: (j['commission_amount'] is num)
          ? j['commission_amount'] as num
          : null,
      address: ApiConfig.isSupabase
          ? Set.from(j['recycle_requests_address'].map((e) => e['address']))
          : {j['address'] ?? ""},
      totalAmount: (j['total_amount'] ?? j["estimated_price"] ?? 0) as num,
      commission: (j['commission'] ?? 0) as num,
      netAmount: (j['net_amount'] ?? 0) as num,
      items:
          ApiConfig.isSupabase &&
              (j['recycle_requests_items'] as List<dynamic>?) != null
          ? {RecycleRequestItem.fromJson(j['recycle_requests_items'][0])}
          : {},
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

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'seller_id': sellerId,
    'seller_name': sellerName,
    'seller_phone': sellerPhone,
    'buyer_id': buyerId,
    'buyer_name': buyerName,
    'buyer_phone': buyerPhone,
    'status': status,
    'estimated_weight': estimatedWeight,
    'estimated_price': estimatedPrice,
    'final_weight': finalWeight,
    'final_price': finalPrice,
    'commission_amount': commissionAmount,
    'title': title,
    'note': note,
    'latitude': latitude.toList(),
    'longitude': longitude.toList(),
    'address': address.toList(),
    'total_amount': totalAmount,
    'commission': commission,
    'net_amount': netAmount,
    'items': items.map((e) => e.toJson()).toList(),
    'offers': offers.map((e) => e.toJson()).toList(),
    'photos': photos,
    'scheduled_at': scheduledAt,
    'created_at': createdAt,
    'completed_at': completedAt,
    'seller_rating_avg': sellerRatingAverge,
    'seller_rating_count': sellerRatingCount,
    'buyer_rating_avg': buyerRatingAverge,
    'buyer_rating_count': buyerRatingCount,
  };
}
