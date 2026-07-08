// ============================================================
// MapService — wraps the backend /api/maps/* proxy + map.ir key
// All providers (Neshan, map.ir, ParsiMap, Balad) are accessed via
// the server-side proxy to avoid leaking API keys in the binary.
//
// If ApiConfig.mapIrApiKey is provided at build time, the client may
// also call map.ir directly for staticmap/tile fetches.
// ============================================================
import '../config/api_config.dart';
import 'api_client.dart';

class MapPlace {
  final String? title;
  final String? address;
  final double? latitude;
  final double? longitude;
  MapPlace({this.title, this.address, this.latitude, this.longitude});
  factory MapPlace.fromJson(Map<String, dynamic> j) => MapPlace(
        title: (j['title'] ?? j['name'] ?? j['address'])?.toString(),
        address: j['address']?.toString(),
        latitude: (j['latitude'] is num)
            ? (j['latitude'] as num).toDouble()
            : (j['lat'] is num)
                ? (j['lat'] as num).toDouble()
                : null,
        longitude: (j['longitude'] is num)
            ? (j['longitude'] as num).toDouble()
            : (j['lng'] is num)
                ? (j['lng'] as num).toDouble()
                : null,
      );
}

class MapProvidersInfo {
  final String activeProvider;
  final List<String> available;
  final String? tileUrlTemplate;
  final String? reverseUrl;
  final String? searchUrl;
  final String? directionUrl;
  final String? note;
  MapProvidersInfo({
    required this.activeProvider,
    required this.available,
    this.tileUrlTemplate,
    this.reverseUrl,
    this.searchUrl,
    this.directionUrl,
    this.note,
  });
  factory MapProvidersInfo.fromJson(Map<String, dynamic> j) => MapProvidersInfo(
        activeProvider: (j['activeProvider'] ?? 'none').toString(),
        available:
            ((j['available'] as List?) ?? const []).map((e) => e.toString()).toList(),
        tileUrlTemplate: j['tileUrlTemplate']?.toString(),
        reverseUrl: j['reverseUrl']?.toString(),
        searchUrl: j['searchUrl']?.toString(),
        directionUrl: j['directionUrl']?.toString(),
        note: j['note']?.toString(),
      );
}

class MapService {
  MapService._();
  static final MapService instance = MapService._();

  MapProvidersInfo? _cached;

  /// Fetch provider metadata (cached for the session).
  Future<MapProvidersInfo> providers({bool force = false}) async {
    if (_cached != null && !force) return _cached!;
    final res = await ApiClient.instance.get(ApiConfig.mapProviders);
    _cached = MapProvidersInfo.fromJson(Map<String, dynamic>.from(res));
    return _cached!;
  }

  /// Reverse geocoding (lat/lng → address).
  Future<MapPlace> reverse(double lat, double lng) async {
    final res = await ApiClient.instance.get(ApiConfig.mapReverse, query: {
      'lat': lat,
      'lng': lng,
    });
    final data = (res['result'] is Map)
        ? Map<String, dynamic>.from(res['result'] as Map)
        : Map<String, dynamic>.from(res);
    return MapPlace.fromJson(data);
  }

  /// Forward search (text → list of places).
  Future<List<MapPlace>> search(String query, {double? lat, double? lng}) async {
    final res = await ApiClient.instance.get(ApiConfig.mapSearch, query: {
      'q': query,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
    });
    final items = (res['items'] as List?) ?? (res['results'] as List?) ?? const [];
    return items
        .map((e) => MapPlace.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Direction (route between two points).
  Future<Map<String, dynamic>> direction(
      double lat1, double lng1, double lat2, double lng2) async {
    final res = await ApiClient.instance.get(ApiConfig.mapDirection, query: {
      'from_lat': lat1,
      'from_lng': lng1,
      'to_lat': lat2,
      'to_lng': lng2,
    });
    return Map<String, dynamic>.from(res);
  }

  /// Build the tile URL for the active provider (goes through backend).
  ///
  /// Tiles are cached server-side (map_cache table, 6h TTL).
  String tileUrl({
    required int z,
    required int x,
    required int y,
    String? provider,
  }) {
    final p = provider ?? _cached?.activeProvider ?? 'osm';
    return '${ApiConfig.baseUrl}${ApiConfig.mapTile}/$p/$z/$x/$y.png';
  }

  /// Direct map.ir static image URL (only when key is provided).
  /// Returns null if no key is configured — caller should fall back to tileUrl.
  String? mapirStaticImage({
    required double lat,
    required double lng,
    int zoom = 14,
    int width = 600,
    int height = 400,
  }) {
    final key = ApiConfig.mapIrApiKey;
    if (key.isEmpty || key.toLowerCase().contains('placeholder')) return null;
    return 'https://map.ir/static?width=$width&height=$height&zoom_level=$zoom'
        '&markers=color:red|$lat,$lng';
    // NOTE: the API key is attached server-side via the proxy; clients should
    // never embed a production key. This URL is for emulator demonstration.
  }

  /// Convenience: is map.ir directly usable from client?
  bool get hasMapIrKey {
    final k = ApiConfig.mapIrApiKey;
    return k.isNotEmpty && !k.toLowerCase().contains('placeholder');
  }
}
