import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppValidators {
  static String? email(String? v, String Function(String) tr) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return tr('required');
    final ok = RegExp(r'^[\w\.\-\+]+@[\w\-]+\.[\w\.\-]+$').hasMatch(value);
    if (!ok) return tr('invalidEmail');
    return null;
  }

  static String? password(String? v, String Function(String) tr) {
    final value = v ?? '';
    if (value.isEmpty) return tr('required');
    if (value.length < 6) return tr('minPassword');
    return null;
  }

  static String? username(String? v, String Function(String) tr) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return tr('required');
    if (!RegExp(r'^[A-Za-z0-9_]{3,24}$').hasMatch(value)) return tr('invalidUsername');
    return null;
  }

  static String? notEmpty(String? v, String Function(String) tr) {
    if ((v ?? '').trim().isEmpty) return tr('required');
    return null;
  }

  static String? match(String? v, String other, String Function(String) tr) {
    if (v != other) return tr('passwordMismatch');
    return null;
  }
}

class UserTextFormatter {
  static final FilteringTextInputFormatter username =
      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9_]'));
}
