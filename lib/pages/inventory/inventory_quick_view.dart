// inventory_quick_view.dart - Vue rapide des inventaires (Frigo, Garde-Manger, Épices)

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/modern_theme.dart';
import 'base_storage_page.dart';

class InventoryQuickView extends StatelessWidget {
  const InventoryQuickView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: ModernColors.backgroundGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              // En-tête
              Container(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      color: ModernColors.textPrimary,
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Text(
                        'Mes Inventaires',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: ModernColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Contenu scrollable
              Expanded(
                child: FutureBuilder<SharedPreferences>(
                  future: SharedPreferences.getInstance(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    final prefs = snapshot.data!;
                    final frigoItems = _loadItems(prefs, 'ingredients_frigo');
                    final gardeMangerItems = _loadItems(prefs, 'ingredients_gardemanger');
                    final epicesItems = [
                      ..._loadItems(prefs, 'ingredients_epices'),
                      ..._loadItems(prefs, 'epices'),
                    ];

                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Frigo
                          _buildInventorySection(
                            context,
                            'Frigo',
                            Icons.kitchen_rounded,
                            ModernColors.info,
                            frigoItems,
                            'ingredients_frigo',
                          ),
                          
                          const SizedBox(height: 20),
                          
                          // Garde-Manger
                          _buildInventorySection(
                            context,
                            'Garde-Manger',
                            Icons.inventory_2_rounded,
                            Colors.orange,
                            gardeMangerItems,
                            'ingredients_gardemanger',
                          ),
                          
                          const SizedBox(height: 20),
                          
                          // Épices
                          _buildInventorySection(
                            context,
                            'Épices',
                            Icons.grass_rounded,
                            ModernColors.success,
                            epicesItems,
                            'ingredients_epices',
                          ),
                          
                          const SizedBox(height: 20),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _loadItems(SharedPreferences prefs, String key) {
    final itemsJson = prefs.getStringList(key) ?? [];
    return itemsJson.map((itemJson) {
      try {
        return json.decode(itemJson) as Map<String, dynamic>;
      } catch (e) {
        // Format ancien (juste le nom)
        return {'name': itemJson, 'quantity': 1.0, 'unit': 'pièce(s)'};
      }
    }).toList();
  }

  Widget _buildInventorySection(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    List<Map<String, dynamic>> items,
    String storageKey,
  ) {
    return GlassmorphismCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête de section
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => BaseStoragePage(
                    title: title,
                    storageKey: storageKey,
                    itemType: title == 'Épices' ? 'épice' : 'ingrédient',
                    emptyMessage: 'Votre $title est vide.',
                    icon: icon,
                  ),
                ),
              );
            },
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color, color.withOpacity(0.7)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: ModernColors.background, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: ModernColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${items.length} article${items.length > 1 ? 's' : ''}',
                        style: TextStyle(
                          fontSize: 14,
                          color: ModernColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: ModernColors.textSecondary,
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Liste des articles (limité à 5)
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'Aucun article',
                  style: TextStyle(
                    color: ModernColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ),
            )
          else
            ...items.take(5).map((item) => _buildItemRow(item, color)),
          
          if (items.length > 5)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(
                child: Text(
                  '${items.length - 5} autre${items.length - 5 > 1 ? 's' : ''}...',
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildItemRow(Map<String, dynamic> item, Color color) {
    final name = item['name'] ?? 'Article inconnu';
    final quantity = item['quantity'] ?? 1.0;
    final unit = item['unit'] ?? 'pièce(s)';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: ModernColors.textPrimary,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$quantity $unit',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

