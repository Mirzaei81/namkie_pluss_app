import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:namaki_plus/config/api_config.dart';
import 'package:namaki_plus/models/category.dart';
import 'package:namaki_plus/utils.dart';
import 'package:namaki_plus/models/recycle_request.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';
import 'home_screen.dart';
import 'active_requests_screen.dart';
import 'request_detail_screen.dart';
import 'verification_screen.dart';

class DashboardTab extends StatelessWidget {
  final void Function(int) onGoTab;
  const DashboardTab({super.key, required this.onGoTab});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final isBuyer = app.isBuyer;
    final user = app.user;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => app.refresh(),
      child: CustomScrollView(
        slivers: [
          // Hero header
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              decoration: const BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.person_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'سلام 👋',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user?.name ?? 'کاربر',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _roleBadge(isBuyer),
                        const SizedBox(width: 6),
                        const NotifBell(),
                      ],
                    ),
                    const SizedBox(height: 18),
                    // verification banner for seller
                    if (!isBuyer && user?.isVerified != true)
                      _verifyBanner(context),
                    if (!isBuyer && user?.isVerified != true)
                      const SizedBox(height: 14),
                    _statRow(app.balance, user),
                  ],
                ),
              ),
            ),
          ),

          // Quick actions
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: _actionCard(
                      gradient: AppColors.heroGradient,
                      icon: isBuyer
                          ? Icons.storefront_rounded
                          : Icons.add_box_rounded,
                      title: isBuyer ? 'بازار درخواست‌ها' : 'ثبت درخواست جدید',
                      subtitle: isBuyer
                          ? 'درخواست‌های جمع‌آوری'
                          : 'ضایعاتت رو بفروش',
                      onTap: () => onGoTab(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _actionCard(
                      gradient: AppColors.tealGradient,
                      icon: Icons.receipt_long_rounded,
                      title: 'سفارش‌های من',
                      subtitle: 'پیگیری وضعیت',
                      onTap: () => onGoTab(1),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Active requests entry (for everyone)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            sliver: SliverToBoxAdapter(
              child: AppCard(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ActiveRequestsScreen(),
                  ),
                ),
                color: AppColors.accent,
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.accentSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.bolt_rounded,
                        color: Colors.amber,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'درخواست‌های فعال',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${faNum('${app.activeRequests.length}')} درخواست در انتظار خریدار',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_left_rounded,
                      color: AppColors.accentDark,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Recent requests section (role-based)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
            sliver: SliverToBoxAdapter(
              child: SectionHeader(
                title: isBuyer
                    ? 'درخواست‌های خرید اخیر'
                    : 'درخواست‌های فروش اخیر',
                icon: Icons.history_rounded,
              ),
            ),
          ),
          _recentList(context, app, isBuyer),

          // Categories
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
            sliver: SliverToBoxAdapter(
              child: SectionHeader(
                title: 'دسته‌های قابل بازیافت',
                icon: Icons.category_rounded,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.5,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) => _categoryCard(app.categories[i]),
                childCount: app.categories.length,
              ),
            ),
          ),

          // Eco banner
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(child: _ecoBanner()),
          ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 8)),
        ],
      ),
    );
  }

  Widget _recentList(BuildContext context, AppState app, bool isBuyer) {
    final List<RecycleRequest> items = app.mine.take(4).toList();

    if (items.isEmpty) {
      return SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverToBoxAdapter(
          child: AppCard(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Column(
                children: [
                  Icon(
                    isBuyer ? Icons.storefront_outlined : Icons.inbox_outlined,
                    size: 40,
                    color: AppColors.textLight,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isBuyer
                        ? 'فعلاً درخواستی در بازار نیست'
                        : 'هنوز درخواستی ثبت نکرده‌اید',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, i) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _RequestCard(req: items[i], showAction: isBuyer),
          ),
          childCount: items.length,
        ),
      ),
    );
  }

  Widget _verifyBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.verified_user_outlined, color: Colors.white),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'برای ثبت درخواست باید احراز هویت کنید',
              style: TextStyle(color: Colors.white, fontSize: 12.5),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const VerificationScreen()),
            ),
            style: TextButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primaryDark,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            ),
            child: const Text('احراز هویت'),
          ),
        ],
      ),
    );
  }

  Widget _roleBadge(bool isBuyer) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        children: [
          Icon(
            isBuyer ? Icons.local_shipping_rounded : Icons.recycling_rounded,
            color: Colors.white,
            size: 14,
          ),
          const SizedBox(width: 5),
          Text(
            isBuyer ? 'خریدار' : 'فروشنده',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statRow(num balance, AppUser? u) {
    return Row(
      children: [
        _stat(
          'کیف‌پول',
          '${formatPrice(balance)} ریال',
          Icons.account_balance_wallet_rounded,
        ),
        const SizedBox(width: 12),
        _stat(
          'تکمیل‌شده',
          faNum('${u?.completedOrders ?? 0}'),
          Icons.check_circle_rounded,
        ),
        const SizedBox(width: 12),
        _stat(
          'امتیاز',
          (u?.ratingAvg ?? 0).toStringAsFixed(1),
          Icons.star_rounded,
        ),
      ],
    );
  }

  Widget _stat(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionCard({
    required Gradient gradient,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: AppShadows.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 14.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(color: Colors.white70, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryCard(Category c) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                c.icon,
                style: GoogleFonts.notoColorEmoji(fontSize: 24),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  c.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        formatPrice(c.basePrice),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    Text(
                      ' / ${c.unit == 'kg' ? 'کیلو' : 'عدد'}',
                      style: const TextStyle(
                        color: AppColors.textLight,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ecoBanner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [
            AppColors.primary,
            AppColors.primaryLight.withValues(alpha: 0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.eco_rounded,
              color: AppColors.primary,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'هر کیلو بازیافت، یک قدم تا زمینی پاک‌تر',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                SizedBox(height: 4),
                Text(
                  'با هر معامله در حفظ محیط‌زیست سهیم می‌شوید',
                  style: TextStyle(color: AppColors.text, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Reusable request card
class _RequestCard extends StatelessWidget {
  final RecycleRequest req;
  final bool showAction;
  const _RequestCard({required this.req, this.showAction = false});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => RequestDetailScreen(requestId: req.id),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                req.items.isEmpty ? 'نا معلوم' : req.items.first.categoryIcon,
                style: GoogleFonts.notoColorEmoji(fontSize: 24),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${(req.items.isEmpty ? "نا معلوم" : req.items.first.categoryName)} • ${(req.items.isEmpty ? "نا معلوم" : req.items.first.subCategoryName)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    statusPill(req.status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${faNum((req.estimatedWeight ?? 0).toString())} کیلو  • ${_getPrice(req)}',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: 13,
                      color: Colors.black,
                    ),
                    const SizedBox(width: 3),
                    _locationCard(0, req.address.first, req, context),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _getPrice(RecycleRequest req) {
  var offerValue = req.offers
      .map<num>((o) => o.price)
      .toList()
      .fold(0 as num, (a, b) => a > b ? a : b);

  var price = (req.estimatedPrice) ?? offerValue;
  if (price == 0) {
    return offerValue == 0 ? 'تایین نشده' : '${formatPrice(offerValue)} ریال';
  }
  return '${formatPrice(price)} ریال';
}

Widget _locationCard(
  int idx,
  String address,
  RecycleRequest req,
  BuildContext context,
) {
  final isBuyer = context.watch<AppState>().isBuyer;
  final locs = address.split(ApiConfig.delimeter);

  return Expanded(
    child: Column(
      children: [
        Text(
          (!isBuyer || ApiConfig.validStatus.contains(req.status))
              ? address
              : locs
                    .take((max(2, locs.length - 1)).clamp(0, locs.length))
                    .join(),
          softWrap: true,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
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
    ),
  );
}

Widget statusPill(String status) {
  late String label;
  late Color color;
  late Color bg;
  switch (status) {
    case 'open':
      label = 'باز';
      color = AppColors.success;
      bg = AppColors.successSoft;
      break;
    case 'reserved':
      label = 'رزرو';
      color = AppColors.warning;
      bg = AppColors.warningSoft;
      break;
    case 'approved':
      label = 'تأیید';
      color = AppColors.info;
      bg = AppColors.infoSoft;
      break;
    case 'accepted':
      label = 'تأیید توسط فروشنده';
      color = AppColors.info;
      bg = AppColors.infoSoft;
      break;
    case 'paid':
      label = 'پرداخت‌شده';
      color = AppColors.teal;
      bg = AppColors.tealSoft;
      break;
    case 'purchase':
      label = 'پرداخت‌شده';
      color = AppColors.teal;
      bg = AppColors.tealSoft;
      break;
    case 'completed':
      label = 'تکمیل';
      color = AppColors.primary;
      bg = AppColors.primarySoft;
      break;
    default:
      label = status;
      color = AppColors.textMuted;
      bg = AppColors.bgAlt;
  }
  return StatusPill(label: label, color: color, bg: bg);
}
