// ============================================================
// RecycleLink — Robust HTTP Client
// - Auto JWT injection
// - Retry on network/5xx
// - Unified error handling
// - JSON helpers
// ============================================================
import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform, SocketException, File;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/http.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;
  final Map<String, dynamic>? data;
  ApiException(this.statusCode, this.code, this.message, {this.data});
  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

class ApiResponse<T> {
  final bool ok;
  final T? data;
  final String? error;
  final String? message;
  ApiResponse({required this.ok, this.data, this.error, this.message});
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  late SharedPreferences _prefs;
  String? _token;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    _token = _prefs.getString(ApiConfig.kTokenKey);
    _initialized = true;
  }

  String? get token => _token;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  Future<void> setToken(String token) async {
    _token = token;
    await _prefs.setString(ApiConfig.kTokenKey, token);
  }

  Future<void> clearToken() async {
    _token = null;
    await _prefs.remove(ApiConfig.kTokenKey);
    await _prefs.remove(ApiConfig.kUserKey);
  }

  Map<String, String> _headers({Map<String, String>? extra}) {
    final h = <String, String>{
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
      'X-App-Version': ApiConfig.appVersion,
      'X-Platform': Platform.isAndroid
          ? 'android'
          : (Platform.isIOS ? 'ios' : 'other'),
    };
    if (_token != null && _token!.isNotEmpty) {
      h['Authorization'] = 'Bearer $_token';
    }
    if (extra != null) h.addAll(extra);
    return h;
  }

  Uri _uri(String path, [Map<String, dynamic>? query, String? customUrl]) {
    final base = Uri.parse((customUrl ?? ApiConfig.baseUrl) + path);
    if (query == null || query.isEmpty) return base;
    final qp = <String, String>{};
    query.forEach((k, v) {
      if (v != null) qp[k] = '$v';
    });
    return base.replace(queryParameters: {...base.queryParameters, ...qp});
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
    Map<String, String>? header,
    String? url,
  }) => _request('GET', path, query: query, header: header, customUrl: url);

  Future<Map<String, dynamic>> post(
    String path, {
    dynamic body,
    Map<String, dynamic>? query,
    bool retry = true,
    Map<String, String>? header,
    Function? onSendProgress,
    String? url,
  }) => _request(
    'POST',
    path,
    body: body,
    query: query,
    retry: retry,
    header: header,
    customUrl: url,
  );
  Future<Map<String, dynamic>> upload(
    String path, {
    dynamic body,
    required Map<String, dynamic> query,
    bool retry = true,
    Map<String, String>? header,
    Function(String)? onSendProgress,
    String? url,
  }) => _request(
    'UPLOAD',
    path,
    body: body,
    query: query,
    retry: retry,
    header: header,
    customUrl: url,
    onProgress: onSendProgress,
  );

  Future<Map<String, dynamic>> put(String path, {dynamic body}) =>
      _request('PUT', path, body: body);

  Future<Map<String, dynamic>> patch(String path, {dynamic body}) =>
      _request('PATCH', path, body: body);

  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
  }) => _request('DELETE', path, body: body);

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    dynamic body,
    Map<String, dynamic>? query,
    Map<String, String>? header,
    String? customUrl,
    int attempt = 0,
    bool retry = true, // shouldn't retry on post req
    Function(String)? onProgress,
  }) async {
    if (!_initialized) await init();
    final url = _uri(path, query, customUrl);

    final headers = header ?? _headers();

    try {
      late http.Response res;
      final client = http.Client();
      try {
        if (method == 'GET') {
          res = await client
              .get(url, headers: headers)
              .timeout(ApiConfig.timeout);
        } else if (method == 'DELETE') {
          res = await client
              .delete(url, headers: headers, body: jsonEncode(body ?? {}))
              .timeout(ApiConfig.timeout);
        } else if (method == "UPLOAD") {
          StreamedResponse? streamResp;
          // Upload each chunk
          var i = 0;
          var chunkread = 0;
          await for (List<int> chunk in body) {
            final request = http.MultipartRequest('POST', url);
            final hash = md5.convert(chunk);
            final hashmd5 = base64.encode(hash.bytes);
            chunkread += chunk.length;

            // Add chunk metadata
            request.fields['fileName'] = query!["fileName"] as String;
            request.fields['chunkIndex'] = i.toString();
            request.fields['isLastchunk'] = (chunkread == query["fileSize"])
                .toString();
            request.fields['chunkHash'] = hashmd5;
            request.fields['chunkSize'] = chunk.length.toString();
            request.fields['fileSize'] = query["fileSize"].toString();
            request.headers.addAll(headers); // Add chunk as multipart file
            final multipartFile = http.MultipartFile.fromBytes(
              'chunk',
              chunk,
              filename: '${query["fileName"]}.part$i',
            );
            request.files.add(multipartFile);
            streamResp = await request.send();
            debugPrint(streamResp.statusCode.toString());
            if (streamResp.statusCode != 200 && streamResp.statusCode != 201) {
              final res = await Response.fromStream(streamResp);
              throw Exception(
                'Chunk $i failed with status: ${streamResp.statusCode} ${res.body}',
              );
            }
            i += 1;
          }
          if (streamResp != null) {
            streamResp.stream.transform(utf8.decoder).listen((chunk) {
              print(chunk);
              onProgress?.call(chunk);
            });
          }
        } else {
          final encoded = body == null
              ? null
              : (body is String ? body : jsonEncode(body));
          if (method == 'POST') {
            res = await client
                .post(url, headers: headers, body: encoded)
                .timeout(ApiConfig.timeout);
          } else if (method == 'PUT') {
            res = await client
                .put(url, headers: headers, body: encoded)
                .timeout(ApiConfig.timeout);
          } else {
            res = await client
                .patch(url, headers: headers, body: encoded)
                .timeout(ApiConfig.timeout);
          }
        }
      } finally {
        client.close();
      }

      Map<String, dynamic> json;
      try {
        json = res.body.isEmpty
            ? {}
            : jsonDecode(res.body) as Map<String, dynamic>;
      } catch (_) {
        json = {
          'ok': false,
          'error': 'invalid_json',
          'message': 'پاسخ نامعتبر از سرور',
        };
      }

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return json;
      }

      // 401 → clear token (caller may re-login)
      if (res.statusCode == 401) {
        await clearToken();
      }

      // Retry on 5xx
      if (res.statusCode >= 500 && attempt < ApiConfig.maxRetries && retry) {
        await Future.delayed(Duration(milliseconds: 400 * (attempt + 1)));
        return _request(
          method,
          path,
          body: body,
          query: query,
          attempt: attempt + 1,
        );
      }

      throw ApiException(
        res.statusCode,
        (json['error'] ?? 'http_error').toString(),
        (json['message'] ?? 'خطای ناشناخته از سرور').toString(),
        data: json,
      );
    } on TimeoutException {
      if (attempt < ApiConfig.maxRetries) {
        return _request(
          method,
          path,
          body: body,
          query: query,
          attempt: attempt + 1,
        );
      }
      throw ApiException(0, 'timeout', 'ارتباط با سرور برقرار نشد (timeout)');
    } on SocketException catch (e) {
      if (attempt < ApiConfig.maxRetries) {
        await Future.delayed(Duration(milliseconds: 500 * (attempt + 1)));
        return _request(
          method,
          path,
          body: body,
          query: query,
          attempt: attempt + 1,
        );
      }
      print(e.message);
      throw ApiException(0, 'no_internet', 'اتصال اینترنت برقرار نیست $url');
    } on http.ClientException catch (e) {
      throw ApiException(0, 'client_error', e.message);
    }
  }
}
