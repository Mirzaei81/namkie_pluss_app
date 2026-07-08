import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namaki_plus/models/category.dart';
import 'package:namaki_plus/services/map_service.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/local_store.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';
import 'verification_screen.dart';
import 'location_picker_screen.dart';

class CreateRequestScreen extends StatefulWidget {
  const CreateRequestScreen({super.key});

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  Category? _category;
  String? _subtype;
  final _weight = TextEditingController();
  final _address = TextEditingController();
  final _note = TextEditingController();
  double? _lat;
  double? _lng;
  String? _locLabel;
  bool _loading = false;
  bool _locked = false;

  @override
  void dispose() {
    _weight.dispose();
    _address.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> handleMapDiag(BuildContext context) async {
    if (context.mounted && _address.text.isEmpty && !_locked) {
      setState(() {
        _locked = true;
      });

      var loc = await MapService.instance.getCurrentLocation();
      if (!mounted) return;
      if (!loc.$2) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('خطا در دریافت مختصات')));
        setState(() {
          _locked = false;
        });
        return;
      }
      MapService.instance.showMapDialog(
        context,
        loc.$1,
        callback: (context, loc) async {
          Navigator.of(context).pop();

          setState(() {
            _locked = false;
          });
          if (loc != null) {
            _address.text = "در حال دریافت آدرس";
            var result = await MapService.instance.requestAddress(loc);
            _address.text = result.address;
          }
        },
      );
    }
  }

  num get _total {
    final w = num.tryParse(_weight.text.trim()) ?? 0;
    return w * (_category?.basePrice ?? 0);
  }

  Future<void> _pickLocation() async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) =>
            LocationPickerScreen(initialLat: _lat, initialLng: _lng),
      ),
    );
    if (result != null) {
      setState(() {
        _lat = result['lat'] as double?;
        _lng = result['lng'] as double?;
        _locLabel = result['label'] as String?;
        if ((_address.text.trim().isEmpty) && _locLabel != null) {
          _address.text = _locLabel!;
        }
      });
    }
  }

  Future<void> _submit() async {
    final app = context.read<AppState>();
    final u = app.user!;
    if (_category == null) {
      _toast('یک دسته بازیافت انتخاب کنید');
      return;
    }
    if (_subtype == null) {
      _toast('نوع بازیافت را مشخص کنید');
      return;
    }
    final w = num.tryParse(_weight.text.trim());
    if (w == null || w <= 0) {
      _toast('مقدار را به‌درستی وارد کنید');
      return;
    }
    if (_address.text.trim().length < 6) {
      _toast('آدرس را کامل وارد کنید');
      return;
    }
    if (_lat == null || _lng == null) {
      _toast('لطفاً موقعیت مکانی را روی نقشه مشخص کنید');
      return;
    }
    setState(() => _loading = true);
    final req = CollectionRequest(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      sellerId: u.id,
      sellerName: u.name,
      sellerPhone: u.phone,
      categoryId: _category!.id,
      categoryName: _category!.name,
      categoryEmoji: _category!.icon,
      subtype: _subtype!,
      weight: w,
      unit: _category!.unit,
      pricePerUnit: _category!.basePrice,
      address: _address.text.trim(),
      lat: _lat,
      lng: _lng,
      note: _note.text.trim(),
    );
    await app.createRequest(req);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _category = null;
      _subtype = null;
      _weight.clear();
      _address.clear();
      _note.clear();
      _lat = null;
      _lng = null;
      _locLabel = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('درخواست جمع‌آوری با موفقیت ثبت شد ✅'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  void _toast(String m) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(m), backgroundColor: AppColors.error));

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final verified = app.user?.isVerified == true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ثبت درخواست جمع‌آوری'),
        automaticallyImplyLeading: false,
      ),
      body: !verified
          ? _needVerify(context)
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeader(
                    title: 'دسته بازیافت',
                    icon: Icons.category_rounded,
                  ),
                  const SizedBox(height: 12),
                  _categoryGrid(),
                  if (_category != null) ...[
                    const SizedBox(height: 20),
                    const SectionHeader(
                      title: 'نوع بازیافت',
                      icon: Icons.label_rounded,
                    ),
                    const SizedBox(height: 12),
                    _subtypeChips(),
                  ],
                  const SizedBox(height: 20),
                  const SectionHeader(
                    title: 'مقدار',
                    icon: Icons.scale_rounded,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _weight,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    decoration: InputDecoration(
                      hintText: 'مقدار',
                      prefixIcon: const Icon(Icons.scale_rounded),
                      suffixText: _category?.unit == 'piece'
                          ? 'عدد'
                          : 'کیلوگرم',
                    ),
                  ),
                  if (_category != null && _total > 0) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.payments_rounded,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'قیمت تخمینی: ',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${formatPrice(_total)} ریال',
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const SectionHeader(
                    title: 'آدرس و موقعیت',
                    icon: Icons.location_on_rounded,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _address,
                    maxLines: 2,
                    style: TextStyle(color: Colors.black),
                    decoration: InputDecoration(
                      hintText: 'آدرس محل تحویل',
                      prefixIcon: GestureDetector(
                        onTap: () async {
                          await handleMapDiag(context);
                        },
                        child: !_locked
                            ? Icon(Icons.location_on)
                            : const Center(
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _locationCard(),
                  const SizedBox(height: 20),
                  const SectionHeader(
                    title: 'توضیحات (اختیاری)',
                    icon: Icons.notes_rounded,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _note,
                    maxLines: 2,
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'توضیحات اضافی درباره ضایعات',
                    ),
                  ),
                  const SizedBox(height: 24),
                  GradientButton(
                    label: 'ثبت درخواست',
                    icon: Icons.check_circle_rounded,
                    loading: _loading,
                    onPressed: _loading ? null : _submit,
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
    );
  }

  Widget _categoryGrid() {
    final cats = Provider.of<LocalStore>(context).categories;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: cats.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.95,
      ),
      itemBuilder: (context, i) {
        final c = cats[i];
        final selected = _category?.id == c.id;
        return GestureDetector(
          onTap: () => setState(() {
            _category = c;
            _subtype = null;
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: selected ? AppColors.primarySoft : Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.divider,
                width: selected ? 1.8 : 1,
              ),
              boxShadow: selected ? null : AppShadows.sm,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(c.icon, style: const TextStyle(fontSize: 26)),
                const SizedBox(height: 6),
                Text(
                  c.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.primaryDark : AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _subtypeChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _category!.subcats.map((s) {
        final selected = _subtype == s.name;
        return GestureDetector(
          onTap: () => setState(() => _subtype = s.name),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.divider,
              ),
            ),
            child: Text(
              s.name,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textMuted,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _locationCard() {
    final has = _lat != null && _lng != null;
    return GestureDetector(
      onTap: () async => await handleMapDiag(context),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: has ? AppColors.successSoft : Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: has ? AppColors.success : AppColors.divider,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: has ? AppColors.success : AppColors.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.map_rounded,
                color: has ? Colors.white : AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    has ? 'موقعیت انتخاب شد' : 'انتخاب موقعیت روی نقشه',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    has
                        ? (_locLabel ?? 'موقعیت ثبت شده')
                        : 'برای تعیین دقیق محل، روی نقشه مشخص کنید',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              has
                  ? Icons.edit_location_alt_rounded
                  : Icons.chevron_left_rounded,
              color: has ? AppColors.success : AppColors.textLight,
            ),
          ],
        ),
      ),
    );
  }

  Widget _needVerify(BuildContext context) {
    return EmptyState(
      icon: Icons.verified_user_rounded,
      title: 'ابتدا احراز هویت کنید',
      subtitle:
          'برای ثبت درخواست جمع‌آوری، باید اطلاعات هویتی خود را تأیید کنید.',
      action: SizedBox(
        width: 220,
        child: GradientButton(
          label: 'شروع احراز هویت',
          icon: Icons.shield_rounded,
          onPressed: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const VerificationScreen()),
            );
            if (mounted) setState(() {});
          },
        ),
      ),
    );
  }
}
