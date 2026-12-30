import 'package:flutter/material.dart';
import 'package:namaki_plus/models/recycle_request.dart';
import 'package:namaki_plus/screens/chat_screen.dart';
import 'package:namaki_plus/screens/request_detail_screen.dart';
import 'package:namaki_plus/services/requests_service.dart';
import 'package:namaki_plus/services/seen_offers_service.dart';
import 'package:namaki_plus/services/ticket_service.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../models/models.dart';
import '../services/error_reporter.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';
import 'payment_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  int _tab = 0; // 0 accepted/paid, 1 open requests, 2 completed
  Map<String, Set<String>> _seenOfferIds = {};
  bool _seenLoaded = false;
  bool _initialTabSet = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool _applyDefaultTab({bool requireLoaded = true}) {
    if (_initialTabSet || !mounted) return false;
    final state = Provider.of<AppState>(context, listen: false);
    if (requireLoaded && !state.mineLoaded) return false;
    final hasInProgress = state.mine.any(
      (o) => o.status == 'accepted' || o.status == 'paid',
    );
    _tab = hasInProgress ? 0 : 1;
    _initialTabSet = true;
    return true;
  }

  Future<void> _load() async {
    final state = Provider.of<AppState>(context, listen: false);
    if (state.mine.isEmpty && !state.mineLoaded) {
      try {
        await state.loadMineRequests();
      } catch (e, s) {
        ErrorReporter.instance.reportError(
          e,
          stackTrace: s,
          context: 'OrdersScreen: loadMineRequests',
        );
        // Fall through so the default tab can still be chosen.
      }
      if (!mounted) return;
      if (_applyDefaultTab(requireLoaded: false)) {
        setState(() {});
      }
    } else {
      _applyDefaultTab();
    }
    await _refreshSeenOfferIds();
  }

  Future<void> _refreshSeenOfferIds() async {
    final state = Provider.of<AppState>(context, listen: false);
    final seen = await SeenOffersService.instance.seenForRequests(
      state.mine.map((o) => o.id),
    );
    if (!mounted) return;
    setState(() {
      _seenOfferIds = seen;
      _seenLoaded = true;
    });
  }

  void _rmRequest(BuildContext context, RecycleRequest req) {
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
              'آیا مطمئنید که سفارش ${req.items.first.categoryName} را حذف کنید',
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
              await RequestsService.instance.remove(req.id);
              // Ensure state update happens before navigation
              await Future.microtask(() {
                if (mounted) {
                  context.read<AppState>().removeRequest(req.id);
                }
              });
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('با موفقیت درخواست حذف شد ✅!'),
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
    final app = Provider.of<AppState>(context);
    final inProgress = app.mine
        .where((o) => o.status == 'accepted' || o.status == 'paid')
        .toList();
    final openRequests = app.mine
        .where((o) => !ApiConfig.validStatus.contains(o.status))
        .toList();
    final completed = app.mine.where((o) => o.status == 'completed').toList();
    final list = _tab == 0
        ? inProgress
        : _tab == 1
        ? openRequests
        : completed;

    return Scaffold(
      appBar: AppBar(
        title: const Text('سفارش‌های من'),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _tabBtn(0, 'در حال پردازش', inProgress.length),
                const SizedBox(width: 8),
                _tabBtn(1, 'درخواست باز', openRequests.length),
                const SizedBox(width: 8),
                _tabBtn(2, 'تکمیل شده', completed.length),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => _load(),
              child: list.isEmpty
                  ? !app.reqLoaded
                        ? Center(child: CircularProgressIndicator())
                        : EmptyState(
                            icon: Icons.receipt_long_rounded,
                            title: _tab == 0
                                ? 'سفارش در حال پردازشی ندارید'
                                : _tab == 1
                                ? 'درخواست بازی ندارید'
                                : 'سفارش تکمیل‌شده‌ای ندارید',
                            subtitle: 'سفارش‌های شما اینجا نمایش داده می‌شوند.',
                          )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: list.length,
                      itemBuilder: (context, i) {
                        final order = list[i];
                        final seen =
                            _seenOfferIds[order.id] ?? const <String>{};
                        final newOffersCount = _seenLoaded
                            ? order.offers
                                  .where(
                                    (o) =>
                                        o.id.isNotEmpty && !seen.contains(o.id),
                                  )
                                  .length
                            : 0;
                        return _OrderCard(
                          order: order,
                          newOffersCount: newOffersCount,
                          onSeenChanged: _refreshSeenOfferIds,
                          callback: (RecycleRequest req) {
                            _rmRequest(context, req);
                          },
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabBtn(int idx, String label, int count) {
    final selected = _tab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = idx),
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.divider,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$label (${faNum('$count')})',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                  color: selected ? Colors.white : AppColors.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final RecycleRequest order;
  final Function callback;
  final int newOffersCount;
  final VoidCallback onSeenChanged;
  const _OrderCard({
    required this.order,
    required this.callback,
    required this.newOffersCount,
    required this.onSeenChanged,
  });

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final isSeller = app.user?.id == order.sellerId;
    final counter = isSeller
        ? order.sellerName
        : order.buyerName ?? 'در انتظار مشتری';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        onTap: () async {
          await SeenOffersService.instance.markOffersSeen(
            order.id,
            order.offers.map((o) => o.id),
          );
          if (!context.mounted) return;
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  RequestDetailScreen(requestId: order.id, editMode: false),
            ),
          );
          onSeenChanged();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          order.items.isEmpty
                              ? "t"
                              : order.items.first.categoryIcon,
                          style: const TextStyle(fontSize: 26),
                        ),
                      ),
                    ),
                    if (newOffersCount > 0)
                      Positioned(
                        top: -6,
                        right: -6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          constraints: const BoxConstraints(
                            minWidth: 20,
                            minHeight: 20,
                          ),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.error,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: Text(
                            faNum('$newOffersCount'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.items.isEmpty
                            ? "t"
                            : order.items.first.categoryName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 2),
                      isSeller && counter == null
                          ? SizedBox.shrink()
                          : Text(
                              '${isSeller ? 'فروشنده' : 'خریدار'}: $counter ',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                    ],
                  ),
                ),
                _statusPill(order.status),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.bgAlt,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.payments_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _getPrice(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    //TODO
                    order.estimatedWeight == null
                        ? "تایین نشده"
                        : '${faNum(order.estimatedWeight.toString())} ${'کیلو'}',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            ..._statusHint(isSeller),
            ..._actions(context, app, order, isSeller),
          ],
        ),
      ),
    );
  }

  List<Widget> _statusHint(bool isSeller) {
    String text;
    switch (order.status) {
      case 'pending_seller':
        text = isSeller
            ? 'یک خریدار درخواست خرید داده است. تأیید یا رد کنید.'
            : 'در انتظار تأیید فروشنده...';
        break;
      case 'approved':
        text = isSeller
            ? 'تأیید شد. منتظر پرداخت خریدار باشید.'
            : 'تأیید شد! لطفاً مبلغ را پرداخت کنید.';
        break;
      case 'paid':
        text = isSeller
            ? 'پرداخت انجام شد. کالا را تحویل دهید و «تحویل دادم» را بزنید.'
            : 'پرداخت موفق. منتظر تحویل کالا توسط فروشنده باشید.';
        break;
      case 'delivered':
        text = isSeller
            ? 'منتظر تأیید دریافت توسط خریدار (تأیید خودکار پس از ۲۴ ساعت).'
            : 'آیا سفارش خود را دریافت کردید؟';
        break;
      case 'disputed':
        text = 'این سفارش در حال بررسی توسط پشتیبانی است.';
        break;
      case 'completed':
        text = 'سفارش با موفقیت تکمیل شد. 🎉';
        break;
      case 'rejected':
        text = 'این درخواست رد شده است.';
        break;
      default:
        text = '';
    }
    return text.isEmpty
        ? [SizedBox.shrink()]
        : [
            const SizedBox(height: 8),
            Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
                height: 1.6,
              ),
            ),
          ];
  }

  List<Widget> _actions(
    BuildContext context,
    AppState app,
    RecycleRequest req,
    bool isSeller,
  ) {
    final buttons = List<Widget>.empty(growable: true);

    if (order.status == 'pending' && isSeller) {
      buttons.add(
        GradientButton(
          label: 'تأیید درخواست',
          icon: Icons.check_rounded,
          height: 46,
          onPressed: () async {
            final m = ScaffoldMessenger.of(context);
            await RequestsService.instance.accept(order.id);
            m.showSnackBar(
              const SnackBar(
                content: Text('درخواست تأیید شد. به خریدار اطلاع داده شد.'),
                backgroundColor: AppColors.success,
              ),
            );
          },
        ),
      );
      buttons.add(const SizedBox(height: 10));
      buttons.add(
        OutlinedButton.icon(
          onPressed: () async {
            final m = ScaffoldMessenger.of(context);
            //TODo Handle Reject
            // await app.rejectOrder(order);
            m.showSnackBar(
              const SnackBar(
                content: Text('درخواست رد شد.'),
                backgroundColor: AppColors.success,
              ),
            );
          },
          icon: const Icon(Icons.close_rounded, size: 18),
          label: const Text('رد'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.error,
            side: const BorderSide(color: AppColors.error),
            minimumSize: const Size.fromHeight(46),
          ),
        ),
      );
    } else if (order.status == 'approved' && !isSeller) {
      buttons.add(
        GradientButton(
          label: 'پرداخت مبلغ',
          icon: Icons.credit_card_rounded,
          height: 46,
          gradient: AppColors.accentGradient,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => PaymentScreen(orderId: order.id)),
          ),
        ),
      );
    } else if (order.status == 'paid' && isSeller) {
      buttons.add(
        GradientButton(
          label: 'کالا را تحویل دادم',
          icon: Icons.local_shipping_rounded,
          height: 46,
          onPressed: () async {
            final m = ScaffoldMessenger.of(context);
            await RequestsService.instance.delivered(order.id);
            m.showSnackBar(
              const SnackBar(
                content: Text('تحویل ثبت شد. منتظر تأیید خریدار.'),
                backgroundColor: AppColors.success,
              ),
            );
          },
        ),
      );
    } else if (order.status == 'delivered' && !isSeller) {
      buttons.add(
        GradientButton(
          label: 'بله، دریافت کردم',
          icon: Icons.check_circle_rounded,
          height: 46,
          onPressed: () async {
            await RequestsService.instance.complete(order.id);
            if (!context.mounted) return;
            _snack(context, 'سفارش تکمیل شد. مبلغ به فروشنده پرداخت شد.');
            _askRating(context, app);
          },
        ),
      );
      buttons.add(const SizedBox(height: 10));
      buttons.add(
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _reportProblem(context, app),
            icon: const Icon(Icons.report_problem_rounded, size: 18),
            label: const Text('خیر'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.warning,
              side: const BorderSide(color: AppColors.warning),
              minimumSize: const Size.fromHeight(46),
            ),
          ),
        ),
      );
    } else if (order.status == 'completed') {
      final rated = isSeller ? order.sellerRatingCount : order.buyerRatingCount;
      if (rated != 0) {
        buttons.add(
          OutlinedButton.icon(
            onPressed: () => _askRating(context, app),
            icon: const Icon(Icons.star_rounded, size: 18),
            label: Text('امتیاز به ${isSeller ? 'خریدار' : 'فروشنده'}'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
            ),
          ),
        );
      } else {
        buttons.add(
          Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.successSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Text(
              'امتیاز ثبت شد ✓',
              style: TextStyle(
                color: AppColors.success,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      }
    } else {
      if (isSeller) {
        buttons.add(
          OutlinedButton.icon(
            onPressed: () async {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      RequestDetailScreen(requestId: order.id, editMode: true),
                ),
              );
            },
            icon: const Icon(Icons.edit, size: 18),
            label: Text('ویرایش  سفارش'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
            ),
          ),
        );
        buttons.add(const SizedBox(height: 10));
        buttons.add(
          OutlinedButton.icon(
            onPressed: () async {
              callback(req);
            },
            icon: const Icon(Icons.delete, size: 18, color: AppColors.error),
            label: Text('حذف سفارش', style: TextStyle(color: AppColors.error)),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
              overlayColor: AppColors.error,
              textStyle: TextStyle(color: AppColors.error),
              side: const BorderSide(
                width: 2.0,
                color: AppColors.error, // Your desired border color
              ),
            ),
          ),
        );
      } else {
        buttons.add(
          OutlinedButton.icon(
            onPressed: () async {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ChatScreen(offer: order.offers.first),
                ),
              );
            },
            icon: const Icon(
              Icons.chat_bubble,
              size: 18,
              color: AppColors.primary,
            ),
            label: Text(
              'گفت و گو با ${isSeller ? "خریدار" : "فروشنده"}',
              style: TextStyle(color: AppColors.primary),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
              overlayColor: AppColors.primary,
              textStyle: TextStyle(color: AppColors.primary),
              side: const BorderSide(
                width: 2.0,
                color: AppColors.primary, // Your desired border color
              ),
            ),
          ),
        );
      }
    }
    if (buttons.isNotEmpty) {
      buttons.insert(0, const SizedBox(height: 12));
    }
    return buttons;
  }

  void _reportProblem(BuildContext context, AppState app) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('گزارش مشکل'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'لطفاً دلیل عدم دریافت یا مشکل سفارش را بنویسید:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'شرح مشکل...'),
              style: const TextStyle(
                fontSize: 18,
                color: Colors.black,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().length < 5) return;
              Navigator.pop(ctx);
              await TicketService.instance.createTicket(
                title: 'گزارش کاربر از کالا: ${order.id}',
                description: ctrl.text.trim(),
              );
              if (!context.mounted) return;
              _snack(
                context,
                'مشکل ثبت شد و تیکت پشتیبانی ایجاد شد. کارشناسان بررسی می‌کنند.',
              );
            },
            child: const Text('ثبت تیکت'),
          ),
        ],
      ),
    );
  }

  void _askRating(BuildContext context, AppState app) {
    int stars = 5;
    final comment = TextEditingController();
    final isSeller = app.user?.id == order.sellerId;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: Text('امتیاز به ${isSeller ? 'خریدار' : 'فروشنده'}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  return IconButton(
                    onPressed: () => setSt(() => stars = i + 1),
                    icon: Icon(
                      i < stars
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: AppColors.accent,
                      size: 34,
                    ),
                  );
                }),
              ),
              TextField(
                controller: comment,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'نظر شما (اختیاری)',
                ),
                style: const TextStyle(
                  fontSize: 18,
                  color: Colors.black,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('بعداً'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await RequestsService.instance.rate(
                  order.id,
                  stars: stars,
                  comment: comment.text.trim(),
                );
                if (!context.mounted) return;
                _snack(context, 'امتیاز شما ثبت شد. سپاسگزاریم!');
              },
              child: const Text('ثبت امتیاز'),
            ),
          ],
        ),
      ),
    );
  }

  void _snack(BuildContext context, String m) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(m), backgroundColor: AppColors.success),
    );
  }

  Widget _statusPill(String status) {
    String label;
    Color color, bg;
    switch (status) {
      case 'pending_seller':
        label = 'در انتظار تأیید';
        color = AppColors.warning;
        bg = AppColors.warningSoft;
        break;
      case 'approved':
        label = 'منتظر پرداخت';
        color = AppColors.info;
        bg = AppColors.infoSoft;
        break;
      case 'paid':
        label = 'پرداخت‌شده';
        color = AppColors.teal;
        bg = AppColors.tealSoft;
        break;

      case 'accepted':
        label = 'پذیرفته‌شده';
        color = AppColors.teal;
        bg = AppColors.tealSoft;
        break;
      case 'delivered':
        label = 'تحویل‌شده';
        color = AppColors.accentDark;
        bg = AppColors.accentSoft;
        break;
      case 'disputed':
        label = 'بررسی مشکل';
        color = AppColors.error;
        bg = AppColors.errorSoft;
        break;
      case 'completed':
        label = 'تکمیل‌شده';
        color = AppColors.primary;
        bg = AppColors.primarySoft;
        break;
      case 'rejected':
        label = 'رد‌شده';
        color = AppColors.error;
        bg = AppColors.errorSoft;
        break;
      case 'open':
        label = 'باز';
        color = AppColors.primaryDarker;
        bg = AppColors.primarySoft;
        break;
      default:
        label = status;
        color = AppColors.textMuted;
        bg = AppColors.bgAlt;
    }
    return StatusPill(label: label, color: color, bg: bg);
  }

  String _getPrice() {
    var offerValue = order.offers
        .map<num>((o) => o.price)
        .toList()
        .fold(0 as num, (a, b) => a > b ? a : b);

    var price = (order.estimatedPrice) ?? offerValue;
    if (price == 0) {
      return offerValue == 0 ? 'تایین نشده' : '${formatPrice(offerValue)} ریال';
    }
    return '${formatPrice(price)} ریال';
  }
}
