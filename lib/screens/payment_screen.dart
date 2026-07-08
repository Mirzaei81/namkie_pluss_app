import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';

class PaymentScreen extends StatefulWidget {
  final String orderId;
  const PaymentScreen({super.key, required this.orderId});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _card = TextEditingController(text: '6037 9912 3456 7890');
  final _cvv = TextEditingController(text: '123');
  final _exp = TextEditingController(text: '04/07');
  final _pin = TextEditingController();
  bool _processing = false;
  bool _done = false;

  @override
  void dispose() {
    _card.dispose();
    _cvv.dispose();
    _exp.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    if (_pin.text.trim().length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('رمز دوم (پویا) را وارد کنید'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    setState(() => _processing = true);
    final app = context.read<AppState>();
    await Future.delayed(const Duration(seconds: 2));
    final order = app.store.orderById(widget.orderId);
    if (order != null) await app.payOrder(order);
    if (!mounted) return;
    setState(() {
      _processing = false;
      _done = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final order = app.store.orderById(widget.orderId);
    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('پرداخت')),
        body: const Center(child: Text('سفارش یافت نشد')),
      );
    }

    if (_done) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.heroGradient),
          child: SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 110,
                    height: 110,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: AppColors.success,
                      size: 70,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'پرداخت موفق',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${formatPrice(order.amount)} ریال',
                    style: const TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 40),
                    child: Text(
                      'مبلغ پرداختی نزد نمکی پلاس امانت می‌ماند و پس از تأیید دریافت کالا، به فروشنده پرداخت می‌شود.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        height: 1.7,
                      ),
                    ),
                  ),
                  const SizedBox(height: 36),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primaryDark,
                        ),
                        child: const Text('بازگشت به سفارش‌ها'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('درگاه پرداخت امن')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // amount card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Column(
                children: [
                  const Text(
                    'مبلغ قابل پرداخت',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${formatPrice(order.amount)} ریال',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'بابت: ${order.categoryName}',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text('اطلاعات کارت بانکی', style: _label),
            const SizedBox(height: 10),
            TextField(
              controller: _card,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                fontSize: 18,
                color: Colors.black,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
              decoration: const InputDecoration(
                labelText: 'شماره کارت',
                prefixIcon: Icon(Icons.credit_card_rounded),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _exp,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                    decoration: const InputDecoration(labelText: 'تاریخ انقضا'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _cvv,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                    decoration: const InputDecoration(labelText: 'CVV2'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pin,
              keyboardType: TextInputType.number,
              obscureText: true,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(8),
              ],
              style: const TextStyle(
                fontSize: 18,
                color: Colors.black,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
              decoration: const InputDecoration(
                labelText: 'رمز دوم (پویا)',
                prefixIcon: Icon(Icons.lock_rounded),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.infoSoft,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                children: const [
                  Icon(Icons.lock_rounded, size: 16, color: AppColors.info),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'این یک درگاه نمایشی است. اطلاعات واقعی کارت وارد نکنید.',
                      style: TextStyle(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            GradientButton(
              label: 'پرداخت ${formatPrice(order.amount)} ریال',
              icon: Icons.lock_rounded,
              loading: _processing,
              onPressed: _processing ? null : _pay,
            ),
          ],
        ),
      ),
    );
  }

  static const _label = TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5);
}
