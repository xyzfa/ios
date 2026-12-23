import 'dart:convert';

import 'secure_preferences.dart';

class SellerProductDraftService {
  static const _storageKey = 'seller_add_product_draft_v1';

  static Future<Map<String, dynamic>?> load() async {
    final raw = await SecurePreferences.getString(_storageKey);
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
  }

  static Future<void> save(Map<String, dynamic> draft) =>
      SecurePreferences.setString(_storageKey, jsonEncode(draft));

  static Future<void> delete() => SecurePreferences.remove(_storageKey);
}
