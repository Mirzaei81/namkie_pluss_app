import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namaki_plus/config/api_config.dart';
import 'package:namaki_plus/services/api_client.dart';
import 'package:namaki_plus/services/auth_service.dart';
import 'package:namaki_plus/services/error_reporter.dart';
import 'package:namaki_plus/services/local_store.dart';
import 'package:otp_autofill/otp_autofill.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/gestures.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();

  late OTPInteractor _otpInteractor;
  late OTPTextEditController controller;
  final scaffoldKey = GlobalKey();

  String? _requestId;
  bool _otpSent = false;
  bool _loading = false;
  bool _ok = true;
  String? _demoCode;
  String? _error;
  String _role = 'seller';
  @override
  void initState() {
    _otpInteractor = OTPInteractor();
    _otpInteractor
        .getAppSignature()
        .then((value) => print('signature - $value'))
        .catchError((Object e, StackTrace s) {
          ErrorReporter.instance.reportError(
            e,
            stackTrace: s,
            context: 'LoginScreen: getAppSignature',
          );
        });
    super.initState();
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestOtp() async {
    if (_phoneCtrl.text.trim().length < 11) {
      setState(() => _error = 'لطفاً شماره موبایل صحیح وارد کنید');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      controller =
          OTPTextEditController(
            codeLength: 6,
            onCodeReceive: (code) {
              _codeCtrl.text = code.toString();
              _verifyOtp();
            },
          )..startListenUserConsent((code) {
            final exp = RegExp(r'(\d{6})');
            return exp.stringMatch(code ?? '') ?? '';
          });
      final r = await AuthService.instance.requestOtp(
        phone: _phoneCtrl.text.trim(),
      );
      setState(() {
        _otpSent = true;
        _demoCode = r.demoCode;
        _requestId = r.requestId;
        _loading = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            r.demoMode ? 'کد تأیید (دمو): ${r.demoCode}' : 'کد تأیید ارسال شد',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } on ApiException catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'LoginScreen: requestOtp',
      );
      setState(() {
        _loading = false;
        _ok = false;
        _error = e.message;
      });
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'LoginScreen: requestOtp',
      );
      setState(() {
        _loading = false;
        _ok = false;
        _error = 'خطا در ارتباط با سرور';
      });
    }
  }

  Future<void> _verifyOtp() async {
    if (_codeCtrl.text.trim().length < 4) {
      setState(() => _error = 'کد تأیید را وارد کنید');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await AuthService.instance.verifyOtp(
        phone: _phoneCtrl.text.trim(),
        code: _codeCtrl.text.trim(),
        role: _role,
        name: _nameCtrl.text.trim().isEmpty ? null : _nameCtrl.text.trim(),
      );
      if (!mounted) return;
      await LocalStore.instance.init();
      await Provider.of<AppState>(context, listen: false).login(user: user);
      Navigator.of(
        // ignore: use_build_context_synchronously
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
    } on ApiException catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'LoginScreen: verifyOtp',
      );
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'LoginScreen: verifyOtp',
      );
      print(e);
      setState(() {
        _loading = false;
        _error = 'خطا در ورود';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(bottom: 30),
            decoration: const BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(34),
                bottomRight: Radius.circular(34),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: AppShadows.md,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Image.asset('assets/icon/app_icon.png'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'نمکی پلاس',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'ضایعاتت رو به ارزش تبدیل کن ♻️',
                    style: TextStyle(color: Colors.white70, fontSize: 13.5),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PhoneNumberNotice(),
                  Text(
                    _otpSent ? 'تأیید شماره موبایل' : 'ورود / ثبت‌نام',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _otpSent
                        ? 'کد ۶ رقمی ارسال‌شده را وارد کنید'
                        : 'با شماره موبایل خود وارد شوید',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (!_otpSent) ..._loginForm() else ..._verifyForm(),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.errorSoft,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          _error == null || _error!.isEmpty
                              ? SizedBox.shrink()
                              : Expanded(
                                  child: Text(
                                    _error!,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _loginForm() {
    return [
      const Text('نوع فعالیت شما', style: _label),
      const SizedBox(height: 10),
      Row(
        children: [
          _roleCard(
            'seller',
            Icons.recycling_rounded,
            'فروشنده',
            'ضایعات دارم',
          ),
          const SizedBox(width: 12),
          _roleCard(
            'buyer',
            Icons.local_shipping_rounded,
            'خریدار',
            'ضایعات می‌خرم',
          ),
        ],
      ),
      const SizedBox(height: 18),
      const Text('نام و نام خانوادگی *', style: _label),
      const SizedBox(height: 8),
      TextField(
        controller: _nameCtrl,
        style: const TextStyle(
          fontSize: 18,
          color: Colors.black,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.5,
        ),
        decoration: const InputDecoration(
          hintText: 'مثال: علی محمدی',
          prefixIcon: Icon(Icons.person_rounded),
        ),
      ),
      const SizedBox(height: 14),
      const Text('شماره موبایل *', style: _label),
      const SizedBox(height: 8),
      TextField(
        controller: _phoneCtrl,
        keyboardType: TextInputType.phone,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(11),
        ],
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 18,
          color: Colors.black,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.5,
        ),
        decoration: const InputDecoration(
          hintText: '09xxxxxxxxx',
          prefixIcon: Icon(Icons.phone_iphone_rounded),
        ),
      ),
      const SizedBox(height: 22),
      GradientButton(
        label: 'دریافت کد تأیید',
        icon: Icons.sms_rounded,
        loading: _loading,
        onPressed: _loading ? null : _requestOtp,
      ),
    ];
  }

  List<Widget> _verifyForm() {
    return [
      if (_demoCode != null)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.accentSoft,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              const Icon(Icons.vpn_key_rounded, color: AppColors.accentDark),
              const SizedBox(width: 10),
              const Text(
                'کد تأیید: ',
                style: TextStyle(
                  color: AppColors.accentDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                faNum(_demoCode!),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  color: AppColors.accentDark,
                  letterSpacing: 3,
                ),
              ),
            ],
          ),
        ),
      const SizedBox(height: 18),
      const Text('کد تأیید', style: _label),
      const SizedBox(height: 8),
      TextField(
        controller: _codeCtrl,
        keyboardType: TextInputType.number,
        autofocus: true,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(6),
        ],
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 26,
          color: Colors.black,
          fontWeight: FontWeight.w800,
          letterSpacing: 14,
        ),
        decoration: const InputDecoration(hintText: '-----'),
      ),
      const SizedBox(height: 22),
      GradientButton(
        label: 'ورود به حساب',
        icon: Icons.login_rounded,
        loading: _loading,
        onPressed: _loading ? null : _verifyOtp,
      ),
      const SizedBox(height: 6),
      TextButton(
        onPressed: _loading
            ? null
            : () => setState(() {
                _otpSent = false;
                _codeCtrl.clear();
                _error = null;
              }),
        child: const Text('ویرایش اطلاعات'),
      ),
    ];
  }

  Widget _roleCard(String value, IconData icon, String title, String desc) {
    final selected = _role == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _role = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : Colors.white,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.divider,
              width: selected ? 1.8 : 1,
            ),
            boxShadow: selected ? null : AppShadows.sm,
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.bgAlt,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: selected ? Colors.white : AppColors.textMuted,
                  size: 24,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: selected ? AppColors.primaryDark : AppColors.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textLight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const _label = TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5);
}

class PhoneNumberNotice extends StatelessWidget {
  const PhoneNumberNotice({super.key});

  // Full text you might build dynamically. Only phone numbers become clickable.
  static const String _fullText = '  ';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.warning),
      ),
      child: RichText(
        textAlign: TextAlign.right,
        textDirection: TextDirection.rtl,
        maxLines: 2,
        text: TextSpan(
          children: [
            TextSpan(
              text: "برای ارتباط هر چه سریعتر میتوانید به شماره ",
              style: _baseStyle,
            ),
            TextSpan(
              text: " 02182803166 ",
              style: _baseStyle.copyWith(
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.underline,
              ),
              recognizer: TapGestureRecognizer()
                ..onTap = () => _callPhone("02182803166"),
            ),
            TextSpan(text: "تماس بگیرید", style: _baseStyle),
          ],
        ),
      ),
    );
  }

  TextStyle get _baseStyle => TextStyle(
    fontSize: 14,
    color: AppColors.warning,
    fontWeight: FontWeight.w600,
  );

  Future<void> _callPhone(String number) async {
    final uri = Uri(scheme: 'tel', path: number);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}
