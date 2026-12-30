import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http_cache_hive_store/http_cache_hive_store.dart';
import 'package:latlong2/latlong.dart';
import 'package:namaki_plus/config/api_config.dart';
import 'package:namaki_plus/models/recycle_request.dart';
import 'package:namaki_plus/services/api_client.dart';
import 'package:namaki_plus/services/error_reporter.dart';
import 'package:namaki_plus/services/map_service.dart';
import 'package:namaki_plus/services/requests_service.dart';
import 'package:namaki_plus/utils.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/models.dart';
import '../services/local_store.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';
import 'request_detail_screen.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  String _filter = 'all';
  LatLng loc = LatLng(35.6997, 51.3372);
  List<Marker> _markers = [];
  String? path;
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
    });
    try {
      List<RecycleRequest> list;
      List<Marker> markers = [];
      var currentLoc = await MapService.instance.getCurrentLocation();
      path = await MapService.instance.getCachePath();
      final lat = currentLoc.$1.latitude;
      final lng = currentLoc.$1.longitude;
      list = await RequestsService.instance.nearby(lat, lng);
      markers = [];
      for (var req in list) {
        for (int i = 0; i < req.address.length; i++) {
          markers.add(
            Marker(
              point: LatLng(
                req.latitude.elementAtOrNull(i) ?? lat,
                req.longitude.elementAtOrNull(i) ?? lng,
              ),
              width: 40,
              height: 40,
              child: GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => RequestDetailScreen(requestId: req.id),
                    ),
                  );
                },
                child: CustomPaint(
                  painter: PinPainter(),
                  child: Container(
                    padding: EdgeInsets.all(6), // Space for the "pointy" part
                    alignment: Alignment.center,
                    child: Text(
                      req.items.first.categoryIcon,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.notoColorEmoji(
                        fontSize: 16,
                      ), // Adjusted slightly for fit
                    ),
                  ),
                ),
              ),
            ),
          );
        }
      }
      if (markers.isNotEmpty) {
        setState(() {
          loc = markers[0].point;
        });
      }
      setState(() {
        _markers = markers;
        loc = currentLoc.$1;
        _loading = false;
      });
    } on ApiException catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'MarketScreen: loadRequests',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message, style: TextStyle(color: AppColors.text)),
            backgroundColor: AppColors.error,
          ),
        );
        setState(() {
          _loading = false;
        });
      }
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'MarketScreen: loadRequests',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'خطا در دریافت لیست',
              style: TextStyle(color: AppColors.text),
            ),
            backgroundColor: AppColors.error,
          ),
        );
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    var items = app.req;
    if (_filter != 'all') {
      items = items.where((r) => r.items.first.categoryId == _filter).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('بازار درخواست‌های جمع‌آوری'),
        automaticallyImplyLeading: true,
        leading: _filter != 'all'
            ? GestureDetector(
                onTap: () => setState(() {
                  _filter = 'all';
                }),
                child: Icon(Icons.arrow_back),
              )
            : SizedBox.shrink(),
      ),
      body: !app.reqLoaded
          ? Center(child: CircularProgressIndicator())
          : _filter == "map"
          ? _map()
          : Column(
              children: [
                // filter chips
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      _chip('all', '🗂️', 'همه'),
                      _chip('map', '🗺️', 'نفشه'),
                      ...LocalStore.instance.categories.map(
                        (c) => _chip(c.id, c.icon, c.name),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? const EmptyState(
                          icon: Icons.storefront_rounded,
                          title: 'درخواستی موجود نیست',
                          subtitle:
                              'در حال حاضر درخواست جمع‌آوری بازی وجود ندارد.',
                        )
                      : RefreshIndicator(
                          color: AppColors.primary,
                          onRefresh: () => app.refresh(),
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: items.length,
                            itemBuilder: (context, i) =>
                                _MarketCard(req: items[i]),
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _map() {
    final LatLng southWest = LatLng(
      (loc?.latitude ?? 35) + 0.18,
      (loc?.longitude ?? 35) + 0.18,
    );
    final LatLng northEast = LatLng(
      (loc?.latitude ?? 35) - 0.18,
      (loc?.longitude ?? 35) - 0.18,
    );
    final LatLngBounds bounds = LatLngBounds(southWest, northEast);
    return _loading
        ? const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          )
        : RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              print(
                '==================\ncurrent loc is $loc\n==================',
              );
              final list = await RequestsService.instance.nearby(
                loc.latitude,
                loc.longitude,
              );
              final markers = List<Marker>.empty(growable: true);
              for (var req in list) {
                for (int i = 0; i < req.address.length; i++) {
                  markers.add(
                    Marker(
                      point: LatLng(
                        req.latitude.elementAtOrNull(i) ?? loc.latitude,
                        req.longitude.elementAtOrNull(i) ?? loc.longitude,
                      ),
                      width: 40,
                      height: 40,
                      child: GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  RequestDetailScreen(requestId: req.id),
                            ),
                          );
                        },
                        child: CustomPaint(
                          painter: PinPainter(),
                          child: Container(
                            padding: EdgeInsets.only(
                              bottom: 0,
                            ), // Space for the "pointy" part
                            alignment: Alignment.center,
                            child: Text(
                              req.items.first.categoryIcon,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.notoColorEmoji(
                                fontSize: 24,
                              ), // Adjusted slightly for fit
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }
              }
              setState(() {
                _markers = markers;
              });
            },
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _markers.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.wrong_location,
                                  color: AppColors.textMuted,
                                  size: 32,
                                ),
                                Text(
                                  "هیچ محصولی یافت نشد",
                                  style: TextStyle(color: Colors.black),
                                ),
                              ],
                            ),
                          ),
                        )
                      : SizedBox(
                          height: MediaQuery.of(context).size.height,
                          child: FlutterMap(
                            options: MapOptions(
                              initialCenter: loc,
                              initialZoom: 14.0,
                              cameraConstraint: CameraConstraint.contain(
                                bounds: bounds,
                              ),
                            ),
                            children: [
                              TileLayer(
                                urlTemplate:
                                    "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                                userAgentPackageName: 'com.recyclemarket.trade',
                                tileProvider: CachedTileProvider(
                                  // maxStale keeps the tile cached for the given Duration and
                                  // tries to revalidate the next time it gets requested maxStale: const Duration(days: 30),
                                  store: HiveCacheStore(
                                    path,
                                    hiveBoxName: 'HiveCacheStore',
                                  ),
                                ),

                                errorTileCallback: (tile, error, stackTrace) =>
                                    print("$tile , $error,$stackTrace"),
                              ),
                              RichAttributionWidget(
                                attributions: [
                                  TextSourceAttribution(
                                    'OpenStreetMap contributors',
                                    onTap: () => launchUrl(
                                      Uri.parse(
                                        'https://www.openstreetmap.org/copyright',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              MarkerLayer(markers: _markers),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          );
  }

  Widget _chip(String id, String emoji, String name) {
    final selected = _filter == id;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: GestureDetector(
        onTap: () => setState(() => _filter = id),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.divider,
            ),
          ),
          child: Text(
            '$emoji $name',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _MarketCard extends StatelessWidget {
  final RecycleRequest req;
  const _MarketCard({required this.req});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => RequestDetailScreen(requestId: req.id),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      req.items.isEmpty ? "U" : req.items.first.categoryIcon,
                      style: GoogleFonts.notoColorEmoji(fontSize: 24),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${req.items.isEmpty ? "U" : req.items.first.categoryName} • ${req.items.isEmpty ? "U" : req.items.first.subCategoryName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.person_rounded,
                            size: 13,
                            color: AppColors.textLight,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            req.sellerName ?? "بی نام",
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _info(
                  Icons.scale_rounded,
                  '${faNum((req.estimatedWeight ?? 0).toString())} ${'کیلو'}',
                ),
                const SizedBox(width: 16),
                _info(
                  Icons.payments_rounded,
                  req.estimatedPrice == 0
                      ? "تایین نشده"
                      : '${formatPrice(req.estimatedPrice ?? 0)} ریال',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_rounded,
                  size: 14,
                  color: AppColors.textLight,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    children: req.address
                        .mapIndexed((i, add) => _locationCard(i, add, context))
                        .toList(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: GradientButton(
                label: 'مشاهده و خرید',
                icon: Icons.shopping_cart_rounded,
                height: 46,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        RequestDetailScreen(requestId: req.id, editMode: false),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _info(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
            color: AppColors.primaryDark,
          ),
        ),
      ],
    );
  }

  Widget _locationCard(int idx, String address, BuildContext context) {
    final isBuyer = context.watch<AppState>().isBuyer;
    final locs = address.split(ApiConfig.delimeter);

    return Column(
      children: [
        Text(
          !isBuyer
              ? address
              : locs
                    .take((max(2, locs.length - 1)).clamp(0, locs.length))
                    .join(),
          softWrap: true,
          maxLines: 3,
          overflow: TextOverflow.fade,
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.7,
            color: Colors.black,
          ),
        ),
        if (req.latitude.isNotEmpty &&
            req.longitude.isNotEmpty &&
            !isBuyer) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.bgAlt,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.my_location_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  'مختصات: ${faNum((req.latitude.elementAtOrNull(idx) ?? 0).toStringAsFixed(4))}، ${faNum((req.longitude.elementAtOrNull(idx) ?? 0).toStringAsFixed(4))}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
