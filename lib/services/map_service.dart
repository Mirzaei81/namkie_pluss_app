import 'dart:async';

import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http_cache_hive_store/http_cache_hive_store.dart';
import 'package:namaki_plus/services/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:namaki_plus/theme/app_theme.dart';
import 'package:path_provider/path_provider.dart';

class MapRequestResult {
  final String address;
  final String postalAddress;
  final String addressCompact;
  final String primary;
  final String name;
  final String poi;
  final String penult;
  final String country;
  final String province;
  final String county;
  final String district;
  final String ruralDistrict;
  final String city;
  final String village;
  final String region;
  final String neighbourhood;
  final String last;
  final String plaque;
  final String postalCode;
  final Geom geom;

  MapRequestResult({
    required this.address,
    required this.postalAddress,
    required this.addressCompact,
    required this.primary,
    required this.name,
    required this.poi,
    required this.penult,
    required this.country,
    required this.province,
    required this.county,
    required this.district,
    required this.ruralDistrict,
    required this.city,
    required this.village,
    required this.region,
    required this.neighbourhood,
    required this.last,
    required this.plaque,
    required this.postalCode,
    required this.geom,
  });

  factory MapRequestResult.fromJson(Map<String, dynamic> json) {
    return MapRequestResult(
      address: json['address'] ?? '',
      postalAddress: json['postal_address'] ?? '',
      addressCompact: json['address_compact'] ?? '',
      primary: json['primary'] ?? '',
      name: json['name'] ?? '',
      poi: json['poi'] ?? '',
      penult: json['penult'] ?? '',
      country: json['country'] ?? '',
      province: json['province'] ?? '',
      county: json['county'] ?? '',
      district: json['district'] ?? '',
      ruralDistrict: json['rural_district'] ?? '',
      city: json['city'] ?? '',
      village: json['village'] ?? '',
      region: json['region'] ?? '',
      neighbourhood: json['neighbourhood'] ?? '',
      last: json['last'] ?? '',
      plaque: json['plaque'] ?? '',
      postalCode: json['postal_code'] ?? '',
      geom: Geom.fromJson(json['geom']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'address': address,
      'postal_address': postalAddress,
      'address_compact': addressCompact,
      'primary': primary,
      'name': name,
      'poi': poi,
      'penult': penult,
      'country': country,
      'province': province,
      'county': county,
      'district': district,
      'rural_district': ruralDistrict,
      'city': city,
      'village': village,
      'region': region,
      'neighbourhood': neighbourhood,
      'last': last,
      'plaque': plaque,
      'postal_code': postalCode,
      'geom': geom.toJson(),
    };
  }
}

class Geom {
  final String type;
  final List<String> coordinates;

  Geom({required this.type, required this.coordinates});

  factory Geom.fromJson(Map<String, dynamic> json) {
    return Geom(
      type: json['type'] ?? '',
      coordinates: List<String>.from(json['coordinates'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {'type': type, 'coordinates': coordinates};
  }
}

class MapService {
  //Refactor to fetch from server
  String APIKEY =
      "eyJ0eXAiOiJKV1QiLCJhbGciOiJSUzI1NiIsImp0aSI6IjRhNjk1NTEzMTZmZDA0M2NhYmI1YzVlMGVmNGM1NzE4M2M1ODhhODg5NTJjNjM4YzBkOWJiYzE4ZjAxZDllNjZjNThhMTIwMTA3OGIwM2U2In0.eyJhdWQiOiI0MDc1NyIsImp0aSI6IjRhNjk1NTEzMTZmZDA0M2NhYmI1YzVlMGVmNGM1NzE4M2M1ODhhODg5NTJjNjM4YzBkOWJiYzE4ZjAxZDllNjZjNThhMTIwMTA3OGIwM2U2IiwiaWF0IjoxNzgxNTUxOTk2LCJuYmYiOjE3ODE1NTE5OTYsImV4cCI6MTc4Mzc5ODM5Niwic3ViIjoiIiwic2NvcGVzIjpbImJhc2ljIl19.CXA2EzjYbY90Maqxawn1yoWi9lw4--Hm3ifoVM1c8MvfFdC7HHzYBCy25r_5apQjdDErePp7PLybWcPRTQcgMSXPsv_oxjSMdBOccX0ukriS9AyUA908fxOgZlSWX1QPbrsBQxm8HFfRjECNQECTj124bhB3sdpOufhfdMUbN2unrb7t1-Rkivrte3EKTbs4QCR-T5TYzE7klNdkYV4N9OTkihhMnL_mtHFBryAh8ldfbDYKskYLaHnERKI3U7cIt45RjLKaX1S_1X70bPd4vtGTLbCks4qgn-fLzHt-p3qIQrAqgsfcrx4oJGmFqrgGBKW-4ngLraMdytidaPZWKQ";
  MapService._();
  static final MapService instance = MapService._();

  /// Request OTP for given phone (Iranian format: 09xxxxxxxxx)
  Future<MapRequestResult> requestAddress(LatLng loc) async {
    final res = await ApiClient.instance.get(
      "reverse",
      query: {'lat': loc.latitude, 'lon': loc.longitude},
      header: {'x-api-key': APIKEY},
      url: "https://map.ir/",
    );
    return MapRequestResult.fromJson(res);
  }

  Future<String> getCachePath() async {
    final cacheDirectory = await getTemporaryDirectory();
    return cacheDirectory.path;
  }

  Future<(LatLng, bool)> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    Position? lastPosition = await Geolocator.getLastKnownPosition();
    if (lastPosition != null) {
      return (
        LatLng(lastPosition.latitude, lastPosition.longitude),
        true,
      ); // Use this immediately!
    }

    var retry = 0;
    while (retry < 5) {
      var set = LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(milliseconds: 3000),
      );
      Position position;
      try {
        position = await Geolocator.getCurrentPosition(locationSettings: set);
        return (LatLng(position.latitude, position.longitude), true);
      } on TimeoutException {
        retry += 1;
      }
    }
    return (LatLng(35.0, 55.0), false);
  }

  void showMapDialog(
    BuildContext context,
    LatLng? loc, {
    required void Function(BuildContext context, LatLng? loc) callback,
  }) async {
    var path = await getCachePath();
    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          insetPadding: EdgeInsets.zero,
          child: Stack(
            children: [
              FlutterMap(
                options: MapOptions(
                  initialCenter: loc ?? LatLng(35.0, 55.0),
                  initialZoom: 14.0,
                  onTap: (tapPosition, point) => callback(context, point),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        "https://map.ir/shiveh/xyz/1.0.0/Shiveh:Shiveh@EPSG:3857@png/{z}/{x}/{y}.png"
                        "?x-api-key=eyJ0eXAiOiJKV1QiLCJhbGciOiJSUzI1NiIsImp0aSI6IjRhNjk1NTEzMTZmZDA0M2NhYmI1YzVlMGVmNGM1NzE4M2M1ODhhODg5NTJjNjM4YzBkOWJiYzE4ZjAxZDllNjZjNThhMTIwMTA3OGIwM2U2In0.eyJhdWQiOiI0MDc1NyIsImp0aSI6IjRhNjk1NTEzMTZmZDA0M2NhYmI1YzVlMGVmNGM1NzE4M2M1ODhhODg5NTJjNjM4YzBkOWJiYzE4ZjAxZDllNjZjNThhMTIwMTA3OGIwM2U2IiwiaWF0IjoxNzgxNTUxOTk2LCJuYmYiOjE3ODE1NTE5OTYsImV4cCI6MTc4Mzc5ODM5Niwic3ViIjoiIiwic2NvcGVzIjpbImJhc2ljIl19.CXA2EzjYbY90Maqxawn1yoWi9lw4--Hm3ifoVM1c8MvfFdC7HHzYBCy25r_5apQjdDErePp7PLybWcPRTQcgMSXPsv_oxjSMdBOccX0ukriS9AyUA908fxOgZlSWX1QPbrsBQxm8HFfRjECNQECTj124bhB3sdpOufhfdMUbN2unrb7t1-Rkivrte3EKTbs4QCR-T5TYzE7klNdkYV4N9OTkihhMnL_mtHFBryAh8ldfbDYKskYLaHnERKI3U7cIt45RjLKaX1S_1X70bPd4vtGTLbCks4qgn-fLzHt-p3qIQrAqgsfcrx4oJGmFqrgGBKW-4ngLraMdytidaPZWKQ",
                    tileProvider: CachedTileProvider(
                      // maxStale keeps the tile cached for the given Duration and
                      // tries to revalidate the next time it gets requested
                      maxStale: const Duration(days: 30),
                      store: HiveCacheStore(
                        path,
                        hiveBoxName: 'HiveCacheStore',
                      ),
                    ),
                  ),
                  MarkerLayer(
                    markers: loc != null
                        ? [
                            Marker(
                              point: loc,
                              width: 40,
                              height: 40,
                              child: Icon(Icons.location_on, color: Colors.red),
                            ),
                          ]
                        : [],
                  ),
                ],
              ),

              Stack(
                children: [
                  Positioned(
                    top: 40,
                    right: 0,
                    left: 0,
                    child: Center(
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Text(
                          "آدرس  خود را انتخاب کتید",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.black,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // optional close button
              Positioned(
                top: 40,
                right: 20,
                child: IconButton(
                  icon: Icon(Icons.close, color: Colors.black, size: 30),
                  onPressed: () => callback(context, null),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

//9,10,11,12,27,28,29,30,31,32,50
