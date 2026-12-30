import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/error_reporter.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';
import 'debug_log_screen.dart';
import 'login_screen.dart';
import 'wallet_screen.dart';
import 'verification_screen.dart';
import 'notifications_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final user = app.user;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('وارد نشده‌اید')));
    }
    final ratings = app.ratingsForMe();

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _header(context, app, user),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _walletCard(context, app, user),
                const SizedBox(height: 18),
                _statsRow(user),
                const SizedBox(height: 18),
                if (user.role == 'seller')
                  _verificationCard(context, app, user),
                if (user.role == 'seller') const SizedBox(height: 18),
                const SectionHeader(
                  title: 'تنظیمات حساب',
                  icon: Icons.settings_rounded,
                ),
                const SizedBox(height: 12),
                _menuTile(
                  icon: Icons.edit_rounded,
                  color: AppColors.primary,
                  title: 'ویرایش پروفایل',
                  subtitle: 'نام، آدرس و کد ملی',
                  onTap: () => _editProfile(context, app, user),
                ),
                _menuTile(
                  icon: Icons.account_balance_wallet_rounded,
                  color: AppColors.accentDark,
                  title: 'کیف‌پول و تراکنش‌ها',
                  subtitle: '${formatPrice(app.balance)} ریال',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const WalletScreen()),
                  ),
                ),
                _menuTile(
                  icon: Icons.notifications_rounded,
                  color: AppColors.info,
                  title: 'اعلان‌ها',
                  subtitle: app.unread > 0
                      ? '${faNum('${app.unread}')} اعلان خوانده‌نشده'
                      : 'همه اعلان‌ها خوانده شده',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const SectionHeader(
                  title: 'نظرات و امتیازها',
                  icon: Icons.star_rounded,
                ),
                const SizedBox(height: 12),
                _ratingsBlock(user, ratings),
                const SizedBox(height: 22),
                _logoutButton(context, app),
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    'نمکی پلاس • نسخه ۲٫۰',
                    style: TextStyle(
                      color: AppColors.textLight,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Header ----------
  Widget _header(BuildContext context, AppState app, AppUser user) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.heroGradient),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
          child: Column(
            children: [
              Row(
                children: [
                  const Text(
                    'پروفایل',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  const _DebugLogButton(),
                  const SizedBox(width: 8),
                  const NotifBellInline(),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.5),
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        user.name.isNotEmpty ? user.name[0] : '؟',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                user.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (user.isVerified) ...[
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.verified_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          faNum(user.phone),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            user.role == 'seller' ? 'فروشنده' : 'خریدار',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Wallet card (embedded in profile) ----------
  Widget _walletCard(BuildContext context, AppState app, AppUser user) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.sm,
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: AppColors.accentGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'موجودی کیف‌پول',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          formatPrice(app.balance),
                          style: const TextStyle(
                            fontSize: 22,
                            color: Colors.black,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'ریال',
                          style: TextStyle(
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
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: GradientButton(
              label: 'کیف‌پول و برداشت وجه',
              icon: Icons.arrow_back_rounded,
              height: 48,
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const WalletScreen())),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Stats row ----------
  Widget _statsRow(AppUser user) {
    return Row(
      children: [
        _stat(
          faNum('${user.completedOrders}'),
          'سفارش موفق',
          Icons.check_circle_rounded,
          AppColors.success,
        ),
        const SizedBox(width: 12),
        _stat(
          user.ratingCount == 0
              ? '—'
              : faNum(user.ratingAvg.toStringAsFixed(1)),
          'امتیاز',
          Icons.star_rounded,
          AppColors.accentDark,
        ),
        const SizedBox(width: 12),
        _stat(
          faNum('${user.ratingCount}'),
          'نظر دریافتی',
          Icons.reviews_rounded,
          AppColors.info,
        ),
      ],
    );
  }

  Widget _stat(String value, String label, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.md),
          boxShadow: AppShadows.sm,
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Verification card ----------
  Widget _verificationCard(BuildContext context, AppState app, AppUser user) {
    if (user.isVerified) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.successSoft,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.verified_user_rounded,
              color: AppColors.success,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'حساب احراز هویت‌شده',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'کد ملی: ${faNum(user.nationalId ?? '—')}',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.gpp_maybe_rounded,
            color: AppColors.warning,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'احراز هویت نشده',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                const Text(
                  'برای ثبت درخواست، احراز هویت لازم است.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const VerificationScreen()),
            ),
            child: const Text('احراز'),
          ),
        ],
      ),
    );
  }

  // ---------- Menu tile ----------
  Widget _menuTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textLight),
          ],
        ),
      ),
    );
  }

  // ---------- Ratings ----------
  Widget _ratingsBlock(AppUser user, List<Rating> ratings) {
    if (ratings.isEmpty) {
      return AppCard(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: const [
            Icon(Icons.star_border_rounded, color: AppColors.textLight),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'هنوز نظری دریافت نکرده‌اید.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      children: ratings.map((r) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ...List.generate(
                      5,
                      (i) => Icon(
                        i < r.stars
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: AppColors.accentDark,
                        size: 18,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _timeAgo(r.createdAt),
                      style: const TextStyle(
                        color: AppColors.textLight,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                if (r.comment.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    r.comment,
                    style: const TextStyle(fontSize: 13, height: 1.6),
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ---------- Logout ----------
  Widget _logoutButton(BuildContext context, AppState app) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: const BorderSide(color: AppColors.error, width: 1.3),
          minimumSize: const Size.fromHeight(52),
        ),
        icon: const Icon(Icons.logout_rounded),
        label: const Text('خروج از حساب'),
        onPressed: () async {
          try {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text(
                  'خروج از حساب',
                  style: TextStyle(color: Colors.black),
                ),
                content: const Text(
                  'آیا از خروج اطمینان دارید؟',
                  style: TextStyle(color: Colors.black),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('انصراف'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.error,
                    ),
                    child: const Text('خروج'),
                  ),
                ],
              ),
            );
            if (ok != true) return;
            await app.logout();
            if (!context.mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          } catch (e, s) {
            ErrorReporter.instance.reportError(
              e,
              stackTrace: s,
              context: 'ProfileScreen: logout',
            );
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('خطا در خروج از حساب: $e'),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
      ),
    );
  }

  // ---------- Edit profile ----------
  void _editProfile(BuildContext context, AppState app, AppUser user) {
    final name = TextEditingController(text: user.name);
    final address = TextEditingController(text: user.address ?? '');
    final nid = TextEditingController(text: user.nationalId ?? '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'ویرایش پروفایل',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: name,
              style: const TextStyle(
                fontSize: 18,
                color: Colors.black,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
              decoration: const InputDecoration(
                labelText: 'نام و نام خانوادگی *',
                prefixIcon: Icon(Icons.person_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nid,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              style: const TextStyle(
                fontSize: 18,
                color: Colors.black,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
              decoration: const InputDecoration(
                labelText: 'کد ملی',
                prefixIcon: Icon(Icons.badge_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: address,
              maxLines: 2,
              style: const TextStyle(
                fontSize: 18,
                color: Colors.black,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
              decoration: const InputDecoration(
                labelText: 'آدرس',
                prefixIcon: Icon(Icons.location_on_rounded),
              ),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: 'ذخیره تغییرات',
              icon: Icons.save_rounded,
              onPressed: () async {
                if (name.text.trim().length < 3) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('نام باید حداقل ۳ حرف باشد'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx);
                try {
                  await app.updateProfile(
                    name: name.text.trim(),
                    address: address.text.trim(),
                    nationalId: nid.text.trim().isEmpty
                        ? null
                        : nid.text.trim(),
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('پروفایل به‌روزرسانی شد ✅'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                } catch (e, s) {
                  ErrorReporter.instance.reportError(
                    e,
                    stackTrace: s,
                    context: 'ProfileScreen: updateProfile',
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('خطا در به‌روزرسانی پروفایل: $e'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  String _timeAgo(String iso) {
    final d = DateTime.tryParse(iso);
    if (d == null) return '';
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'همین حالا';
    if (diff.inHours < 1) return faNum('${diff.inMinutes} دقیقه پیش');
    if (diff.inDays < 1) return faNum('${diff.inHours} ساعت پیش');
    return faNum('${diff.inDays} روز پیش');
  }
}

/// Debug icon that opens the error/HTTP log viewer. It shows a badge with the
/// number of captured errors and failed responses.
class _DebugLogButton extends StatelessWidget {
  const _DebugLogButton();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ErrorReporter.instance,
      builder: (context, _) {
        final count = ErrorReporter.instance.errorCount;
        return Tooltip(
          message:
              'گزارش خطا و لاگ شبکه${count > 0 ? ' (${faNum('$count')} خطا)' : ''}',
          child: GestureDetector(
            key: const Key('profile_debug_button'),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const DebugLogScreen())),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.bug_report_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                if (count > 0)
                  Positioned(
                    top: -4,
                    left: -4,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      child: Text(
                        faNum(count > 99 ? '99+' : '$count'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Lightweight notification bell for the profile header (does not depend on
/// HomeScreen's NotifBell so it can be reused independently).
class NotifBellInline extends StatelessWidget {
  const NotifBellInline({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NotificationsScreen()),
          ),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.notifications_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
        if (app.unread > 0)
          Positioned(
            top: -4,
            left: -4,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              child: Text(
                faNum('${app.unread}'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
