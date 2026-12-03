import 'package:flutter/foundation.dart';

import '../models/user.dart';
import 'api_client.dart';

class AuthState extends ChangeNotifier {
  AuthState(this.api);

  final ApiClient api;

  AppUser? user;
  bool bootstrapping = true;
  String? error;

  bool get isLoggedIn => user != null;

  Future<void> bootstrap() async {
    bootstrapping = true;
    error = null;
    notifyListeners();
    try {
      await api.init();
      final data = await api.get<Map<String, dynamic>>('/api/auth/me');
      user = AppUser.fromJson(data);
    } on ApiException catch (e) {
      if (e.status != 401) error = e.code;
      user = null;
    } catch (e) {
      error = 'offline';
      user = null;
    } finally {
      bootstrapping = false;
      notifyListeners();
    }
  }

  Future<void> login(String login, String password) async {
    error = null;
    notifyListeners();
    try {
      final data = await api.post<Map<String, dynamic>>(
        '/api/auth/login',
        data: {'login': login.trim().toLowerCase(), 'password': password},
      );
      user = AppUser.fromJson(data);
      notifyListeners();
    } on ApiException catch (e) {
      error = e.code;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await api.post<void>('/api/auth/logout');
    } catch (_) {
      /* sessiyani baribir tozalaymiz */
    }
    await api.clearSession();
    user = null;
    notifyListeners();
  }

  Future<void> changeBaseUrl(String url) async {
    await api.setBaseUrl(url);
    user = null;
    notifyListeners();
    await bootstrap();
  }
}
