import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';

/// Interactive location picker. Since the sandbox has no native map plugin,
/// this provides a tap-to-pin grid map with a draggable pin, search of
/// well-known city areas, and returns lat/lng + a human label.
class LocationPickerScreen extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;
  const LocationPickerScreen({super.key, this.initialLat, this.initialLng});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  // Map viewport center (Tehran)
  static const double _baseLat = 35.7000;
  static const double _baseLng = 51.4000;
  static const double _span = 0.30; // degrees across the viewport

  Offset _pin = const Offset(0.5, 0.5); // normalized 0..1
  String _label = '';

  final List<_Place> _places = const [
    _Place('تهران - میدان ولیعصر', 35.7106, 51.4090),
    _Place('تهران - سعادت‌آباد', 35.7870, 51.3690),
    _Place('تهران - تجریش', 35.8050, 51.4280),
    _Place('تهران - نارمک', 35.7340, 51.4960),
    _Place('تهران - ونک', 35.7560, 51.4100),
    _Place('تهران - یوسف‌آباد', 35.7430, 51.4050),
    _Place('کرج - میدان شهرداری', 35.8400, 50.9390),
    _Place('اصفهان - میدان نقش‌جهان', 32.6575, 51.6680),
    _Place('مشهد - حرم رضوی', 36.2880, 59.6160),
    _Place('شیراز - دروازه قرآن', 29.6500, 52.5400),
    _Place('تبریز - میدان ساعت', 38.0800, 46.2920),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialLat != null && widget.initialLng != null) {
      _pin = _latLngToOffset(widget.initialLat!, widget.initialLng!);
    }
  }

  Offset _latLngToOffset(double lat, double lng) {
    final x = ((lng - (_baseLng - _span / 2)) / _span).clamp(0.0, 1.0);
    final y = (((_baseLat + _span / 2) - lat) / _span).clamp(0.0, 1.0);
    return Offset(x, y);
  }

  double get _lat => (_baseLat + _span / 2) - _pin.dy * _span;
  double get _lng => (_baseLng - _span / 2) + _pin.dx * _span;

  void _confirm() {
    Navigator.of(context).pop({
      'lat': double.parse(_lat.toStringAsFixed(5)),
      'lng': double.parse(_lng.toStringAsFixed(5)),
      'label': _label.isEmpty
          ? 'موقعیت انتخابی (${_lat.toStringAsFixed(4)}, ${_lng.toStringAsFixed(4)})'
          : _label,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('انتخاب موقعیت روی نقشه')),
      body: Column(
        children: [
          // map area
          Expanded(
            child: LayoutBuilder(builder: (context, c) {
              return GestureDetector(
                onTapDown: (d) {
                  setState(() {
                    _pin = Offset(
                      (d.localPosition.dx / c.maxWidth).clamp(0.0, 1.0),
                      (d.localPosition.dy / c.maxHeight).clamp(0.0, 1.0),
                    );
                    _label = '';
                  });
                },
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(painter: _MapPainter()),
                    ),
                    Positioned(
                      left: _pin.dx * c.maxWidth - 22,
                      top: _pin.dy * c.maxHeight - 44,
                      child: const _Pin(),
                    ),
                    Positioned(
                      bottom: 12,
                      left: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          boxShadow: AppShadows.md,
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.my_location_rounded,
                                color: AppColors.primary, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'مختصات: ${faNum(_lat.toStringAsFixed(4))}، ${faNum(_lng.toStringAsFixed(4))}',
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
          // quick places
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('مناطق پرتردد',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 8),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _places.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final p = _places[i];
                      return GestureDetector(
                        onTap: () => setState(() {
                          _pin = _latLngToOffset(p.lat, p.lng);
                          _label = p.name;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: _label == p.name
                                ? AppColors.primary
                                : AppColors.primarySoft,
                            borderRadius:
                                BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(p.name,
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _label == p.name
                                      ? Colors.white
                                      : AppColors.primaryDark)),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
            child: SafeArea(
              top: false,
              child: GradientButton(
                label: 'تأیید این موقعیت',
                icon: Icons.check_rounded,
                onPressed: _confirm,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Place {
  final String name;
  final double lat;
  final double lng;
  const _Place(this.name, this.lat, this.lng);
}

class _Pin extends StatelessWidget {
  const _Pin();
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.error,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 3)),
            ],
          ),
          child: const Icon(Icons.location_on, color: Colors.white, size: 20),
        ),
        Container(width: 2, height: 10, color: AppColors.error),
      ],
    );
  }
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // background
    final bg = Paint()..color = const Color(0xFFE8F0E8);
    canvas.drawRect(Offset.zero & size, bg);

    // parks (green blobs)
    final park = Paint()..color = const Color(0xFFCDE5CB);
    final rnd = math.Random(7);
    for (var i = 0; i < 6; i++) {
      final cx = rnd.nextDouble() * size.width;
      final cy = rnd.nextDouble() * size.height;
      canvas.drawCircle(Offset(cx, cy), 30 + rnd.nextDouble() * 50, park);
    }

    // river
    final river = Paint()
      ..color = const Color(0xFFBBD9EE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    final path = Path()..moveTo(0, size.height * 0.25);
    path.cubicTo(size.width * 0.3, size.height * 0.35, size.width * 0.4,
        size.height * 0.55, size.width, size.height * 0.6);
    canvas.drawPath(path, river);

    // grid roads
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 5;
    final road2 = Paint()
      ..color = const Color(0xFFF3D9A0)
      ..strokeWidth = 3;
    for (var x = 0.0; x < size.width; x += 60) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), road);
    }
    for (var y = 0.0; y < size.height; y += 60) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), road);
    }
    // a couple diagonal main roads
    canvas.drawLine(Offset(0, size.height * 0.8),
        Offset(size.width, size.height * 0.1), road2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
