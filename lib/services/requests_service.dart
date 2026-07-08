// ============================================================
// RequestsService — recycling requests CRUD
// ============================================================
import '../config/api_config.dart';
import '../models/recycle_request.dart';
import 'api_client.dart';

class RequestsService {
  RequestsService._();
  static final RequestsService instance = RequestsService._();

  Future<List<RecycleRequest>> list({
    String? status,
    int page = 1,
    int pageSize = 20,
  }) async {
    final res = await ApiClient.instance.get(
      ApiConfig.requestsList,
      query: {
        if (status != null) 'status': status,
        'page': page,
        'pageSize': pageSize,
      },
    );
    final items = (res['items'] as List?) ?? const [];
    Map<String, RecycleRequest> map_res = {};
    for (var e in items) {
      map_res[e["id"]] = RecycleRequest.fromJson(e as Map<String, dynamic>);
    }
    return map_res.values.toList();
  }

  Future<List<RecycleRequest>> all({
    String? status,
    int page = 1,
    int pageSize = 20,
  }) async {
    final res = await ApiClient.instance.get(
      ApiConfig.requestsAll,
      query: {'status': status ?? "open", 'page': page, 'pageSize': pageSize},
    );
    final items = (res['items'] as List?) ?? const [];
    Map<String, RecycleRequest> map_res = {};
    for (var e in items) {
      if (map_res.containsKey(e["id"])) {
        RecycleRequest request = map_res[e["id"]]!;
        request.items.add(RecycleRequestItem.fromJson(e));
        if (request.buyerId?.isNotEmpty ?? false) {
          request.offers.add(RequestOffer.fromJson(e));
        }
      } else {
        map_res[e["id"]] = RecycleRequest.fromJson(e as Map<String, dynamic>);
      }
    }
    return map_res.values.toList();
  }

  /// Buyer marks "on the way" / starts the pickup.
  Future<void> start(String id) async {
    await ApiClient.instance.post('${ApiConfig.requestDetail}$id/start');
  }

  Future<void> rate(String id, {required int stars, String? comment}) async {
    await ApiClient.instance.post(
      '${ApiConfig.requestDetail}$id/rate',
      body: {'stars': stars, if (comment != null) 'comment': comment},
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

  Future<void> acceptOffer(String requestId, String offerId) async {
    await ApiClient.instance.post(
      '${ApiConfig.requestDetail}$requestId/accept-offer/$offerId',
    );
  }

  Future<RecycleRequest> create({
    required List<Map<String, dynamic>> items,
    double? latitude,
    double? longitude,
    String? address,
    String? note,
    String? scheduledAt,
    List<String>? photos,
  }) async {
    final res = await ApiClient.instance.post(
      ApiConfig.requestsCreate,
      body: {
        'items': items,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        if (address != null) 'address': address,
        if (note != null) 'note': note,
        if (scheduledAt != null) 'scheduled_at': scheduledAt,
        if (photos != null) 'photos': photos,
      },
    );
    return RecycleRequest.fromJson(res['request'] as Map<String, dynamic>);
  }

  Future<RecycleRequest> get(String id) async {
    final res = await ApiClient.instance.get(ApiConfig.requestDetail + id);
    Map<String, RecycleRequest> map_res = {};
    for (var e in res['request']) {
      if (map_res.containsKey(e["recycle_id"])) {
        throw Exception("duplicate request id somthing wrong with db");
      } else {
        map_res[e["id"]] = RecycleRequest.fromJson(e as Map<String, dynamic>);
      }
    }
    if (res["items"]?.toString().isNotEmpty ?? false) {
      for (var e in res["items"]) {
        final offer = RecycleRequestItem.fromJson(e);
        map_res[e["recycle_id"]]!.items.add(offer);
      }
    }
    if (res["offers"]?.toString().isNotEmpty ?? false) {
      for (var e in res["offers"]) {
        final offer = RequestOffer.fromJson(e);
        map_res[e["request_id"]]!.offers.add(offer);
      }
    }

    return map_res.values.first;
  }

  Future<List<RecycleRequest>> nearby(
    double lat,
    double lng, {
    double radiusKm = 15,
  }) async {
    final res = await ApiClient.instance.get(
      ApiConfig.publicNearby,
      query: {'lat': lat, 'lng': lng, 'radius_km': radiusKm, "status": "open"},
    );
    final items = (res['items'] as List?) ?? const [];
    Map<dynamic, RecycleRequest> mapReduce = {};
    for (var e in items) {
      if (mapReduce.containsKey(e["id"])) {
        RecycleRequest request = mapReduce[e["id"]]!;
        request.items.add(RecycleRequestItem.fromJson(e));
      } else {
        final request = RecycleRequest.fromJson(e as Map<String, dynamic>);
        if (e["name"] != null) {
          request.items.add(RecycleRequestItem.fromJson(e));
        }
        mapReduce[e["id"]] = request;
      }
    }
    return mapReduce.values.toList();
  }

  Future<void> cancel(String id, {String? reason}) async {
    await ApiClient.instance.post(
      '${ApiConfig.requestDetail}$id/cancel',
      body: {'reason': reason},
    );
  }

  Future<void> accept(String id) async {
    await ApiClient.instance.post('${ApiConfig.requestDetail}$id/accept');
  }

  Future<void> complete(String id, {num? finalWeight, num? finalPrice}) async {
    await ApiClient.instance.post(
      '${ApiConfig.requestDetail}$id/complete',
      body: {"finalWeight": finalWeight, "finalPrice": finalPrice},
    );
  }
}
