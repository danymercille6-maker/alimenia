// preferences_page.dart - Version stylisée avec gestion des régimes (IDs universels)

import 'package:flutter/material.dart';
 // Pour debugPrint
import 'package:shared_preferences/shared_preferences.dart';
import '../guides/page_guide_widget.dart';

// --- NOUVEAU: Définition des options de Régime ---
// Utilisez des IDs non traduits (en anglais) pour le stockage interne.
final Map<String, String> dietOptions = {
  'NONE': 'Aucun / Standard',
  'FLEXITARIAN': 'Flexitarien',
  'VEGETARIAN': 'Végétarien',
  'VEGAN': 'Végétalien (Vegan)',
  'MEDITERRANEAN': 'Méditerranéen',
  'KETO': 'Cétogène (Keto)',
  'GLUTEN_FREE': 'Sans Gluten',
  'AYURVEDIC_KAPHA': 'Ayurvédique Kapha',
};

class PreferencesPage extends StatefulWidget {
  const PreferencesPage({super.key});

  @override
  _PreferencesPageState createState() => _PreferencesPageState();
}

class _PreferencesPageState extends State<PreferencesPage> {
  // ... (Conservez les options originales)

  final List<String> complexityOptions = [
    'Débutant',
    'Intermédiaire',
    'Expert'
  ];
  String selectedComplexity = 'Intermédiaire';

  // --- NOUVEAU: Variable pour le Régime ID ---
  String selectedDietId = 'NONE'; // Stocke l'ID (ex: 'VEGAN')

  // Définitions des options avec icônes (inchangées)
  final Map<String, IconData> proteinOptions = {
    'Poulet': Icons.restaurant_rounded,
    'Poisson': Icons.set_meal_rounded,
    'Bœuf': Icons.lunch_dining_rounded,
    'Porc': Icons.ramen_dining_rounded,
    'Agneau': Icons.fastfood_rounded,
    'Tofu': Icons.eco_rounded,
    'Légumineuses (pois chiches, lentilles)': Icons.energy_savings_leaf_rounded,
    'Œufs': Icons.egg_rounded,
  };

  final Map<String, IconData> allergenOptions = {
    'Arachides': Icons.health_and_safety_rounded,
    'Œufs': Icons.egg_rounded,
    'Lait': Icons.local_drink_rounded,
    'Blé': Icons.grass_rounded,
    'Soja': Icons.ramen_dining_rounded,
    'Fruits de mer': Icons.waves_rounded,
    'Fruits à coque (amandes, noix)': Icons.filter_vintage_rounded,
    'Sésame': Icons.grain_rounded,
  };

  Map<String, bool> selectedProteins = {};
  Map<String, bool> selectedAllergens = {};
  int numberOfPeople = 1;
  int maxIngredients = 6;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  void _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? savedProteins =
        prefs.getStringList('selected_proteins');
    final List<String>? savedAllergens =
        prefs.getStringList('selected_allergens');
    final int? savedNumberOfPeople = prefs.getInt('number_of_people');
    final String? savedComplexity = prefs.getString('recipe_complexity');
    final int? savedNumberOfIngredientsInt =
        prefs.getInt('number_of_ingredients');

    // --- NOUVEAU: Chargement de l'ID du Régime ---
    final String? savedDietId = prefs.getString('selected_diet_id');

    setState(() {
      for (var option in proteinOptions.keys) {
        selectedProteins[option] = savedProteins?.contains(option) ?? false;
      }
      for (var option in allergenOptions.keys) {
        selectedAllergens[option] = savedAllergens?.contains(option) ?? false;
      }
      numberOfPeople = savedNumberOfPeople ?? 1;
      
      // Normaliser la valeur de complexité pour s'assurer qu'elle correspond à une option valide
      String normalizedComplexity = 'Intermédiaire'; // Valeur par défaut
      if (savedComplexity != null) {
        // Vérifier si la valeur sauvegardée correspond exactement à une option
        if (complexityOptions.contains(savedComplexity)) {
          normalizedComplexity = savedComplexity;
        } else {
          // Normaliser les variations possibles
          final savedLower = savedComplexity.toLowerCase();
          if (savedLower.contains('débutant') || savedLower.contains('debutant')) {
            normalizedComplexity = 'Débutant';
          } else if (savedLower.contains('intermédiaire') || savedLower.contains('intermediaire')) {
            normalizedComplexity = 'Intermédiaire';
          } else if (savedLower.contains('expert')) {
            normalizedComplexity = 'Expert';
          }
        }
      }
      selectedComplexity = normalizedComplexity;
      
      maxIngredients = savedNumberOfIngredientsInt ?? 6;
      selectedDietId = savedDietId ?? 'NONE'; // Utilisation de l'ID
    });
  }

  void _savePreferences() async {
    final prefs = await SharedPreferences.getInstance();

    List<String> toSaveProteins = selectedProteins.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();
    await prefs.setStringList('selected_proteins', toSaveProteins);

    List<String> toSaveAllergens = selectedAllergens.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();
    await prefs.setStringList('selected_allergens', toSaveAllergens);

    await prefs.setInt('number_of_people', numberOfPeople);
    await prefs.setInt('number_of_ingredients', maxIngredients);
    await prefs.setString('recipe_complexity', selectedComplexity);

    // Sauvegarde de l'ID du Régime
    await prefs.setString('selected_diet_id', selectedDietId);

    if (mounted) {
      // Afficher un message de confirmation avec le régime sauvegardé
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Préférences sauvegardées avec succès !\nRégime : ${dietOptions[selectedDietId] ?? selectedDietId}',
            style: TextStyle(color: Theme.of(context).colorScheme.onPrimary),
          ),
          backgroundColor: Theme.of(context).colorScheme.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  // --- NOUVEAU: Composant pour la sélection du Régime ---
  Widget _buildDietOptionCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.black87,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'RÉGIME ALIMENTAIRE PRINCIPAL',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 4),
            const Divider(
              thickness: 1,
              color: Colors.black87,
              height: 1,
            ),
            const SizedBox(height: 16),
            Text(
              'SÉLECTION ACTUELLE: ${dietOptions[selectedDietId]?.toUpperCase() ?? ''}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.black87,
                  width: 1,
                ),
              ),
              child: DropdownButton<String>(
                value: selectedDietId,
                isExpanded: true,
                underline: const SizedBox(),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                  letterSpacing: 0.8,
                ),
                icon: const Icon(Icons.arrow_drop_down, color: Colors.black87),
                onChanged: (String? newId) async {
                  if (newId != null) {
                    setState(() {
                      selectedDietId = newId;
                    });
                    // Sauvegarder automatiquement au changement
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString('selected_diet_id', newId);
                  }
                },
                items: dietOptions.entries.map<DropdownMenuItem<String>>(
                    (MapEntry<String, String> entry) {
                  return DropdownMenuItem<String>(
                    value: entry.key, // L'ID (ex: KETO)
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(entry.value.toUpperCase()),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Composant discret pour les options de quantité et de complexité (MODIFIÉ)
  Widget _buildDiscreteOptionCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.black87,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'PARAMÈTRES',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 4),
            const Divider(
              thickness: 1,
              color: Colors.black87,
              height: 1,
            ),
            const SizedBox(height: 16),
            // 1. Taille des Portions (Dropdown)
            const Text(
              'TAILLE DES PORTIONS',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'POUR $numberOfPeople PERSONNE${numberOfPeople > 1 ? 'S' : ''}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.black87,
                  width: 1,
                ),
              ),
              child: DropdownButton<int>(
                value: numberOfPeople,
                isExpanded: true,
                underline: const SizedBox(),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                  letterSpacing: 0.8,
                ),
                icon: const Icon(Icons.arrow_drop_down, color: Colors.black87),
                onChanged: (int? newValue) {
                  if (newValue != null) {
                    setState(() {
                      numberOfPeople = newValue;
                    });
                  }
                },
                items: List.generate(6, (index) => index + 1)
                    .map<DropdownMenuItem<int>>((int value) {
                  return DropdownMenuItem<int>(
                    value: value,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text('$value'),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),
            const Divider(
              thickness: 1,
              color: Colors.black87,
              height: 1,
            ),
            const SizedBox(height: 16),
            // 2. Complexité des Recettes (NOUVEAU Dropdown)
            const Text(
              'COMPLEXITÉ DES RECETTES',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'NIVEAU: ${selectedComplexity.toUpperCase()}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.black87,
                  width: 1,
                ),
              ),
              child: DropdownButton<String>(
                value: complexityOptions.contains(selectedComplexity) 
                    ? selectedComplexity 
                    : 'Intermédiaire',
                isExpanded: true,
                underline: const SizedBox(),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                  letterSpacing: 0.8,
                ),
                icon: const Icon(Icons.arrow_drop_down, color: Colors.black87),
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    setState(() {
                      selectedComplexity = newValue;
                    });
                  }
                },
                items: complexityOptions
                    .map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(value.toUpperCase()),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Composant réutilisable pour les listes (inchangé)
  Widget _buildPreferenceSection({
    required String title,
    required IconData mainIcon,
    required Map<String, IconData> optionsMap,
    required Map<String, bool> selectedOptions,
    required void Function(String, bool?) onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.black87,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title.toUpperCase(),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 4),
            const Divider(
              thickness: 1,
              color: Colors.black87,
              height: 1,
            ),
            const SizedBox(height: 16),
            ...optionsMap.keys.map((option) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: (selectedOptions[option] ?? false) ? Colors.black87 : Colors.black54,
                    width: (selectedOptions[option] ?? false) ? 2 : 1,
                  ),
                ),
                child: CheckboxListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  title: Text(
                    option.toUpperCase(),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: (selectedOptions[option] ?? false) ? FontWeight.w900 : FontWeight.bold,
                      color: Colors.black87,
                      letterSpacing: 0.8,
                    ),
                  ),
                  value: selectedOptions[option] ?? false,
                  onChanged: (bool? value) => onChanged(option, value),
                  activeColor: Colors.black87,
                  checkColor: Colors.white,
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PageGuideWidget(
      pageType: PageGuideType.preferences,
      child: Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('PRÉFÉRENCES'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // NOUVEAU: Section Régime Alimentaire
            _buildDietOptionCard(context),
            const SizedBox(height: 24),

            // Section des options discrètes (Portions et Complexité)
            _buildDiscreteOptionCard(context),

            const SizedBox(height: 24),

            // Section Protéines
            _buildPreferenceSection(
              title: 'Protéines Favorables',
              mainIcon: Icons.restaurant_menu_rounded,
              optionsMap: proteinOptions,
              selectedOptions: selectedProteins,
              onChanged: (option, value) {
                setState(() {
                  selectedProteins[option] = value ?? false;
                });
              },
            ),

            const SizedBox(height: 24),

            // Section Allergènes
            _buildPreferenceSection(
              title: 'Allergènes à Éviter',
              mainIcon: Icons.warning_rounded,
              optionsMap: allergenOptions,
              selectedOptions: selectedAllergens,
              onChanged: (option, value) {
                setState(() {
                  selectedAllergens[option] = value ?? false;
                });
              },
            ),

            const SizedBox(height: 24),

            // Bouton de sauvegarde
            SafeArea(
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.check_circle_outline, size: 20),
                  label: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10.0),
                    child: Text(
                      'Sauvegarder les préférences',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  onPressed: _savePreferences,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
