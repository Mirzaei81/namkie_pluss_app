import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:namaki_plus/config/api_config.dart';
import 'package:namaki_plus/models/recycle_request.dart';
import 'package:namaki_plus/screens/chat_screen.dart';
import 'package:namaki_plus/services/api_client.dart';
import 'package:namaki_plus/services/error_reporter.dart';
import 'package:namaki_plus/services/map_service.dart';
import 'package:namaki_plus/services/requests_service.dart';
import 'package:namaki_plus/services/seen_offers_service.dart';
import 'package:namaki_plus/utils.dart';
import 'package:namaki_plus/widget/image_picker_widget.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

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

enum _PaymentMethod { direct, wallet }

class _RequestDetailScreenState extends State<RequestDetailScreen> {
  bool _loading = true;
  bool _paying = false;
  bool _completing = false;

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
            } catch (e, s) {
              ErrorReporter.instance.reportError(
                e,
                stackTrace: s,
                context: 'RequestDetailScreen: requestAddress',
              );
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
          ErrorReporter.instance.reportError(
            e,
            stackTrace: st,
            context: 'RequestDetailScreen: upload image',
          );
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
    } catch (e, st) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: st,
        context: 'RequestDetailScreen: pick/upload image',
      );
      print(e);
    }
  }

  Future<void> _load() async {
    try {
      var request = await RequestsService.instance.get(widget.requestId);
      if (!mounted) return;
      if (request != null && request.offers.isNotEmpty) {
        await SeenOffersService.instance.markOffersSeen(
          request.id,
          request.offers.map((o) => o.id),
        );
      }
      if (!mounted) return;
      print(request?.toJson());
      // Keep unsaved local images/progress while rebuilding server photos
      // from scratch, so reloading does not duplicate the photo list.
      final pendingImages = <Either<File, String>>[];
      final pendingUrls = <String>[];
      final pendingProgress = <double>[];
      final currentProgress = _progressController.progress.value;
      for (var i = 0; i < _images.length; i++) {
        if (_images[i].isLeft) {
          pendingImages.add(_images[i]);
          if (i < _uploadedFileUrls.length) {
            pendingUrls.add(_uploadedFileUrls[i]);
          }
          pendingProgress.add(
            i < currentProgress.length ? currentProgress[i] : 0,
          );
        }
      }

      final photos = request!.photos.toSet().toList();
      final images = <Either<File, String>>[
        ...photos.map<Either<File, String>>((p) => Right(p)),
        ...pendingImages,
      ];
      final uploadedFileUrls = <String>[...photos, ...pendingUrls];
      _progressController.progress.value = <double>[
        ...List<double>.filled(photos.length, 1),
        ...pendingProgress,
      ];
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
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'RequestDetailScreen: loadRequest',
      );
      print(s);
      print(e);
    }
    if (mounted) {
      setState(() {
        _loading = false;
      });
    }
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

  Future<void> _complete() async {
    if (_completing) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'تکمیل درخواست',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'آیا مطمئنید که محصول را دریافت کرده‌اید؟ پس از تأیید، درخواست تکمیل شده و مبلغ به فروشنده پرداخت می‌شود.',
          style: TextStyle(fontSize: 14, color: Colors.black, height: 1.7),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'انصراف',
              style: TextStyle(color: AppColors.error),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأیید'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _completing) return;

    setState(() => _completing = true);
    try {
      await RequestsService.instance.complete(widget.requestId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('درخواست با موفقیت تکمیل شد ✅'),
          backgroundColor: AppColors.success,
        ),
      );
      await _load();
    } on ApiException catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'RequestDetailScreen: completeRequest',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
      );
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'RequestDetailScreen: completeRequest',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در تکمیل درخواست: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _completing = false);
      }
    }
  }

  Future<void> _startPayment(AppState app) async {
    final current = req;
    if (current == null || _paying) return;

    RequestOffer? acceptedOffer;
    for (final o in current.offers) {
      if (o.status == 'accepted') {
        acceptedOffer = o;
        break;
      }
    }
    acceptedOffer ??= current.offers.isNotEmpty ? current.offers.first : null;

    if (acceptedOffer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('پیشنهاد پذیرفته‌شده‌ای برای این درخواست یافت نشد'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final price = acceptedOffer.price > 0
        ? acceptedOffer.price
        : (current.estimatedPrice ?? current.finalPrice ?? 0);
    if (price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('مبلغ پرداخت معتبر نیست'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (!app.walletLoaded) {
      await app.loadWallet();
    }
    if (!mounted) return;

    final method = await showDialog<_PaymentMethod>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'روش پرداخت',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'مبلغ قابل پرداخت: ${formatPrice(price)} ریال',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 12),
            _paymentOption(
              icon: Icons.credit_card_rounded,
              title: 'پرداخت مستقیم',
              subtitle: 'پرداخت کامل مبلغ از طریق درگاه بانکی',
              onTap: () => Navigator.pop(ctx, _PaymentMethod.direct),
            ),
            const SizedBox(height: 8),
            _paymentOption(
              icon: Icons.account_balance_wallet_rounded,
              title: 'پرداخت از کیف پول',
              subtitle: 'موجودی کیف پول: ${formatPrice(app.balance)} ریال',
              onTap: () => Navigator.pop(ctx, _PaymentMethod.wallet),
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
        ],
      ),
    );
    if (method == null || !mounted) return;

    if (method == _PaymentMethod.direct) {
      await _purchase(acceptedOffer.id, useWallet: false);
      return;
    }

    final walletBalance = app.balance;
    if (walletBalance >= price) {
      final confirmed = await _confirmWalletFullPayment(price, walletBalance);
      if (confirmed != true || !mounted) return;
      await _purchase(acceptedOffer.id, useWallet: true);
    } else {
      final offset = price - walletBalance;
      final confirmed = await _confirmWalletOffsetPayment(
        price: price,
        walletBalance: walletBalance,
        offset: offset,
      );
      if (confirmed != true || !mounted) return;
      await _purchase(acceptedOffer.id, useWallet: true);
    }
  }

  Widget _paymentOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.divider),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _confirmWalletFullPayment(num price, num balance) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'پرداخت از کیف پول',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'مبلغ ${formatPrice(price)} ریال از موجودی کیف پول شما (${formatPrice(balance)} ریال) کسر می‌شود. آیا تأیید می‌کنید؟',
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black,
            height: 1.7,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'انصراف',
              style: TextStyle(color: AppColors.error),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأیید و پرداخت'),
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirmWalletOffsetPayment({
    required num price,
    required num walletBalance,
    required num offset,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'کسری موجودی کیف پول',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _paymentSummaryRow('مبلغ کل', '${formatPrice(price)} ریال'),
            const SizedBox(height: 8),
            _paymentSummaryRow(
              'موجودی کیف پول',
              '${formatPrice(walletBalance)} ریال',
            ),
            const Divider(height: 20),
            _paymentSummaryRow(
              'مبلغ قابل پرداخت از درگاه',
              '${formatPrice(offset)} ریال',
              highlight: true,
            ),
            const SizedBox(height: 12),
            Text(
              'موجودی کیف پول برای پرداخت کامل کافی نیست. مبلغ ${formatPrice(walletBalance)} ریال از کیف پول شما و مابقی به مبلغ ${formatPrice(offset)} ریال از طریق درگاه بانکی پرداخت می‌شود. آیا تأیید می‌کنید؟',
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black,
                height: 1.7,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'انصراف',
              style: TextStyle(color: AppColors.error),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأیید و ادامه'),
          ),
        ],
      ),
    );
  }

  Widget _paymentSummaryRow(
    String label,
    String value, {
    bool highlight = false,
  }) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
            fontSize: highlight ? 14 : 13,
            color: highlight ? AppColors.primaryDark : Colors.black,
          ),
        ),
      ],
    );
  }

  Future<void> _purchase(String offerId, {required bool useWallet}) async {
    if (_paying) return;
    setState(() => _paying = true);
    try {
      final result = await RequestsService.instance.purchase(
        widget.requestId,
        offerId: offerId,
        useWallet: useWallet,
        description: useWallet
            ? "شارژ کیف پول"
            : "پرداخت مستقیم برای ${req!.sellerName}-${req!.items.first.categoryName} (${req!.offers.first.price} تومان)",
      );
      if (!mounted) return;

      if (result.hasPayUrl) {
        final launched = await launchUrl(
          Uri.parse(result.payUrl!),
          mode: LaunchMode.externalApplication,
        );
        if (!mounted) return;
        if (!launched) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('خطا در باز کردن درگاه پرداخت: ${result.payUrl}'),
              backgroundColor: AppColors.error,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('در حال انتقال به درگاه پرداخت...'),
              backgroundColor: AppColors.info,
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('پرداخت از کیف پول با موفقیت انجام شد ✅'),
            backgroundColor: AppColors.success,
          ),
        );
      }

      final app = context.read<AppState>();
      await app.loadWallet();
      await _load();
    } on ApiException catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'RequestDetailScreen: payRequest',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
      );
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'RequestDetailScreen: payRequest',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در انجام پرداخت: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _paying = false);
      }
    }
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
    final showContactInfo = ApiConfig.validStatus.contains(req!.status);
    final sellerPhone = req!.sellerPhone?.trim() ?? '';
    final buyerPhone = req!.buyerPhone?.trim() ?? '';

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
                        req!.items.isEmpty
                            ? "U"
                            : req!.items.first.categoryIcon,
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
                          req!.items.isEmpty
                              ? "U"
                              : req!.items.first.categoryName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          req!.items.isEmpty
                              ? "U"
                              : req!.items.first.subCategoryName,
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
                            if (isBuyer &&
                                showContactInfo &&
                                sellerPhone.isNotEmpty)
                              _phoneRow(sellerPhone),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (showContactInfo) ...[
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
                              if (!isBuyer && buyerPhone.isNotEmpty)
                                _phoneRow(buyerPhone),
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
                    _locationCard(i, _address[i].text, req?.status ?? ''),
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
                              (i, o) => _offerCard(
                                o,
                                i != req!.offers.length - 1,
                                req!.status,
                              ),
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
            if (req != null && req!.offers.isNotEmpty) ...[
              GradientButton(
                label: ' ارتباط با ${isBuyer ? "فروشنده" : "خریدار"}',
                icon: Icons.chat_bubble,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(offer: req!.offers.first),
                  ),
                ),
              ),
              SizedBox(height: 12),
            ],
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
                loading: _paying,
                onPressed: _paying ? null : () => _startPayment(app),
              )
            else if (isBuyer && req!.status == 'purchase')
              GradientButton(
                label: 'محصول دریافت شد',
                icon: Icons.shopping_cart_checkout_rounded,
                loading: _completing,
                onPressed: _completing ? null : _complete,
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
                              final locs = value.split(ApiConfig.delimeter);
                              return Container(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  locs
                                      .take(
                                        (max(
                                          2,
                                          locs.length - 4,
                                        )).clamp(0, locs.length),
                                      )
                                      .join(),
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

  Widget _phoneRow(String phone) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          const Icon(Icons.phone_rounded, size: 14, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            faNum(phone),
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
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

  Future<void> _copyAddress(String address) async {
    if (address.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: address));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('آدرس کپی شد ✅'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _openRoute(double? lat, double? lng) async {
    if (lat == null || lng == null) return;
    final webUrl = 'https://nshn.ir/?lat=$lat&lng=$lng';
    final url = Platform.isAndroid
        ? 'intent://nshn.ir/?lat=$lat&lng=$lng#Intent;scheme=http;package=org.rajman.neshan.traffic.tehran.navigator;S.browser_fallback_url=$webUrl;end'
        : webUrl;
    try {
      final launched = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!launched && Platform.isAndroid) {
        await launchUrl(
          Uri.parse(webUrl),
          mode: LaunchMode.externalApplication,
        );
      }
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'RequestDetailScreen: launchPaymentUrl',
      );
      if (Platform.isAndroid) {
        await launchUrl(
          Uri.parse(webUrl),
          mode: LaunchMode.externalApplication,
        );
      }
    }
  }

  Widget _copyAddressButton(VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(
          Icons.copy_rounded,
          size: 16,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _locationCard(int idx, String address, String status) {
    final isBuyer = context.watch<AppState>().isBuyer;
    final locs = address.split(ApiConfig.delimeter);

    if (widget.editMode) {
      return Stack(
        children: [
          Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _address.isNotEmpty ? _address[idx] : null,
                      minLines: 1,
                      maxLines: 5,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Colors.black,
                        height: 2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _copyAddressButton(() => _copyAddress(_address[idx].text)),
                ],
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
    final showFullAddress = !isBuyer || ApiConfig.validStatus.contains(status);
    final displayAddress = showFullAddress
        ? address
        : locs.take((max(2, locs.length - 1)).clamp(0, locs.length)).join();
    final lat = req!.latitude.elementAtOrNull(idx);
    final lng = req!.longitude.elementAtOrNull(idx);
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                displayAddress,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.7,
                  color: Colors.black,
                ),
              ),
            ),
            const SizedBox(width: 8),
            _copyAddressButton(() => _copyAddress(displayAddress)),
          ],
        ),
        if (lat != null &&
            lng != null &&
            req!.latitude.isNotEmpty &&
            req!.longitude.isNotEmpty &&
            (!isBuyer || ApiConfig.validStatus.contains(status))) ...[
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => _openRoute(lat, lng),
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
                  Expanded(
                    child: Text(
                      'مختصات: ${faNum(lat.toStringAsFixed(4))}، ${faNum(lng.toStringAsFixed(4))}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.open_in_new_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _offerCard(RequestOffer offer, bool addDivider, String status) {
    bool isBuyer = context.read<AppState>().isBuyer;
    final locs = offer.address.split(ApiConfig.delimeter);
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
                (!isBuyer || ApiConfig.validStatus.contains(status))
                    ? offer.address
                    : locs
                          .take((max(2, locs.length - 1)).clamp(0, locs.length))
                          .join(),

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
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'RequestDetailScreen: updateRequest',
      );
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
