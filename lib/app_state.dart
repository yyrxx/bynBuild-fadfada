import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config.dart';
import 'data/db.dart';
import 'data/models.dart';

/// Theme + language + local UI preferences.
class AppState extends ChangeNotifier {
  AppState(this._prefs) {
    _restore();
  }

  final SharedPreferences _prefs;
  ThemeMode _themeMode = ThemeMode.dark;
  Locale _locale = const Locale('ar');

  ThemeMode get themeMode => _themeMode;
  Locale get locale => _locale;
  bool get isArabic => _locale.languageCode == 'ar';

  void _restore() {
    final t = _prefs.getString(AppConfig.prefTheme);
    switch (t) {
      case 'light':
        _themeMode = ThemeMode.light;
        break;
      case 'system':
        _themeMode = ThemeMode.system;
        break;
      default:
        _themeMode = ThemeMode.dark;
    }
    final l = _prefs.getString(AppConfig.prefLocale);
    if (l == 'en') _locale = const Locale('en');
  }

  Future<void> setTheme(ThemeMode mode) async {
    _themeMode = mode;
    await _prefs.setString(
      AppConfig.prefTheme,
      mode == ThemeMode.light
          ? 'light'
          : mode == ThemeMode.system
              ? 'system'
              : 'dark',
    );
    notifyListeners();
  }

  Future<void> setLocale(String code) async {
    _locale = Locale(code);
    await _prefs.setString(AppConfig.prefLocale, code);
    notifyListeners();
  }
}

/// Session + profile of the signed-in user, kept in sync with Supabase auth.
class AuthController extends ChangeNotifier {
  AuthController() {
    _listen();
  }

  StreamSubscription<dynamic>? _sub;
  Profile? _profile;
  bool _loading = true;
  Object? _lastError;

  Profile? get profile => _profile;
  bool get loading => _loading;
  Object? get lastError => _lastError;
  bool get loggedIn => Supabase.instance.client.auth.currentUser != null;
  bool get isAdmin => _profile?.isAdmin ?? false;
  bool get isSuperAdmin => _profile?.isSuperAdmin ?? false;
  bool get isBanned => _profile?.isBanned ?? false;
  String? get userId => Supabase.instance.client.auth.currentUser?.id;

  void _listen() {
    _sub = Supabase.instance.client.auth.onAuthStateChange.listen((_) {
      // Fire and forget: never await auth inside the listener (it deadlocks).
      refresh();
    });
    refresh();
  }

  Future<void> refresh() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      _profile = null;
      _loading = false;
      _lastError = null;
      notifyListeners();
      return;
    }
    try {
      dynamic row = await sb.from('profiles').select().eq('id', user.id).maybeSingle();
      if (row == null) {
        final email = user.email ?? 'user';
        var base = email.split('@').first.replaceAll(RegExp(r'[^A-Za-z0-9_]'), '');
        if (base.length < 3) base = 'user${user.id.substring(0, 6)}';
        try {
          row = await sb
              .from('profiles')
              .insert({'id': user.id, 'username': base, 'display_name': base})
              .select()
              .single();
        } catch (_) {
          row = null;
        }
      }
      _profile = row == null ? null : Profile.fromMap(row);
      _lastError = null;
    } catch (e) {
      _lastError = e;
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();
    _profile = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
