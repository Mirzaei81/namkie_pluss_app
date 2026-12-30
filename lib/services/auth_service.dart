// ============================================================
// AuthService — OTP login + profile
// ============================================================
import 'dart:convert';
import 'package:namaki_plus/models/ticket.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/user.dart';
import 'api_client.dart';
import 'error_reporter.dart';

class OtpRequestResult {
  final bool ok;
  final String message;
  final String requestId;
  final int expiresIn;
  final bool demoMode;
  final String? demoCode;
  OtpRequestResult({
    required this.ok,
    required this.message,
    required this.requestId,
    required this.expiresIn,
    required this.demoMode,
    this.demoCode,
  });
  factory OtpRequestResult.fromJson(Map<String, dynamic> j) => OtpRequestResult(
    ok: j['ok'] == true,
    message: (j['message'] ?? '').toString(),
    requestId: (j['requestId'] ?? '').toString(),
    expiresIn: (j['expiresIn'] ?? 120) as int,
    demoMode: j['demoMode'] == true,
    demoCode: j['code']?.toString(),
  );
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  /// Request OTP for given phone (Iranian format: 09xxxxxxxxx)
  Future<OtpRequestResult> requestOtp({required String phone}) async {
    final res = await ApiClient.instance.post(
      ApiConfig.otpRequest,
      body: {'phone': phone.trim()},
    );
    return OtpRequestResult.fromJson(res);
  }

  /// Resend OTP (separate cooldown, optional)
  Future<OtpRequestResult> resendOtp({required String phone}) async {
    final res = await ApiClient.instance.post(
      ApiConfig.otpResend,
      body: {'phone': phone.trim()},
    );
    return OtpRequestResult.fromJson(res);
  }

  /// Verify OTP and login. Returns user. Persists JWT automatically.
  Future<User> verifyOtp({
    required String phone,
    required String code,
    String? name,
    String? role,
    double? latitude,
    double? longitude,
    String? deviceId,
    String? fcmToken,
  }) async {
    final res = await ApiClient.instance.post(
      ApiConfig.otpVerify,
      body: {
        'phone': phone.trim(),
        'code': code.trim(),
        if (name != null) 'name': name,
        if (role != null) 'role': role,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        if (deviceId != null) 'device_id': deviceId,
        if (fcmToken != null) 'fcm_token': fcmToken,
      },
    );
    final token = (res['token'] ?? '').toString();
    if (token.isEmpty) {
      throw ApiException(0, 'no_token', 'توکن دریافت نشد');
    }
    await ApiClient.instance.setToken(token);
    final user = User.fromJson(res['user'] as Map<String, dynamic>);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(ApiConfig.kUserKey, jsonEncode(user.toJson()));
    return user;
  }

  /// Get current authenticated user
  Future<User> me() async {
    final res = await ApiClient.instance.get(ApiConfig.publicMe);
    return User.fromJson(res['user'] as Map<String, dynamic>);
  }

  /// Update current user profile
  Future<User> updateMe(Map<String, dynamic> patch) async {
    final res = await ApiClient.instance.put(ApiConfig.publicMe, body: patch);
    return User.fromJson(res['user'] as Map<String, dynamic>);
  }

  /// Logout: clears local token and notifies server
  Future<void> logout() async {
    try {
      await ApiClient.instance.post('/api/public/logout');
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'AuthService.logout',
      );
    }
    await ApiClient.instance.clearToken();
  }

  /// Cached user from local storage (without network)
  Future<User?> cachedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(ApiConfig.kUserKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return User.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'AuthService.cachedUser',
      );
      return null;
    }
  }
}
