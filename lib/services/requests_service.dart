// ============================================================
// RequestsService — recycling requests CRUD
// ============================================================
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../config/api_config.dart';
import '../models/payment.dart';
import '../models/recycle_request.dart';
import 'api_client.dart';
import 'package:path/path.dart' as path;

class RequestsService {
  RequestsService._();
  static final RequestsService instance = RequestsService._();
  final chunkSize = 1024 * 1024; //1MB

  Future<List<RecycleRequest>> list({
    String? status,
    int page = 1,
    int pageSize = 20,
    bool all = false,
  }) async {
    final res = await ApiClient.instance.get(
      ApiConfig.requestsList,
      query: {
        if (status != null) 'status': status,
        'page': page,
        'pageSize': pageSize,
        'all': all,
      },
    );
    final items = (res['items'] as List?) ?? const [];
    final offers = (res['offers'] as List?) ?? const [];
    final requests = (res['requests'] as List?) ?? const [];
    Map<String, RecycleRequest> map_res = {};
    for (var req in requests) {
      if (map_res.containsKey(req["id"])) {
        var r = map_res[req["id"]];
        r!.address.add(req["address"]);
        r.latitude.add((req["latitude"] as num).toDouble());
        r.longitude.add((req["longitude"] as num).toDouble());
      } else {
        map_res[req["id"]] = RecycleRequest.fromJson(req);
      }
    }
    for (var e in items) {
      map_res[e["recycle_id"]]?.items.add(
        RecycleRequestItem.fromJson(e as Map<String, dynamic>),
      );
    }
    for (var offer in offers) {
      map_res[offer["request_id"]]?.offers.add(RequestOffer.fromJson(offer));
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
    final requests = (res['requests'] as List?) ?? const [];
    final items = (res['items'] as List?) ?? const [];
    final offers = (res['offers'] as List?) ?? const [];
    Map<String, RecycleRequest> map_req = {};
    for (var e in requests) {
      if (map_req.containsKey(e["id"])) {
        RecycleRequest request = map_req[e["id"]]!;
        request.latitude.add(e["latitude"]);
        request.longitude.add(e["longitude"]);
        request.address.add(e["address"]);
      } else {
        map_req[e["id"]] = RecycleRequest.fromJson(e as Map<String, dynamic>);
      }
    }
    for (var item in items) {
      var request = map_req[item["recycle_id"]];
      request?.items.add(RecycleRequestItem.fromJson(item));
    }
    for (var offer in offers) {
      var request = map_req[offer["request_id"]];
      request?.offers.add(RequestOffer.fromJson(offer));
    }
    return map_req.values.toList();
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
  Future<void> makeOffer(
    String requestId, {
    required num price,
    required num weight,
    required String address,
    String? message,
  }) async {
    await ApiClient.instance.post(
      '${ApiConfig.requestDetail}$requestId/offer',
      body: {
        'price': price,
        "weight": weight,
        'address': address,
        if (message != null) 'message': message,
      },
    );
  }

  Future<void> upload(File file, Function(String) callback) async {
    final fileName = path.basename(file.path);
    final fileSize = await file.length();

    // Calculate chunks based on chunk size
    final totalChunks = (fileSize / chunkSize).ceil();

    await ApiClient.instance.upload(
      ApiConfig.uploadImage,
      query: {
        'fileName': fileName,
        'totalChunks': totalChunks,
        'chunkSize': chunkSize,
        'fileSize': fileSize,
      },
      onSendProgress: callback,
      body: file.openRead(),
    );
  }

  Future<void> acceptOffer(String requestId, String offerId) async {
    await ApiClient.instance.post(
      '${ApiConfig.requestDetail}$requestId/accept-offer/$offerId',
    );
  }

  Future<void> rejectOffer(String requestId, String offerId) async {
    await ApiClient.instance.post(
      '${ApiConfig.requestDetail}$requestId/reject-offer/$offerId',
    );
  }

  Future<RecycleRequest?> create(
    RecycleRequest req, {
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
        'latitude': req.latitude.toList(),
        'longitude': req.longitude.toList(),
        'address': req.address.toList(),
        'note': req.note,
        'scheduled_at': req.scheduledAt,
        'photos': req.photos,
      },
    );
    print({
      'items': items,
      'latitude': req.latitude.toList(),
      'longitude': req.longitude.toList(),
      'address': req.address.toList(),
      'note': req.note,
      'scheduled_at': req.scheduledAt,
      'photos': req.photos,
    });
    return get(res["id"]);
  }

  Future<RecycleRequest?> update(RecycleRequest req) async {
    await ApiClient.instance.put(
      '${ApiConfig.requestsUpadre}/${req.id}',
      body: {
        'items': req.items.toList(),
        'latitude': req.latitude.toList(),
        'longitude': req.longitude.toList(),
        'estimated_weight': req.estimatedWeight,
        'address': req.address.toList(),
        'note': req.note,
        'scheduled_at': req.scheduledAt,
        'photos': req.photos,
      },
    );
    return get(req.id);
  }

  Future<RecycleRequest?> get(String id) async {
    final res = await ApiClient.instance.get(ApiConfig.requestDetail + id);
    Map<String, RecycleRequest> map_res = {};
    for (var e in res['request']) {
      if (map_res.containsKey(e["id"])) {
        map_res[e["id"]]!.address.add(e["address"]);
        map_res[e["id"]]!.latitude.add(e["latitude"]);
        map_res[e["id"]]!.longitude.add(e["longitude"]);
      } else {
        map_res[e["id"]] = RecycleRequest.fromJson(e as Map<String, dynamic>);
      }
    }
    if (res["items"]?.isNotEmpty ?? false) {
      for (var e in res["items"]) {
        final offer = RecycleRequestItem.fromJson(e);
        map_res[e["recycle_id"]]?.items.add(offer);
      }
    }
    if (res["offers"]?.toString().isNotEmpty ?? false) {
      for (var e in res["offers"]) {
        final offer = RequestOffer.fromJson(e);
        map_res[e["request_id"]]?.offers.add(offer);
      }
    }
    if (res["photos"]?.toString().isNotEmpty ?? false) {
      for (var e in res["photos"]) {
        map_res[e["request_id"]]?.photos.add(e['url']);
      }
    }
    if (map_res.values.isEmpty) {
      return null;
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

  /// Pay for an accepted offer.
  ///
  /// When [useWallet] is false the backend initializes a gateway payment for
  /// the full offer price. When [useWallet] is true the backend pays from the
  /// wallet and, if the balance is insufficient, initializes a gateway payment
  /// only for the remaining offset (`price - wallet balance`).
  Future<PaymentInitResponse> purchase(
    String id, {
    required String offerId,
    bool useWallet = false,
    String? description,
  }) async {
    final res = await ApiClient.instance.post(
      '${ApiConfig.requestDetail}$id/purchase',
      body: {
        'offer_id': offerId,
        'use_wallet': useWallet,
        if (description != null) 'description': description,
      },
      retry: false,
    );
    return PaymentInitResponse.fromJson(res);
  }

  Future<void> complete(String id, {num? finalWeight, num? finalPrice}) async {
    await ApiClient.instance.post(
      '${ApiConfig.requestDetail}$id/complete',
      body: {"finalWeight": finalWeight, "finalPrice": finalPrice},
    );
  }

  Future<void> delivered(String id) async {
    await ApiClient.instance.put(
      '${ApiConfig.requestDetail}$id/complete',
      body: {"status": "delivered"},
    );
  }

  Future<bool> remove(String id) async {
    var res = await ApiClient.instance.delete("${ApiConfig.requestDetail}$id");
    return res["ok"];
  }

  Future<bool> removePhoto(String? url) async {
    if (url == null) return false;
    var res = await ApiClient.instance.delete(
      ApiConfig.uploadImage,
      body: {"url": url},
    );
    return res["ok"];
  }
}
