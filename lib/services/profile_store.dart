import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_strings.dart';
import '../models/user_profile.dart';
import '../utils/login_guard.dart';

enum AppLanguage { english, nepali }

class LanguageController {
  static final LanguageController instance = LanguageController._();
  LanguageController._();

  final ValueNotifier<AppLanguage> language = ValueNotifier<AppLanguage>(AppLanguage.english);

  AppLanguage get value => language.value;
  bool get isNepali => language.value == AppLanguage.nepali;
  String get code => isNepali ? 'ne' : 'en';

  Future<void> load() async {}

  Future<void> change(AppLanguage lang) async {
    language.value = lang;
  }

  static AppLanguage fromCode(String code) {
    return code == 'ne' ? AppLanguage.nepali : AppLanguage.english;
  }
}

class AuthException implements Exception {
  final String code;
  final String message;
  final Duration? retryAfter;

  const AuthException(this.code, this.message, {this.retryAfter});

  @override
  String toString() => 'AuthException($code): $message';
}

class SessionStore {
  static const String _key = 'naap_session_email';
  static const String _timeKey = 'naap_session_time';
  static const Duration maxAge = Duration(days: 30);

  Future<void> save(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, email);
    await prefs.setInt(_timeKey, DateTime.now().millisecondsSinceEpoch);
  }

  Future<String?> readValidEmail() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_key);
    final time = prefs.getInt(_timeKey);
    if (email == null || time == null) return null;
    final savedAt = DateTime.fromMillisecondsSinceEpoch(time);
    if (DateTime.now().difference(savedAt) > maxAge) {
      await clear();
      return null;
    }
    return email;
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    await prefs.remove(_timeKey);
  }
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const Duration resetLinkLifetime = Duration(minutes: 30);

  final SessionStore _session = SessionStore();
  final Random _random = Random.secure();

  NaapUser? _currentUser;
  NaapUser? get currentUser => _currentUser;

  String? lastDemoResetToken;

  String _userKey(String email) => 'naap_user_${email.trim().toLowerCase()}';
  String _guardKey(String email) => 'naap_guard_${email.trim().toLowerCase()}';
  String _resetKey(String token) => 'naap_reset_$token';

  String _newSalt() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  String _hash(String salt, String password) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  bool _sameHash(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  Future<Map<String, dynamic>?> _readUser(SharedPreferences prefs, String email) async {
    final raw = prefs.getString(_userKey(email));
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> _writeUser(SharedPreferences prefs, String email, Map<String, dynamic> data) =>
      prefs.setString(_userKey(email), jsonEncode(data));

  NaapUser _toUser(String email, Map<String, dynamic> data) => NaapUser(
        name: data['name'] as String,
        email: email.trim().toLowerCase(),
        emailVerified: (data['verified'] as bool?) ?? false,
      );

  Future<NaapUser> signUp({required String name, required String email, required String password}) async {
    final prefs = await SharedPreferences.getInstance();
    if (await _readUser(prefs, email) != null) {
      throw AuthException('email-taken', AppStrings.emailTaken);
    }
    final salt = _newSalt();
    final data = {
      'name': name.trim(),
      'salt': salt,
      'hash': _hash(salt, password),
      'verified': false,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    };
    await _writeUser(prefs, email, data);
    final user = _toUser(email, data);
    _currentUser = user;
    await _session.save(user.email);
    return user;
  }

  Future<NaapUser> signInWithGoogle() async {
    throw AuthException(
      'google-needs-firebase',
      'Google sign-in will work once the team connects Firebase. Use email for now.',
    );
  }

  Future<LoginGuard> _readGuard(SharedPreferences prefs, String email) async {
    final raw = prefs.getString(_guardKey(email));
    if (raw == null) return LoginGuard();
    return LoginGuard.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<NaapUser> logIn({required String email, required String password}) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final guard = await _readGuard(prefs, email);

    final wait = guard.remainingLock(now);
    if (wait != null) {
      throw AuthException('locked', AppStrings.tooManyTries(LoginGuard.describe(wait)),
          retryAfter: wait);
    }

    final data = await _readUser(prefs, email);
    if (data == null || !_sameHash(_hash(data['salt'] as String, password), data['hash'] as String)) {
      final lockedNow = guard.recordFailure(now);
      await prefs.setString(_guardKey(email), jsonEncode(guard.toJson()));
      if (lockedNow) {
        throw AuthException('locked',
            AppStrings.tooManyTries(LoginGuard.describe(LoginGuard.lockTime)),
            retryAfter: LoginGuard.lockTime);
      }
      throw AuthException('wrong-credentials', AppStrings.wrongCredentials);
    }

    guard.recordSuccess();
    await prefs.setString(_guardKey(email), jsonEncode(guard.toJson()));
    final user = _toUser(email, data);
    _currentUser = user;
    await _session.save(user.email);
    return user;
  }

  Future<void> sendPasswordReset(String email) async {
    final prefs = await SharedPreferences.getInstance();
    lastDemoResetToken = null;
    if (await _readUser(prefs, email) == null) return;
    final token = base64UrlEncode(List<int>.generate(24, (_) => _random.nextInt(256)));
    await prefs.setString(
      _resetKey(token),
      jsonEncode({
        'email': email.trim().toLowerCase(),
        'expiresAt': DateTime.now().add(resetLinkLifetime).millisecondsSinceEpoch,
      }),
    );
    lastDemoResetToken = token;
  }

  Future<void> resetPassword({required String token, required String newPassword}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_resetKey(token));
    if (raw == null) throw AuthException('reset-expired', AppStrings.resetExpired);
    final info = jsonDecode(raw) as Map<String, dynamic>;
    await prefs.remove(_resetKey(token));
    final expiresAt = DateTime.fromMillisecondsSinceEpoch(info['expiresAt'] as int);
    if (!DateTime.now().isBefore(expiresAt)) {
      throw AuthException('reset-expired', AppStrings.resetExpired);
    }
    final email = info['email'] as String;
    final data = await _readUser(prefs, email);
    if (data == null) throw AuthException('reset-expired', AppStrings.resetExpired);
    final salt = _newSalt();
    data['salt'] = salt;
    data['hash'] = _hash(salt, newPassword);
    await _writeUser(prefs, email, data);
    await prefs.remove(_guardKey(email));
  }

  Future<NaapUser?> restoreSession() async {
    final email = await _session.readValidEmail();
    if (email == null) return null;
    final prefs = await SharedPreferences.getInstance();
    final data = await _readUser(prefs, email);
    if (data == null) {
      await _session.clear();
      return null;
    }
    _currentUser = _toUser(email, data);
    return _currentUser;
  }

  Future<void> logOut() async {
    _currentUser = null;
    await _session.clear();
  }

  Future<void> sendVerificationEmail() async {}

  Future<void> markEmailVerifiedDemo() async {
    final user = _currentUser;
    if (user == null) return;
    final prefs = await SharedPreferences.getInstance();
    final data = await _readUser(prefs, user.email);
    if (data == null) return;
    data['verified'] = true;
    await _writeUser(prefs, user.email, data);
    _currentUser = user.copyWith(emailVerified: true);
  }

  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    final user = _currentUser;
    if (user == null) throw AuthException('not-signed-in', AppStrings.logInAgain);
    final prefs = await SharedPreferences.getInstance();
    final data = await _readUser(prefs, user.email);
    if (data == null ||
        !_sameHash(_hash(data['salt'] as String, currentPassword), data['hash'] as String)) {
      throw AuthException('wrong-current', AppStrings.wrongCurrentPassword);
    }
    final salt = _newSalt();
    data['salt'] = salt;
    data['hash'] = _hash(salt, newPassword);
    data['passwordChangedAt'] = DateTime.now().millisecondsSinceEpoch;
    await _writeUser(prefs, user.email, data);
  }
}

/// Saves the profile from US-011 and US-012 on the phone, one entry per email.
class ProfileStore {
  ProfileStore._();
  static final ProfileStore instance = ProfileStore._();

  static const String _onboardingKey = 'naap_onboarding_done';

  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  String _keyFor(String email) => 'naap_profile_${email.toLowerCase()}';

  Future<UserProfile?> load(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyFor(email));
    if (raw == null) return null;
    return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> save(String email, UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyFor(email), jsonEncode(profile.toJson()));
    revision.value++;
  }

  Future<UserProfile?> loadCurrent() => load(AuthService.instance.currentUser?.email ?? '');

  Future<void> updateCurrent(UserProfile Function(UserProfile profile) change) async {
    final user = AuthService.instance.currentUser;
    final email = user?.email ?? '';
    final current = await load(email) ?? UserProfile(name: user?.name ?? '');
    await save(email, change(current));
  }

  Future<bool> hasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingKey) ?? false;
  }

  Future<void> markOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);
  }
}
