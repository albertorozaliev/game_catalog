import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';
import '../network/app_exception.dart';

enum UserRole { user, worker, admin }

enum Ability {
  readCatalog,
  readPlayers,
  editCatalog,
  claimGame,
  softDelete,
  permanentDelete,
  restore,
  manageRoles,
  statistics,
}

bool can(UserRole role, Ability ability) => switch (role) {
  UserRole.user => ability == Ability.readCatalog,
  UserRole.worker => {
    Ability.readCatalog,
    Ability.readPlayers,
    Ability.editCatalog,
    Ability.claimGame,
    Ability.softDelete,
  }.contains(ability),
  UserRole.admin => true,
};

class AuthController extends ChangeNotifier {
  final ApiClient client;
  SharedPreferences? _prefs;
  String? accessToken;
  String? refreshToken;
  String? name;
  String? email;
  UserRole? role;
  DateTime? absoluteExpires;
  DateTime? lastActivity;
  Timer? _timer;
  bool ready = false;
  bool warning = false;
  String? sessionMessage;
  static const idleLimit = Duration(minutes: 3);
  static const warningTime = Duration(seconds: 30);

  AuthController(this.client, {bool restoreSession = true}) {
    client.accessToken = () => accessToken;
    client.refreshAccessToken = refresh;
    client.onSessionExpired = () =>
        logout(message: 'Сессия истекла. Войдите снова.');
    if (restoreSession) restore();
  }
  bool get loggedIn => accessToken != null && role != null;
  @visibleForTesting
  void useTestSession({UserRole userRole = UserRole.admin}) {
    ready = true;
    accessToken = 'test-token';
    refreshToken = 'test-refresh';
    name = 'Тест';
    role = userRole;
    absoluteExpires = DateTime.now().add(const Duration(hours: 1));
    notifyListeners();
  }

  bool permits(Ability ability) => role != null && can(role!, ability);
  Future<void> restore() async {
    _prefs = await SharedPreferences.getInstance();
    accessToken = _prefs!.getString('accessToken');
    refreshToken = _prefs!.getString('refreshToken');
    final user = _prefs!.getString('user');
    if (user != null) _setUser(jsonDecode(user) as Map<String, dynamic>);
    final expiry = _prefs!.getInt('absoluteExpires');
    if (expiry != null) {
      absoluteExpires = DateTime.fromMillisecondsSinceEpoch(expiry);
    }
    if (absoluteExpires != null && !absoluteExpires!.isAfter(DateTime.now())) {
      await logout(message: 'Максимальная длительность сессии истекла.');
    }
    ready = true;
    if (loggedIn) {
      lastActivity = DateTime.now();
      _startTimer();
    }
    notifyListeners();
  }

  void _setUser(Map<String, dynamic> user) {
    name = user['name']?.toString();
    email = user['email']?.toString();
    role = UserRole.values
        .where((value) => value.name == user['role'])
        .firstOrNull;
  }

  Future<void> _accept(Map<String, dynamic> data) async {
    accessToken = data['accessToken'] as String;
    refreshToken = data['refreshToken'] as String;
    _setUser(Map<String, dynamic>.from(data['user'] as Map));
    absoluteExpires = DateTime.fromMillisecondsSinceEpoch(
      data['absoluteExpires'] as int,
    );
    await _prefs?.setString('accessToken', accessToken!);
    await _prefs?.setString('refreshToken', refreshToken!);
    await _prefs?.setString('user', jsonEncode(data['user']));
    await _prefs?.setInt(
      'absoluteExpires',
      absoluteExpires!.millisecondsSinceEpoch,
    );
    sessionMessage = null;
    lastActivity = DateTime.now();
    warning = false;
    _startTimer();
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    try {
      final response = await client.request(
        'POST',
        '/api/auth/login',
        data: {'email': email, 'password': password},
      );
      await _accept(Map<String, dynamic>.from(response.data as Map));
    } on UnauthorizedException {
      throw const AppException('Неверная почта или пароль');
    }
  }

  Future<void> register(String name, String email, String password) async {
    final response = await client.request(
      'POST',
      '/api/auth/register',
      data: {'name': name, 'email': email, 'password': password},
    );
    await _accept(Map<String, dynamic>.from(response.data as Map));
  }

  Future<String?> refresh() async {
    if (refreshToken == null ||
        absoluteExpires == null ||
        !absoluteExpires!.isAfter(DateTime.now())) {
      return null;
    }
    try {
      final response = await client.request(
        'POST',
        '/api/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      if (response.data == null) return null;
      await _accept(Map<String, dynamic>.from(response.data as Map));
      return accessToken;
    } on NetworkException {
      rethrow;
    } on ServerException {
      throw const NetworkException(
        'Сервер временно недоступен. Повторите попытку.',
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> logout({String? message}) async {
    final oldRefresh = refreshToken;
    accessToken = null;
    refreshToken = null;
    name = null;
    email = null;
    role = null;
    absoluteExpires = null;
    lastActivity = null;
    warning = false;
    sessionMessage = message;
    _timer?.cancel();
    await _prefs?.remove('accessToken');
    await _prefs?.remove('refreshToken');
    await _prefs?.remove('user');
    await _prefs?.remove('absoluteExpires');
    notifyListeners();
    if (oldRefresh != null) {
      try {
        await client.request(
          'POST',
          '/api/auth/logout',
          data: {'refreshToken': oldRefresh},
        );
      } catch (_) {}
    }
  }

  void activity() {
    if (!loggedIn) return;
    lastActivity = DateTime.now();
    if (warning) {
      warning = false;
      notifyListeners();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!loggedIn) return;
      final now = DateTime.now();
      if (absoluteExpires != null && !absoluteExpires!.isAfter(now)) {
        logout(message: 'Максимальная длительность сессии истекла.');
      } else if (lastActivity != null &&
          now.difference(lastActivity!) >= idleLimit) {
        logout(message: 'Вы вышли из системы из-за неактивности.');
      } else if (lastActivity != null &&
          now.difference(lastActivity!) >= idleLimit - warningTime &&
          !warning) {
        warning = true;
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
