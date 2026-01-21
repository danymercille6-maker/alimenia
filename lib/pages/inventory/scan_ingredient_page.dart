import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/firestore_service.dart';

// Cette page gère la navigation et l'interaction avec la caméra/galerie
class ScanIngredientPage extends StatefulWidget {
  const ScanIngredientPage({super.key});

  @override
  State<ScanIngredientPage> createState() => _ScanIngredientPageState();
}

class _ScanIngredientPageState extends State<ScanIngredientPage> {
  File? _image;
  final ImagePicker _picker = ImagePicker();
  final FirestoreService _firestoreService = FirestoreService();

  // --- MAPPING DES CLÉS DE STOCKAGE ---
  final Map<String, String> _storageKeys = {
    'Frigo': 'ingredients_frigo',
    'Garde-Manger': 'ingredients_gardemanger',
    'Épices': 'ingredients_epices',
  };

  // 1. Fonction pour gérer la capture (Caméra seulement)
  Future<void> _pickImageAndSave(String category) async {
    // Utiliser directement ImageSource.camera pour enlever l'option Galerie
    final XFile? pickedFile =
        await _picker.pickImage(source: ImageSource.camera);

    if (pickedFile != null) {
      // Afficher l'image capturée
      setState(() {
        _image = File(pickedFile.path);
      });

      // Simuler l'analyse (Normalement, vous enverriez l'image à une IA)
      String simulatedIngredient = _simulateIngredientRecognition(category);

      // Enregistrer l'ingrédient dans la liste appropriée
      await _saveIngredient(category, simulatedIngredient);
    } else {
      // Afficher un message si aucune image n'est prise
      _showMessage('Capture annulée.', Colors.redAccent);
    }
  }

  // 2. Logique d'enregistrement dans SharedPreferences
  Future<void> _saveIngredient(
    String category,
    String ingredient, {
    double quantity = 1.0,
    String unit = 'pièce(s)',
    String? formatDetail,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _storageKeys[category]!;

    List<String> currentList = prefs.getStringList(key) ?? [];

    final normalizedName = ingredient.toLowerCase().trim();
    final alreadyExists = currentList.any((item) {
      try {
        final decoded = jsonDecode(item);
        return (decoded['name'] as String? ?? '')
            .toLowerCase()
            .trim() ==
            normalizedName;
      } catch (_) {
        return item.toLowerCase().trim() == normalizedName;
      }
    });

    if (alreadyExists) {
      _showMessage(
          '"$ingredient" est déjà dans la liste $category.', Colors.orange);
      return;
    }

    final entry = {
      'name': ingredient,
      'quantity': quantity,
      'unit': unit,
      'formatDetail': formatDetail,
      'purchaseDate': DateTime.now().toIso8601String(),
    };

    currentList.add(jsonEncode(entry));
    await prefs.setStringList(key, currentList);
    await _firestoreService.addIngredient('user_test_1', {
      ...entry,
      'category': 'divers',
      'userSelectedStorage': key,
      'storageKey': key,
    });
    _showMessage('"$ingredient" ajouté au $category !',
        Theme.of(context).colorScheme.primary);
  }

  // 3. Simulation de la reconnaissance d'ingrédient
  String _simulateIngredientRecognition(String category) {
    // Le nom de l'ingrédient simulé dépend de la catégorie
    if (category == 'Frigo') {
      return 'Lait frais (scan)';
    } else if (category == 'Garde-Manger') {
      return 'Soupe en conserve 500 ml';
    } else if (category == 'Épices') {
      return 'Curry en poudre (scan)';
    }
    return 'Aliment non identifié';
  }

  // 4. Fonction d'affichage des messages
  void _showMessage(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan & Inventaire'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // TITRE PRINCIPAL
            Text(
              'Ajout Rapide par Scan',
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 20),

            // A. Le Bouton Principal de Scan (Haut de page) - pour Code-barres
            _buildScanButton(colorScheme),

            const SizedBox(height: 40),

            // TITRE CATÉGORIES
            Text(
              'Ajouter par Photo (Caméra)',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.primary,
              ),
            ),

            const Divider(height: 30, color: Color(0xFF3A3A3A)),

            // B. Les Raccourcis Catégories (Grid pour une meilleure ergonomie)
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                _buildCategoryCard(
                  context,
                  title: 'Frigo',
                  icon: Icons.kitchen_rounded,
                  color: const Color(0xFF64B5F6), // Bleu Clair
                  onTap: () => _pickImageAndSave('Frigo'),
                ),
                _buildCategoryCard(
                  context,
                  title: 'Garde-Manger',
                  icon: Icons.inventory_2_rounded,
                  color: const Color(0xFF8D6E63), // Marron
                  onTap: () => _pickImageAndSave('Garde-Manger'),
                ),
                _buildCategoryCard(
                  context,
                  title: 'Épices',
                  icon: Icons.grass_rounded,
                  color: const Color(0xFF81C784), // Vert
                  onTap: () => _pickImageAndSave('Épices'),
                ),
                // Une carte pour d'autres actions ou un placeholder
                _buildPlaceholderCard(
                  context,
                  title: 'Autres (OCR)',
                  icon: Icons.text_snippet_rounded,
                  color: const Color(0xFF9E9E9E), // Gris
                  onTap: () {
                    _showMessage(
                        'Fonction de reconnaissance de texte (OCR) simulée.',
                        Colors.grey);
                  },
                ),
              ],
            ),

            // Affichage de l'image sélectionnée (confirmation visuelle)
            if (_image != null) ...[
              const SizedBox(height: 30),
              Text(
                'Dernière image capturée (simulée) :',
                style: textTheme.titleSmall,
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(
                  _image!,
                  height: 200,
                  fit: BoxFit.cover,
                ),
              ),
            ],
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // Widget pour le bouton de Scan principal (Scan de code-barres ou OCR)
  Widget _buildScanButton(ColorScheme colorScheme) {
    return ElevatedButton.icon(
      onPressed: () {
        // Simuler le scan principal (Code-barres)
        _showMessage(
            'Scanner de Code-barres activé (mobile_scanner à intégrer).',
            colorScheme.tertiary);
        // Ici, vous intègrerez la vraie logique avec le package mobile_scanner
      },
      icon: const Icon(Icons.qr_code_scanner, size: 28),
      label: const Padding(
        padding: EdgeInsets.symmetric(vertical: 18.0),
        child: Text(
          'Scanner un Code-Barres',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: colorScheme.secondary, // Jaune/Ambre
        foregroundColor: colorScheme.onSecondary, // Texte noir
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 8,
      ),
    );
  }

  // Widget pour les cartes de catégorie (style MainApp)
  Widget _buildCategoryCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 4,
      shadowColor: color.withOpacity(0.5),
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: colorScheme.surface,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 36, color: color),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  'Ouvrir la Caméra',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Widget pour une carte placeholder/future
  Widget _buildPlaceholderCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 4,
      shadowColor: color.withOpacity(0.5),
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: colorScheme.surface,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 36, color: color),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  'Fonction à venir',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
