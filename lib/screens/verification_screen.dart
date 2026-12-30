import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/error_reporter.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final _name = TextEditingController();
  final _nationalId = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final u = context.read<AppState>().user;
    _name.text = u?.name ?? '';
    _phone.text = u?.phone ?? '';
    _nationalId.text = u?.nationalId ?? '';
    _address.text = u?.address ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _nationalId.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  bool _validNationalId(String code) {
    if (!RegExp(r'^\d{10}$').hasMatch(code)) return false;
    final check = int.parse(code[9]);
    var sum = 0;
    for (var i = 0; i < 9; i++) {
      sum += int.parse(code[i]) * (10 - i);
    }
    final r = sum % 11;
    return (r < 2 && check == r) || (r >= 2 && check == 11 - r);
  }

  Future<void> _submit() async {
    final app = context.read<AppState>();
    final u = app.user!;
    if (_name.text.trim().length < 3) {
      setState(() => _error = 'نام و نام خانوادگی را کامل وارد کنید');
      return;
    }
    if (!_validNationalId(_nationalId.text.trim())) {
      setState(() => _error = 'کد ملی نامعتبر است');
      return;
    }
    if (_phone.text.trim() != u.phone) {
      setState(
        () => _error = 'شماره تماس باید همان شماره ثبت‌نام (${u.phone}) باشد',
      );
      return;
    }
    if (_address.text.trim().length < 8) {
      setState(() => _error = 'آدرس را کامل وارد کنید');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await app.verifySeller(
        name: _name.text.trim(),
        nationalId: _nationalId.text.trim(),
        address: _address.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('احراز هویت با موفقیت انجام شد ✅'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'VerificationScreen: verifySeller',
      );
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در ثبت احراز هویت: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('احراز هویت فروشنده')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.info,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: const [
                  Icon(Icons.shield_rounded, color: AppColors.infoSoft),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'برای ثبت آگهی و دریافت وجه، احراز هویت الزامی است. اطلاعات شما محرمانه نگهداری می‌شود.',
                      style: TextStyle(fontSize: 12.5, height: 1.6),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text('نام و نام خانوادگی *', style: _label),
            const SizedBox(height: 8),
            TextField(
              controller: _name,
              style: const TextStyle(
                fontSize: 18,
                color: Colors.black,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.person_rounded),
                hintText: 'مطابق کارت ملی',
              ),
            ),
            const SizedBox(height: 16),
            const Text('کد ملی *', style: _label),
            const SizedBox(height: 8),
            TextField(
              controller: _nationalId,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                color: Colors.black,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.badge_rounded),
                hintText: '۱۰ رقم',
              ),
            ),
            const SizedBox(height: 16),
            const Text('شماره تماس (شماره ثبت‌نام) *', style: _label),
            const SizedBox(height: 8),
            TextField(
              controller: _phone,
              readOnly: true,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                color: Colors.black,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.phone_iphone_rounded),
                fillColor: AppColors.bgAlt,
                filled: true,
              ),
            ),
            const SizedBox(height: 16),
            const Text('آدرس کامل *', style: _label),
            const SizedBox(height: 8),
            TextField(
              controller: _address,
              maxLines: 2,
              style: const TextStyle(
                fontSize: 18,
                color: Colors.black,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.location_on_rounded),
                hintText: 'استان، شهر، خیابان، پلاک',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
            const SizedBox(height: 24),
            GradientButton(
              label: 'تأیید و احراز هویت',
              icon: Icons.verified_rounded,
              loading: _loading,
              onPressed: _loading ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }

  static const _label = TextStyle(
    fontWeight: FontWeight.w700,
    fontSize: 13.5,
    color: Colors.black,
  );
}
