import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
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
  int _tab = 0; // 0 active, 1 completed

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final all = app.myOrders();
    final active = all
        .where((o) => o.status != 'completed' && o.status != 'rejected')
        .toList();
    final done = all
        .where((o) => o.status == 'completed' || o.status == 'rejected')
        .toList();
    final list = _tab == 0 ? active : done;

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
                _tabBtn(0, 'جاری', active.length),
                const SizedBox(width: 10),
                _tabBtn(1, 'تکمیل/لغو شده', done.length),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: _tab == 0 ? 'سفارش جاری ندارید' : 'سابقه‌ای نیست',
                    subtitle: 'سفارش‌های شما اینجا نمایش داده می‌شوند.',
                  )
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => app.refresh(),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: list.length,
                      itemBuilder: (context, i) => _OrderCard(order: list[i]),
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
          child: Text(
            '$label (${faNum('$count')})',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: selected ? Colors.white : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final isSeller = app.user?.id == order.sellerId;
    final counter = isSeller ? order.buyerName : order.sellerName;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                      order.categoryEmoji,
                      style: const TextStyle(fontSize: 26),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.categoryName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${isSeller ? 'خریدار' : 'فروشنده'}: $counter',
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
                    '${formatPrice(order.amount)} ریال',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${faNum(order.weight.toString())} ${order.unit == 'kg' ? 'کیلو' : 'عدد'}',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _statusHint(isSeller),
            const SizedBox(height: 12),
            _actions(context, app, isSeller),
          ],
        ),
      ),
    );
  }

  Widget _statusHint(bool isSeller) {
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
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        color: AppColors.textMuted,
        height: 1.6,
      ),
    );
  }

  Widget _actions(BuildContext context, AppState app, bool isSeller) {
    final buttons = <Widget>[];

    if (order.status == 'pending_seller' && isSeller) {
      buttons.add(
        Expanded(
          child: GradientButton(
            label: 'تأیید درخواست',
            icon: Icons.check_rounded,
            height: 46,
            onPressed: () async {
              final m = ScaffoldMessenger.of(context);
              await app.approveOrder(order);
              m.showSnackBar(
                const SnackBar(
                  content: Text('درخواست تأیید شد. به خریدار اطلاع داده شد.'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
          ),
        ),
      );
      buttons.add(const SizedBox(width: 10));
      buttons.add(
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () async {
              final m = ScaffoldMessenger.of(context);
              await app.rejectOrder(order);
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
        ),
      );
    } else if (order.status == 'approved' && !isSeller) {
      buttons.add(
        Expanded(
          child: GradientButton(
            label: 'پرداخت مبلغ',
            icon: Icons.credit_card_rounded,
            height: 46,
            gradient: AppColors.accentGradient,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PaymentScreen(orderId: order.id),
              ),
            ),
          ),
        ),
      );
    } else if (order.status == 'paid' && isSeller) {
      buttons.add(
        Expanded(
          child: GradientButton(
            label: 'کالا را تحویل دادم',
            icon: Icons.local_shipping_rounded,
            height: 46,
            onPressed: () async {
              final m = ScaffoldMessenger.of(context);
              await app.markDelivered(order);
              m.showSnackBar(
                const SnackBar(
                  content: Text('تحویل ثبت شد. منتظر تأیید خریدار.'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
          ),
        ),
      );
    } else if (order.status == 'delivered' && !isSeller) {
      buttons.add(
        Expanded(
          child: GradientButton(
            label: 'بله، دریافت کردم',
            icon: Icons.check_circle_rounded,
            height: 46,
            onPressed: () async {
              await app.confirmReceipt(order);
              if (!context.mounted) return;
              _snack(context, 'سفارش تکمیل شد. مبلغ به فروشنده پرداخت شد.');
              _askRating(context, app);
            },
          ),
        ),
      );
      buttons.add(const SizedBox(width: 10));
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
      final rated = isSeller ? order.sellerRated : order.buyerRated;
      if (!rated) {
        buttons.add(
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _askRating(context, app),
              icon: const Icon(Icons.star_rounded, size: 18),
              label: Text('امتیاز به ${isSeller ? 'خریدار' : 'فروشنده'}'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
              ),
            ),
          ),
        );
      } else {
        buttons.add(
          Expanded(
            child: Container(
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
          ),
        );
      }
    } else {
      return const SizedBox.shrink();
    }

    return Row(children: buttons);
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
              await app.reportProblem(order, ctrl.text.trim());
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
                await app.rate(order, stars, comment.text.trim());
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
      default:
        label = status;
        color = AppColors.textMuted;
        bg = AppColors.bgAlt;
    }
    return StatusPill(label: label, color: color, bg: bg);
  }
}
