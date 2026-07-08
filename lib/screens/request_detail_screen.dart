import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';
import 'dashboard_tab.dart';

class RequestDetailScreen extends StatelessWidget {
  final String requestId;
  const RequestDetailScreen({super.key, required this.requestId});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final req = app.store.requestById(requestId);
    if (req == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('جزئیات درخواست')),
        body: const EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'درخواست یافت نشد'),
      );
    }
    final isBuyer = app.isBuyer;
    final isOwner = app.user?.id == req.sellerId;
    final canBuy = isBuyer && req.status == 'open';
    final seller = app.store.userById(req.sellerId);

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
                        child: Text(req.categoryEmoji,
                            style: const TextStyle(fontSize: 34))),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(req.categoryName,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 18)),
                        const SizedBox(height: 4),
                        Text(req.subtype,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 13)),
                      ],
                    ),
                  ),
                  statusPill(req.status),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // info rows
            AppCard(
              child: Column(
                children: [
                  _row(Icons.scale_rounded, 'مقدار',
                      '${faNum(req.weight.toString())} ${req.unit == 'kg' ? 'کیلوگرم' : 'عدد'}'),
                  const Divider(height: 22),
                  _row(Icons.sell_rounded, 'قیمت واحد',
                      '${formatPrice(req.pricePerUnit)} ریال'),
                  const Divider(height: 22),
                  _row(Icons.payments_rounded, 'مبلغ کل',
                      '${formatPrice(req.totalPrice)} ریال',
                      highlight: true),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                      title: 'فروشنده', icon: Icons.person_rounded),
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
                        child: const Icon(Icons.person_rounded,
                            color: AppColors.primary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(req.sellerName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14)),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(Icons.star_rounded,
                                    size: 14, color: AppColors.accent),
                                const SizedBox(width: 3),
                                Text(
                                    '${(seller?.ratingAvg ?? 0).toStringAsFixed(1)} (${faNum('${seller?.ratingCount ?? 0}')} نظر)',
                                    style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 12)),
                                if (seller?.isVerified == true) ...[
                                  const SizedBox(width: 8),
                                  const Icon(Icons.verified_rounded,
                                      size: 14, color: AppColors.info),
                                  const Text(' تأیید‌شده',
                                      style: TextStyle(
                                          color: AppColors.info,
                                          fontSize: 11)),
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
                      icon: Icons.location_on_rounded),
                  const SizedBox(height: 12),
                  Text(req.address,
                      style: const TextStyle(fontSize: 13.5, height: 1.7)),
                  if (req.lat != null && req.lng != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.bgAlt,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.my_location_rounded,
                              size: 16, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Text(
                              'مختصات: ${faNum(req.lat!.toStringAsFixed(4))}، ${faNum(req.lng!.toStringAsFixed(4))}',
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                  ],
                  if (req.note.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text('توضیحات:',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(req.note,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textMuted)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (canBuy)
              GradientButton(
                label: 'ثبت درخواست خرید',
                icon: Icons.shopping_cart_checkout_rounded,
                onPressed: () => _placeOffer(context, app, req),
              )
            else if (isBuyer && req.status != 'open')
              _infoBox('این درخواست در حال حاضر در دسترس نیست.')
            else if (isOwner)
              _infoBox('این آگهی متعلق به شماست. وضعیت سفارش را در بخش سفارش‌ها پیگیری کنید.')
            else
              _infoBox('فقط خریداران می‌توانند درخواست خرید ثبت کنند.'),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Future<void> _placeOffer(
      BuildContext context, AppState app, CollectionRequest req) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ثبت درخواست خرید'),
        content: Text(
            'آیا مطمئن هستید می‌خواهید برای «${req.categoryName} - ${req.subtype}» به مبلغ ${formatPrice(req.totalPrice)} ریال درخواست خرید ثبت کنید؟\n\nپس از تأیید فروشنده، باید مبلغ را پرداخت کنید.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('تأیید')),
        ],
      ),
    );
    if (confirm != true) return;
    await app.placeOffer(req);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('درخواست خرید ثبت شد. منتظر تأیید فروشنده باشید.'),
        backgroundColor: AppColors.success));
    Navigator.of(context).pop();
  }

  Widget _row(IconData icon, String label, String value,
      {bool highlight = false}) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(color: AppColors.textMuted)),
        const Spacer(),
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: highlight ? 16 : 14,
                color: highlight ? AppColors.primaryDark : AppColors.text)),
      ],
    );
  }

  Widget _infoBox(String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.infoSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.info),
          const SizedBox(width: 10),
          Expanded(
              child: Text(text,
                  style: const TextStyle(fontSize: 13, height: 1.6))),
        ],
      ),
    );
  }
}
