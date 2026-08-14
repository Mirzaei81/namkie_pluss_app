import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:namaki_plus/models/recycle_request.dart';
import 'package:namaki_plus/screens/chat_screen.dart';
import 'package:namaki_plus/services/map_service.dart';
import 'package:namaki_plus/services/requests_service.dart';
import 'package:namaki_plus/utils.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';
import 'dashboard_tab.dart';

class RequestDetailScreen extends StatefulWidget {
  final String requestId;
  final bool editMode;
  const RequestDetailScreen({
    super.key,
    required this.requestId,
    this.editMode = false,
  });

  @override
  State<RequestDetailScreen> createState() => _RequestDetailScreenState();
}

class _RequestDetailScreenState extends State<RequestDetailScreen> {
  bool _loading = true;

  RecycleRequest? req = null;
  TextEditingController? _weightController;

  final List<double> _lat = List.filled(10, 0);
  final List<double> _lng = List.filled(10, 0);
  final List<TextEditingController> _address =
      List<TextEditingController>.generate(10, (_) => TextEditingController());
  final List<bool> _locked = List.filled(10, false);
  int size = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void removeAddress(int idx) {
    setState(() {
      size -= 1;
      _loading = false;
    });
  }

  void addNewAddress() {
    setState(() {
      size += 1;
      _loading = false;
    });
  }

  Future<void> handleMapDiag(BuildContext context, int idx) async {
    if (context.mounted && _address[idx]!.text.isEmpty && !_locked[idx]) {
      setState(() {
        _locked[idx] = true;
      });

      var loc = await MapService.instance.getCurrentLocation();
      if (!mounted) return;
      if (!loc.$2) {
        ScaffoldMessenger.of(
          // ignore: use_build_context_synchronously
          context,
        ).showSnackBar(SnackBar(content: Text('خطا در دریافت مختصات')));
        setState(() {
          _locked[idx] = false;
        });
        return;
      }
      MapService.instance.showMapDialog(
        // ignore: use_build_context_synchronously
        context,
        loc.$1,
        callback: (context, loc) async {
          Navigator.of(context).pop();
          final index = _address.indexWhere((f) => f.text.isEmpty);
          setState(() {
            _locked[index] = false;
          });
          if (loc != null) {
            _address[index].text = "در حال دریافت آدرس";
            try {
              var result = await MapService.instance.requestAddress(loc);
              _address[index].text = result.address;
              _lat[index] = loc.latitude;
              _lng[index] = loc.longitude;
            } catch (e) {
              _address[index].text = "ادرس برسی شود";
            }
          }
        },
      );
    }
  }

  void _load() async {
    try {
      var request = await RequestsService.instance.get(widget.requestId);
      if (widget.editMode) {
        final address = request!.address.toList();
        setState(() {
          _weightController = TextEditingController(
            text: (request.estimatedWeight ?? 0).toString(),
          );
          address.asMap().forEach((index, value) {
            _address[index].text = value;
          });
        });
      }
      setState(() {
        req = request;
        size = req!.address.length;
      });
    } catch (e, s) {
      print(s);
      print(e);
    }
    setState(() {
      _loading = false;
    });
  }

  void _rejectOffer(RequestOffer offer) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'رد کردن پیشنهاد',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'آیا مطمئنید که درخواست ${offer.buyerName} را رد کنید',
              style: TextStyle(fontSize: 14, color: Colors.black),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'انصراف',
              style: TextStyle(color: AppColors.error),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              await RequestsService.instance.rejectOffer(
                widget.requestId,
                offer.id,
              );
              req?.offers.remove(offer);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('با موفقیت درخواست رد شد ✅!'),
                  backgroundColor: AppColors.success,
                ),
              );
              Navigator.of(context).pop();
            },
            child: const Text('ثبت'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    if (_loading) {}
    if (req == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('جزئیات درخواست')),
        body: _loading
            ? Center(child: CircularProgressIndicator())
            : const EmptyState(
                icon: Icons.error_outline_rounded,
                title: 'درخواست یافت نشد',
              ),
      );
    }
    final isBuyer = app.isBuyer;
    final isOwner = app.user?.id == req!.sellerId;
    final canBuy = isBuyer && req!.status == 'open';
    final seller = app.store.userById(req!.sellerId!);

    return Scaffold(
      appBar: AppBar(title: const Text('جزئیات درخواست')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // header card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Center(
                      child: Text(
                        req!.items.first.categoryIcon,
                        style: GoogleFonts.notoColorEmoji(fontSize: 24),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          req!.items.first.categoryName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          req!.items.first.subCategoryName,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  statusPill(req!.status),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // info rows
            AppCard(
              child: Column(
                children: [
                  _row(
                    Icons.scale_rounded,
                    'مقدار',
                    widget.editMode
                        ? 'کیلوگرم' //{req!.unit == 'kg' ?عدد
                        : '${req?.estimatedWeight ?? 0} کیلوگرم',
                    controller: _weightController,
                  ),
                  const Divider(height: 22),
                  _row(
                    Icons.payments_rounded,
                    'مبلغ کل',
                    (req?.estimatedPrice == 0)
                        ? 'تایین نشده'
                        : '${formatPrice(req!.estimatedPrice ?? 0)} ریال',
                    highlight: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'فروشنده',
                    icon: Icons.person_rounded,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.person_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              req!.sellerName ?? "فروشنده",
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Colors.black,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: AppColors.accent,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '${(seller?.ratingAvg ?? 0).toStringAsFixed(1)} (${faNum('${seller?.ratingCount ?? 0}')} نظر)',
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                                if (seller?.isVerified == true) ...[
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.verified_rounded,
                                    size: 14,
                                    color: AppColors.info,
                                  ),
                                  const Text(
                                    ' تأیید‌شده',
                                    style: TextStyle(
                                      color: AppColors.info,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'آدرس و موقعیت',
                    icon: Icons.location_on_rounded,
                  ),
                  const SizedBox(height: 12),
                  ...req?.address
                          .mapIndexed((i, value) => _locationCard(i, value))
                          .toList() ??
                      [],
                  SizedBox(height: 12),
                  widget.editMode
                      ? ElevatedButton(
                          onPressed: addNewAddress,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text("اضافه کردن ادرس جدید"),
                              SizedBox(width: 4),
                              Icon(Icons.add, size: 24),
                            ],
                          ),
                        )
                      : SizedBox.shrink(),
                  if (req!.note?.isNotEmpty ?? false) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'توضیحات:',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      req!.note!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 4),
            req?.offers.isEmpty ?? true
                ? SizedBox.shrink()
                : AppCard(
                    child: Column(
                      children: [
                        const SectionHeader(
                          title: 'پیشنهادات',
                          icon: Icons.receipt_rounded,
                        ),
                        ...req?.offers.mapIndexed(
                              (i, o) =>
                                  _offerCard(o, i != req!.offers.length - 1),
                            ) ??
                            [],
                      ],
                    ),
                  ),
            const SizedBox(height: 24),
            widget.editMode
                ? OutlinedButton(
                    onPressed: _submit,
                    child: Center(child: Text('تایید ویرایش')),
                  )
                : SizedBox.shrink(),
            const SizedBox(height: 24),
            if (canBuy)
              GradientButton(
                label: 'ثبت درخواست خرید',
                icon: Icons.shopping_cart_checkout_rounded,
                onPressed: () => _placeOffer(context, app, req!),
              )
            else if (isBuyer && req!.status != 'open')
              _infoBox('این درخواست در حال حاضر در دسترس نیست.')
            else if (isOwner)
              _infoBox(
                'این آگهی متعلق به شماست. وضعیت سفارش را در بخش سفارش‌ها پیگیری کنید.',
              )
            else
              _infoBox('فقط خریداران می‌توانند درخواست خرید ثبت کنند.'),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Future<void> _placeOffer(
    BuildContext context,
    AppState app,
    RecycleRequest req,
  ) async {
    var price = req.estimatedPrice;
    var weight = req.estimatedWeight;
    final controller = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStatem) {
          return AlertDialog(
            title: const Text(
              'ثبت درخواست خرید',
              style: TextStyle(color: AppColors.primaryDark),
            ),
            content: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.7,
              ),
              child: SingleChildScrollView(
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text.rich(
                        TextSpan(
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.black,
                            letterSpacing: -0.1,
                          ),
                          children: [
                            TextSpan(text: 'آیا مطمئن هستید می‌خواهید برای '),
                            TextSpan(
                              text: "«${req!.items.first.categoryName}",
                              style: TextStyle(
                                fontSize: 18,
                                letterSpacing: 0.3,
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextSpan(
                              text: req.items.first.categoryIcon,
                              style: GoogleFonts.notoColorEmoji(
                                fontSize: 24,
                                letterSpacing: 0.3,
                              ),
                            ),
                            TextSpan(
                              text: '${req.items.first.subCategoryName}»',
                              style: TextStyle(
                                fontSize: 18,
                                letterSpacing: 0.3,
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextSpan(
                              text: ' به مبلغ ',
                              style: TextStyle(
                                fontSize: 18,
                                letterSpacing: 0.3,
                                color: Colors.black,
                              ),
                            ),
                            TextSpan(
                              text: formatPrice(price ?? 0),
                              style: TextStyle(
                                fontSize: 18,
                                color: AppColors.info,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextSpan(
                              text: ' ریال درخواست خرید ثبت کنید؟',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.right,
                      ),
                      SizedBox(
                        height: 42,
                        child: TextField(
                          onChanged: (e) {
                            setStatem(() {
                              price = num.tryParse(e);
                            });
                          },
                          decoration: InputDecoration(
                            hintText: "مبلغ پیشنهادی به فروشنده",
                            hintStyle: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 12,
                            ),
                          ),
                          style: TextStyle(color: Colors.black),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      SizedBox(height: 12),
                      SizedBox(
                        height: 42,
                        child: TextField(
                          onChanged: (e) {
                            setStatem(() {
                              weight = num.tryParse(e);
                            });
                          },
                          decoration: InputDecoration(
                            hintText: "وزن درخواستی به فروشنده",
                            hintStyle: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 12,
                            ),
                          ),
                          style: TextStyle(color: Colors.black),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      SizedBox(height: 12),
                      TextField(
                        controller: controller,
                        decoration: InputDecoration(
                          hintText: "توضیحات اضافه برای فروشنده",
                          hintStyle: TextStyle(color: Colors.grey.shade400),
                        ),
                        maxLines: 2,
                        style: TextStyle(color: Colors.black),
                      ),
                      SizedBox(height: 12),
                      // Warning message
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.warning),
                        ),
                        child: Text(
                          '⚠️ پس از تأیید فروشنده، باید مبلغ را پرداخت کنید.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.warning,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx, false),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppColors.error),
                ),
                child: const Text(
                  'انصراف',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
              SizedBox(height: 4),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ButtonStyle(
                  textStyle: WidgetStatePropertyAll(
                    TextStyle(color: AppColors.primary),
                  ),
                ),
                child: const Text('تأیید'),
              ),
            ],
          );
        },
      ),
    );
    if (confirm != true) return;
    await RequestsService.instance.makeOffer(
      req.id,
      price: price ?? req.estimatedPrice ?? 0,
      weight: weight ?? req.estimatedWeight ?? 0,
      message: controller.text,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('درخواست خرید ثبت شد. منتظر تأیید فروشنده باشید.'),
        backgroundColor: AppColors.success,
      ),
    );
    Navigator.of(context).pop();
  }

  Widget _row(
    IconData icon,
    String label,
    String value, {
    bool highlight = false,
    TextEditingController? controller,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(color: AppColors.textMuted)),
        const Spacer(),
        controller != null
            ? Row(
                children: [
                  SizedBox(
                    width: 32,
                    height: 32,
                    child: TextField(
                      controller: controller,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        contentPadding: EdgeInsets.zero,
                        border: OutlineInputBorder(),
                      ),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: highlight
                            ? AppColors.primaryDark
                            : AppColors.text,
                      ),
                    ),
                  ),
                  SizedBox(width: 4),
                  Text(
                    value,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: highlight ? 16 : 14,
                      color: highlight ? AppColors.primaryDark : AppColors.text,
                    ),
                  ),
                ],
              )
            : Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: highlight ? 16 : 14,
                  color: highlight ? AppColors.primaryDark : AppColors.text,
                ),
              ),
      ],
    );
  }

  Widget _infoBox(String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.info,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.infoSoft),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _locationCard(int idx, String address) {
    if (widget.editMode) {
      return Stack(
        children: [
          Column(
            children: [
              TextField(
                controller: _address.isNotEmpty ? _address[idx] : null,
                minLines: 1,
                maxLines: 5,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Colors.black,
                  height: 2,
                ),
              ),
              if (req!.latitude.isNotEmpty && req!.longitude.isNotEmpty) ...[
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => handleMapDiag(context, idx),
                  child: Container(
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
                          'مختصات: ${faNum((req!.latitude.elementAtOrNull(idx) ?? 0).toStringAsFixed(4))}، ${faNum((req!.longitude.elementAtOrNull(idx) ?? 0).toStringAsFixed(4))}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          idx == 0
              ? SizedBox.shrink()
              : Positioned(
                  top: 0,
                  left: 0,
                  child: GestureDetector(
                    onTap: () => removeAddress(idx),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.red,
                      ),
                      child: Icon(Icons.remove, color: Colors.white, size: 16),
                    ),
                  ),
                ),
        ],
      );
    }
    return Column(
      children: [
        Text(
          address,
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.7,
            color: Colors.black,
          ),
        ),
        if (req!.latitude.isNotEmpty && req!.longitude.isNotEmpty) ...[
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
                  'مختصات: ${faNum((req!.latitude.elementAtOrNull(idx) ?? 0).toStringAsFixed(4))}، ${faNum((req!.longitude.elementAtOrNull(idx) ?? 0).toStringAsFixed(4))}',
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

  Widget _offerCard(RequestOffer offer, bool addDivider) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.person_rounded, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    offer.buyerName ?? "کاربر جدید",
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${(offer.buyerRating ?? 0).toStringAsFixed(1)} (${faNum('${offer.buyerRatingCount ?? 0}')} نظر)',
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.payment_outlined,
                      color: AppColors.primary,
                      size: 18,
                    ),
                    SizedBox(width: 2),
                    Text(
                      '${formatPrice(offer.price)} ریال',
                      style: const TextStyle(color: Colors.black, fontSize: 16),
                    ),
                  ],
                ),
                Divider(height: 4, thickness: 2, color: AppColors.textMuted),
                Row(
                  children: [
                    Icon(
                      Icons.scale_outlined,
                      color: AppColors.primary,
                      size: 18,
                    ),
                    SizedBox(width: 2),
                    Text(
                      '${formatPrice(offer.weight)} کلیوگرم',
                      style: const TextStyle(color: Colors.black, fontSize: 16),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Text(
              offer.message ?? 'همین حالا با خریدار صحبت کن',
              style: TextStyle(color: AppColors.textLight),
            ),
            Spacer(),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ChatScreen(offer: offer)),
              ),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Icon(
                  Icons.chat_bubble,
                  color: AppColors.primary,
                  size: 18,
                ),
              ),
            ),
            SizedBox(width: 4),
            GestureDetector(
              onTap: () => _rejectOffer(offer),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.errorSoft,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Icon(
                  Icons.close,
                  color: AppColors.error,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
        if (addDivider) Divider(height: 22),
      ],
    );
  }

  void _submit() async {
    req!.address = _address.map((f) => f.text).toSet();
    req!.address.remove("");
    req!.estimatedWeight =
        num.tryParse(_weightController!.text) ?? req!.estimatedWeight;
    req!.items.forEach((i) => i.unitWeight = req!.estimatedWeight ?? 0);
    try {
      final res = await RequestsService.instance.update(req!);
      setState(() {
        req = res;
      });
      if (!mounted) return;
      await Provider.of<AppState>(context, listen: false).updateRequest(req!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('درخواست جمع‌آوری با ویرایش ثبت شد ✅'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e, s) {
      print(e);
      print(s);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'خطای غیره منتظره رخ داد!',
            style: TextStyle(color: AppColors.errorSoft),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }
}
