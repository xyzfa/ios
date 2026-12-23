import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Small typed wrapper around secure key-value storage for local app data.
class SecurePreferences {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static Map<String, String>? _memoryStorageForTesting;

  @visibleForTesting
  static void useMemoryStorageForTesting() {
    _memoryStorageForTesting = <String, String>{};
  }

  @visibleForTesting
  static void resetTestingStorage() {
    _memoryStorageForTesting = null;
  }

  static Future<String?> getString(String key) async =>
      _memoryStorageForTesting != null
      ? _memoryStorageForTesting![key]
      : _storage.read(key: key);

  static Future<bool?> getBool(String key) async {
    final value = await getString(key);
    if (value == 'true') return true;
    if (value == 'false') return false;
    return null;
  }

  static Future<List<String>?> getStringList(String key) async {
    final value = await getString(key);
    if (value == null) return null;

    try {
      final decoded = jsonDecode(value);
      if (decoded is List) {
        return decoded.map((item) => item.toString()).toList();
      }
    } on FormatException {
      return null;
    }

    return null;
  }

  static Future<void> setString(String key, String value) async {
    final memory = _memoryStorageForTesting;
    if (memory != null) {
      memory[key] = value;
      return;
    }
    await _storage.write(key: key, value: value);
  }

  static Future<bool> setBool(String key, bool value) async {
    await setString(key, value.toString());
    return true;
  }

  static Future<bool> setStringList(String key, List<String> value) async {
    await setString(key, jsonEncode(value));
    return true;
  }

  static Future<bool> remove(String key) async {
    final memory = _memoryStorageForTesting;
    if (memory != null) {
      memory.remove(key);
    } else {
      await _storage.delete(key: key);
    }
    return true;
  }
}
