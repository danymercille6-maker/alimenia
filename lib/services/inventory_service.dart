import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../pages/inventory/base_storage_page.dart';

class InventoryService {
  static Future<List<Ingredient>> getItems(String storageKey) async {
    final prefs = await SharedPreferences.getInstance();
    final itemsJson = prefs.getStringList(storageKey) ?? [];
    final items = <Ingredient>[];

    for (final itemJson in itemsJson) {
      try {
        final data = jsonDecode(itemJson) as Map<String, dynamic>;
        items.add(Ingredient.fromJson(data));
      } catch (_) {
        // Ignorer les entrées invalides
      }
    }

    return items;
  }
}

