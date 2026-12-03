import 'dart:io';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'config.dart';

class ApiException implements Exception {
  ApiException(this.status, this.code, [this.extra = const {}]);

  final int status;
  final String code;
  final Map<String, dynamic> extra;

  @override
  String toString() => 'ApiException($status, $code)';
}

class ApiClient {
  ApiClient();

  late Dio _dio;
  PersistCookieJar? _jar;
  String _baseUrl = AppConfig.defaultBaseUrl;
  String _deviceId = '';
  bool _ready = false;

  String get baseUrl => _baseUrl;
  bool get ready => _ready;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _baseUrl = (prefs.getString('base_url') ?? AppConfig.defaultBaseUrl).replaceAll(RegExp(r'/$'), '');
    _deviceId = prefs.getString('device_id') ?? '';
    if (_deviceId.isEmpty) {
      _deviceId = const Uuid().v4().replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
      await prefs.setString('device_id', _deviceId);
    }

    final dir = await getApplicationSupportDirectory();
    final cookieDir = Directory('${dir.path}/cookies');
    if (!cookieDir.existsSync()) cookieDir.createSync(recursive: true);
    _jar = PersistCookieJar(storage: FileStorage(cookieDir.path));

    _dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Accept': 'application/json',
          'X-Requested-With': AppConfig.requestedWith,
          'X-Device-Id': _deviceId,
        },
        validateStatus: (s) => s != null && s < 500,
      ),
    );
    _dio.interceptors.add(CookieManager(_jar!));
    _ready = true;
  }

  Future<void> setBaseUrl(String url) async {
    final clean = url.trim().replaceAll(RegExp(r'/$'), '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('base_url', clean);
    _baseUrl = clean;
    _dio.options.baseUrl = clean;
    await _jar?.deleteAll();
  }

  Future<T> get<T>(String path, {Map<String, dynamic>? query}) async {
    return _request<T>('GET', path, query: query);
  }

  Future<T> post<T>(String path, {Object? data}) async {
    return _request<T>('POST', path, data: data);
  }

  Future<T> put<T>(String path, {Object? data}) async {
    return _request<T>('PUT', path, data: data);
  }

  Future<T> patch<T>(String path, {Object? data}) async {
    return _request<T>('PATCH', path, data: data);
  }

  Future<void> delete(String path) async {
    await _request<void>('DELETE', path);
  }

  Future<T> _request<T>(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? query,
    bool retried = false,
  }) async {
    final res = await _dio.request<dynamic>(
      path,
      data: data,
      queryParameters: query,
      options: Options(
        method: method,
        contentType: data == null ? null : Headers.jsonContentType,
      ),
    );

    if (res.statusCode == 401 && !retried && !_isAuthPath(path)) {
      final ok = await _refresh();
      if (ok) {
        return _request<T>(method, path, data: data, query: query, retried: true);
      }
    }

    final code = res.statusCode ?? 0;
    if (code == 204) {
      return null as T;
    }
    if (code >= 200 && code < 300) {
      return res.data as T;
    }
    throw _toError(code, res.data);
  }

  Future<bool> _refresh() async {
    try {
      final res = await _dio.post<dynamic>('/api/auth/refresh');
      return (res.statusCode ?? 0) >= 200 && (res.statusCode ?? 0) < 300;
    } catch (_) {
      return false;
    }
  }

  bool _isAuthPath(String path) =>
      path.startsWith('/api/auth/login') || path.startsWith('/api/auth/refresh');

  ApiException _toError(int status, dynamic body) {
    if (body is Map && body['detail'] is Map) {
      final detail = Map<String, dynamic>.from(body['detail'] as Map);
      final code = '${detail.remove('code') ?? 'unknown'}';
      return ApiException(status, code, detail);
    }
    if (status == 422) return ApiException(422, 'validation');
    return ApiException(status, 'unknown');
  }

  Future<void> clearSession() async {
    await _jar?.deleteAll();
  }
}
