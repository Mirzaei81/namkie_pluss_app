import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:namaki_plus/models/recycle_request.dart';
import 'package:namaki_plus/screens/chat_screen.dart';
import 'package:namaki_plus/services/map_service.dart';
import 'package:namaki_plus/services/requests_service.dart';
import 'package:namaki_plus/utils.dart';
import 'package:namaki_plus/widget/image_picker_widget.dart';
import 'package:provider/provider.dart';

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
  final FocusNode _focusNode = FocusNode();
  TextEditingController? _weightController;
  final ImageProgressController _progressController = ImageProgressController();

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

  List<Either<File, String>> _images = [];
  List<String> _uploadedFileUrls = [];
  ImagePicker _picker = ImagePicker();
  Future<void> _pickImage(int index, OverlayOptions option) async {
    if (option == OverlayOptions.remove) {
      if (_images[index].isRight) {
        unawaited(RequestsService.instance.removePhoto(_images[index].right));
      }
      setState(() {
        _images.removeAt(index);
      });
      return;
    }
    final i = _images.length;
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        final file = File(image.path);
        setState(() {
          if (option == OverlayOptions.edit) {
            _images[index] = Left(file);
            _progressController.updateProgress(0, index);
          } else {
            _images.add(Left(file));
            _progressController.addProgress(0);
          }
        });
        final fileSize = await file.length();
        try {
          await RequestsService.instance.upload(file, (prog) {
            final data = jsonDecode(prog) as Map<String, dynamic>;
            if (data.containsKey("url")) {
              if (option == OverlayOptions.edit) {
                setState(() => _uploadedFileUrls[index] = "");
              } else {
                setState(() => _uploadedFileUrls.add(""));
              }
            } else {
              _progressController.updateProgress(
                data["chunkIndex"] / (data["chunkSize"] / fileSize),
                i,
              );
            }
          });
          final url = "test";
          if (option == OverlayOptions.edit) {
            setState(() => _uploadedFileUrls[index] = url);
          } else {
            setState(() => _uploadedFileUrls.add(url));
          }
        } catch (e, st) {
          debugPrint(e.toString());
          debugPrint(st.toString());
          setState(() {
            _images.removeAt(i);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.error,
              content: Text(
                'خطا در ارسال: $e',
                style: TextStyle(color: AppColors.errorSoft),
              ),
            ),
          );
        }
      }
    } catch (e) {
      print(e);
    }
  }

  void _load() async {
    try {
      var request = await RequestsService.instance.get(widget.requestId);
      final images = _images;
      final uploadedFileUrls = _uploadedFileUrls;

      for (var p in request!.photos) {
        images.add(Right(p));
        _progressController.addProgress(1);
        uploadedFileUrls.add(p);
      }
      setState(() {
        _images = images;
        _uploadedFileUrls = uploadedFileUrls;
      });
      final address = request.address.toList();
      if (!Provider.of<AppState>(context, listen: false).isBuyer) {
        setState(() {
          _weightController = TextEditingController(
            text: (request.estimatedWeight ?? 0).toString(),
          );
          _focusNode.addListener(() {
            if (_focusNode.hasFocus) {
              _weightController!.selection = TextSelection(
                baseOffset: 0,
                extentOffset: _weightController!.text.length,
              );
            }
          });
        });
      }
      setState(() {
        req = request;
        size = req!.address.length;
        address.asMap().forEach((index, value) {
          _address[index].text = value;
        });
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
    var loading = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStated) => AlertDialog(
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
                if (loading) return;
                setStated(() => loading = true);
                await RequestsService.instance.rejectOffer(
                  widget.requestId,
                  offer.id,
                );
                setState(() {
                  req?.offers.removeWhere((o) => o.id == offer.id);
                });
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('با موفقیت درخواست رد شد ✅!'),
                    backgroundColor: AppColors.success,
                  ),
                );
                Navigator.of(context).pop();
              },
              child: loading
                  ? SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : const Text('ثبت'),
            ),
          ],
        ),
      ),
    );
  }

  void _acceptOffer(RequestOffer offer) {
    var loading = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStated) => AlertDialog(
          title: const Text(
            'قبول کردن پیشنهاد',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'آیا مطمئنید که درخواست ${offer.buyerName} را به قیمت: ${offer.price} وزن: ${offer.weight} در ادرس: ${offer.address} قبول کنید',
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
                if (loading) return;
                setStated(() => loading = true);
                await RequestsService.instance.acceptOffer(
                  widget.requestId,
                  offer.id,
                );
                setState(() {
                  req?.offers.removeWhere((o) => o.id == offer.id);
                });
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('با موفقیت درخواست قبول شد ✅!'),
                    backgroundColor: AppColors.success,
                  ),
                );
                _load();
                Navigator.of(context).pop();
              },
              child: loading
                  ? SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : const Text('ثبت'),
            ),
          ],
        ),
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
                    node: _focusNode,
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
            if (req?.status == "accepted") ...[
              SizedBox(height: 16),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(
                      title: 'خریدار',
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
                                req!.buyerName ?? 'خریدار',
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
                                    '${(req?.buyerRatingAverge ?? 0).toStringAsFixed(1)} (${faNum('${req?.buyerRatingCount ?? 0}')} نظر)',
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
                  ],
                ),
              ),
            ],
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
                  for (int i = 0; i < size; i++)
                    _locationCard(i, _address[i].text),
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
            (!widget.editMode && _images.isEmpty)
                ? SizedBox.shrink()
                : ImageUploadWidget(
                    images: _images,
                    onUploadMore: (i, m) {
                      widget.editMode ? _pickImage(i, m) : {};
                    },
                    controller: _progressController,
                    editMode: widget.editMode,
                  ),

            const SizedBox(height: 4),
            (req?.offers.isEmpty ?? true) || (req?.status != "open")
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
            else if (isBuyer && req?.status == "accepted")
              GradientButton(
                label: 'پرداخت',
                icon: Icons.shopping_cart_checkout_rounded,
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("پیاده سازی نشده است"),
                    backgroundColor: AppColors.error,
                  ),
                ),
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
    var address = req.address.first;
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
                      DropdownButton<String>(
                        value: address,
                        hint: Text('ادرس مورد نظر'),
                        isExpanded: true, // Takes full width
                        icon: Icon(Icons.arrow_drop_down),
                        elevation: 16,
                        style: TextStyle(color: Colors.black, fontSize: 16),
                        onChanged: (String? newValue) {
                          setStatem(() {
                            address = newValue ?? req.address.first;
                          });
                        },
                        items: req.address.map<DropdownMenuItem<String>>((
                          String value,
                        ) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                        selectedItemBuilder: (context) =>
                            req.address.map<Widget>((String value) {
                              return Container(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  value,
                                  maxLines: 1, // Only selected item has 2 lines
                                  overflow: TextOverflow.ellipsis,
                                  softWrap: true,
                                ),
                              );
                            }).toList(),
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
      address: address,
      message: controller.text,
    );
    _load();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('درخواست خرید ثبت شد. منتظر تأیید فروشنده باشید.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Widget _row(
    IconData icon,
    String label,
    String value, {
    bool highlight = false,
    TextEditingController? controller,
    FocusNode? node,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(color: AppColors.textMuted)),
        const Spacer(),
        widget.editMode && controller != null
            ? Row(
                children: [
                  SizedBox(
                    width: 32,
                    height: 32,
                    child: TextField(
                      controller: controller,
                      focusNode: node,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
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
    bool isBuyer = context.read<AppState>().isBuyer;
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
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Icon(Icons.location_on_rounded, size: 12),
            Expanded(
              child: Text(
                offer.address,
                softWrap: true,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.7,
                  color: Colors.black,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Text(
              offer.message ??
                  'همین حالا با ${isBuyer ? "فروشنده" : "خریدار"} صحبت کن',
              style: TextStyle(fontSize: 12, color: AppColors.textLight),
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
              onTap: () => makeTicket(
                context,
                onSuccess: (ticket) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'تیکت با موفقیت به شماره ${ticket.id} ثبت شد ✅',
                      ),
                      backgroundColor: AppColors.success,
                    ),
                  );
                },
                reportOnly: true,
                initalsubject:
                    'گزارش کاربر ${isBuyer ? req!.sellerName : offer.buyerName}',
              ),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.warningSoft,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Icon(
                  Icons.report,
                  color: AppColors.warning,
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
        isBuyer
            ? SizedBox.shrink()
            : GestureDetector(
                onTap: () => _acceptOffer(offer),
                child: Container(
                  margin: EdgeInsets.symmetric(vertical: 12),
                  padding: EdgeInsets.all(6),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(child: const Text("قبول کردن درخواست")),
                ),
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
          content: Text('درخواست جمع‌آوری  ویرایش  شد ✅'),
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
