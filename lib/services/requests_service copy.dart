// ============================================================
// RequestsService — recycling requests CRUD + offers + lifecycle
// Aligned with backend routes/requests.js
// ============================================================
import '../config/api_config.dart';
import '../models/recycle_request.dart';
import 'api_client.dart';

class RequestsService {
  RequestsService._();
  static final RequestsService instance = RequestsService._();

  /// Generic list with scope support.
  ///   scope: 'mine' | 'marketplace' | 'all' | null (role-aware default)
  Future<List<RecycleRequest>> list({
    String? scope,
    String? status,
    double? lat,
    double? lng,
    double? radiusKm,
  }) async {
    final res = await ApiClient.instance.get(
      ApiConfig.requestsList,
      query: {
        if (scope != null) 'scope': scope,
        if (status != null) 'status': status,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (radiusKm != null) 'radius_km': radiusKm,
      },
    );
    final requests = (res["requests"] as List) ?? const [];
    final items = (res['items'] as List?) ?? const [];
    final offers = (res['offers'] as List?) ?? const [];
    return items
        .map(
          (e) => RecycleRequest.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  /// Seller's own requests.
  Future<List<RecycleRequest>> mine({String? status}) =>
      list(scope: 'mine', status: status);

  /// Open requests on the marketplace (buyer view).
  Future<List<RecycleRequest>> marketplace({
    double? lat,
    double? lng,
    double? radiusKm,
  }) => list(scope: 'marketplace', lat: lat, lng: lng, radiusKm: radiusKm);

  /// Accepted requests for the buyer.
  Future<List<RecycleRequest>> accepted() async {
    final res = await ApiClient.instance.get(ApiConfig.requestsAccepted);
    final items = (res['items'] as List?) ?? const [];
    return items
        .map(
          (e) => RecycleRequest.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  /// Create a new request (seller).
  Future<RecycleRequest> create({
    required String categoryId,
    required String title,
    required String description,
    num? estimatedWeight,
    num? estimatedPrice,
    List<String> address = const [],
    required List<double> latitude,
    required List<double> longitude,
    List<String>? photos,
  }) async {
    final res = await ApiClient.instance.post(
      ApiConfig.requestsCreate,
      body: {
        'category_id': categoryId,
        'title': title,
        'description': description,
        if (estimatedWeight != null) 'estimated_weight': estimatedWeight,
        if (estimatedPrice != null) 'estimated_price': estimatedPrice,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        if (photos != null) 'photos': photos,
      },
    );
    return RecycleRequest.fromJson(
      Map<String, dynamic>.from(res['request'] as Map),
    );
  }

  /// Full detail including photos & offers.
  Future<RecycleRequest> get(String id) async {
    final res = await ApiClient.instance.get(ApiConfig.requestDetail + id);
    return RecycleRequest.fromJson(
      Map<String, dynamic>.from(res['request'] as Map),
      // photos: (res['photos'] as List?),
      // offers: (res['offers'] as List?),
    );
  }

  /// Update request (seller, only when open).
  Future<RecycleRequest> update(String id, Map<String, dynamic> fields) async {
    final res = await ApiClient.instance.put(
      ApiConfig.requestDetail + id,
      body: fields,
    );
    return RecycleRequest.fromJson(
      Map<String, dynamic>.from(res['request'] as Map),
    );
  }

  /// Public nearby (no auth) — used on map view.
  Future<List<RecycleRequest>> nearby(
    double lat,
    double lng, {
    double radiusKm = 15,
  }) async {
    final res = await ApiClient.instance.get(
      ApiConfig.publicNearby,
      query: {'lat': lat, 'lng': lng, 'radius_km': radiusKm},
    );
    final items = (res['items'] as List?) ?? const [];
    return items
        .map(
          (e) => RecycleRequest.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<void> cancel(String id, {String? reason}) async {
    await ApiClient.instance.post(
      '${ApiConfig.requestDetail}$id/cancel',
      body: {'reason': reason},
    );
  }

  /// Make offer (buyer).
  Future<RequestOffer> makeOffer(
    String requestId, {
    required num price,
    String? message,
  }) async {
    final res = await ApiClient.instance.post(
      '${ApiConfig.requestDetail}$requestId/offer',
      body: {'price': price, if (message != null) 'message': message},
    );
    return RequestOffer.fromJson(
      Map<String, dynamic>.from(res['offer'] as Map),
    );
  }

  /// Accept an offer (seller).
  Future<void> acceptOffer(String requestId, String offerId) async {
    await ApiClient.instance.post(
      '${ApiConfig.requestDetail}$requestId/accept-offer/$offerId',
    );
  }

  /// Legacy accept (buyer claims open request directly — kept for compat).
  Future<void> accept(String id) async {
    await ApiClient.instance.post('${ApiConfig.requestDetail}$id/accept');
  }

  /// Buyer marks "on the way" / starts the pickup.
  Future<void> start(String id) async {
    await ApiClient.instance.post('${ApiConfig.requestDetail}$id/start');
  }

  /// Buyer marks completed (optional final_weight & final_price).
  Future<void> complete(String id, {num? finalWeight, num? finalPrice}) async {
    await ApiClient.instance.post(
      '${ApiConfig.requestDetail}$id/complete',
      body: {
        if (finalWeight != null) 'final_weight': finalWeight,
        if (finalPrice != null) 'final_price': finalPrice,
      },
    );
  }

  /// Rate the other party (1-5).
  Future<void> rate(String id, {required int stars, String? comment}) async {
    await ApiClient.instance.post(
      '${ApiConfig.requestDetail}$id/rate',
      body: {'stars': stars, if (comment != null) 'comment': comment},
    );
  }
}
