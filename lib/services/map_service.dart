import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http_cache_hive_store/http_cache_hive_store.dart';
import 'package:namaki_plus/config/api_config.dart';
import 'package:namaki_plus/services/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:namaki_plus/services/local_store.dart';
import 'package:namaki_plus/state/app_state.dart';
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
  final LocalStore store = LocalStore();
  static final MapService instance = MapService._();

  Future<bool> reachedLimit() async {
    if (store.mapCalls < ApiConfig.maxMapCalls) {
      return false;
    }

    while (DateTime.now().difference(store.earliestMapCall) >
        ApiConfig.mapCallDuration) {
      store.rmMapCall();
      return false;
    }
    return true;
  }

  Future<MapRequestResult> requestAddress(LatLng loc) async {
    if (await reachedLimit()) {
      throw ApiException(
        402,
        "402",
        "به محدودیت درخواست مپ رسیده اید لطفا بعد از ${ApiConfig.mapCallDuration.inDays} امتحان کنید!",
      );
    }
    final res = await ApiClient.instance.get(
      "/reverse",
      query: {'lat': loc.latitude, 'lon': loc.longitude},
      header: {'x-api-key': APIKEY},
      url: "https://map.ir/",
    );
    store.addMapCall();
    return MapRequestResult.fromJson(res);
  }

  Future<LatLng> requestLatLng(String address) async {
    if (await reachedLimit()) {
      throw ApiException(
        402,
        "402",
        "به محدودیت درخواست مپ رسیده اید لطفا بعد از ${ApiConfig.mapCallDuration.inDays} امتحان کنید!",
      );
    }
    final res = await ApiClient.instance.post(
      "/search/v2",
      header: {'x-api-key': APIKEY},
      url: "https://map.ir/",
    );
    store.addMapCall();
    if (res["value"].length == 0) {
      return LatLng(35.6997, 51.3372);
    }
    var geom = res["value"][0]["geom"];
    return LatLng(geom[0], geom[1]);
  }

  Future<String> getCachePath() async {
    final cacheDirectory = await getTemporaryDirectory();
    return cacheDirectory.path;
  }

  Future<(LatLng, bool)> getCurrentLocation() async {
    if (kDebugMode) {
      return (LatLng(35.6997, 51.3372), true);
    }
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
    final LatLng southWest = LatLng(
      (loc?.latitude ?? 35) + 0.09,
      (loc?.longitude ?? 35) + 0.09,
    );
    final LatLng northEast = LatLng(
      (loc?.latitude ?? 35) - 0.09,
      (loc?.longitude ?? 35) - 0.09,
    );
    final LatLngBounds bounds = LatLngBounds(southWest, northEast);
    LatLng? targetLocation = loc;
    List<Marker> markers = loc != null
        ? [
            Marker(
              point: loc,
              width: 40,
              height: 40,
              child: Icon(Icons.location_on, color: Colors.red),
            ),
          ]
        : [];

    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateB) {
            return Dialog(
              insetPadding: EdgeInsets.zero,
              child: Stack(
                children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCenter: loc ?? LatLng(35.0, 55.0),
                      initialZoom: 14.0,
                      cameraConstraint: CameraConstraint.contain(
                        bounds: bounds,
                      ),
                      onTap: (tapPosition, point) {
                        print(
                          "target location was set $targetLocation at point $point",
                        );
                        setStateB(() {
                          targetLocation = point;
                          markers = [
                            Marker(
                              point: point,
                              width: 40,
                              height: 40,
                              child: Icon(Icons.location_on, color: Colors.red),
                            ),
                          ];
                        });
                      },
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
                      MarkerLayer(markers: markers),
                    ],
                  ),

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
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: "آدرس خود را انتخاب کنید\n",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Colors.black,
                                ),
                              ),
                              TextSpan(
                                text: "فقط ضربه زدن کافیست",
                                style: TextStyle(
                                  fontWeight: FontWeight.w300,
                                  fontSize: 12,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 40,
                    right: MediaQuery.of(context).size.width / 2 - 64,
                    child: TextButton(
                      style: ButtonStyle(
                        padding: WidgetStatePropertyAll(
                          EdgeInsets.symmetric(horizontal: 32),
                        ),
                        backgroundColor: WidgetStateColor.resolveWith(
                          (_) => Colors.green,
                        ),
                      ),
                      onPressed: () {
                        callback(context, targetLocation!);
                      },
                      child: Text(
                        "تایید!",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  // optional close button
                  Positioned(
                    top: 40,
                    right: 20,
                    child: IconButton(
                      icon: Icon(Icons.close, color: Colors.black, size: 30),
                      onPressed: () {
                        print(
                          targetLocation?.toJson() ?? "target location is null",
                        );
                        callback(context, targetLocation);
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

//9,10,11,12,27,28,29,30,31,32,50
