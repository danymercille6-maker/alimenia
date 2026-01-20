// meal_config_dialog.dart - Dialogue pour configurer le nombre de personnes et repas par jour

import 'package:flutter/material.dart';
import '../../app_localizations.dart';

class _MealConfigDialog extends StatefulWidget {
  final bool isFrench;

  const _MealConfigDialog({required this.isFrench});

  @override
  State<_MealConfigDialog> createState() => __MealConfigDialogState();
}

class __MealConfigDialogState extends State<_MealConfigDialog> {
  int _numberOfPeople = 2;
  int _mealsPerDay = 2;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: Row(
        children: [
          Icon(
            Icons.restaurant_menu_rounded,
            color: colorScheme.primary,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppLocalizations.instance.mealConfiguration,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.instance.configureList,
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            
            // Nombre de personnes
            Row(
              children: [
                Icon(
                  Icons.people_rounded,
                  color: colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.instance.numberOfPeopleLabel,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Slider(
                        value: _numberOfPeople.toDouble(),
                        min: 1,
                        max: 8,
                        divisions: 7,
                        label: '$_numberOfPeople',
                        onChanged: (value) {
                          setState(() {
                            _numberOfPeople = value.round();
                          });
                        },
                      ),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$_numberOfPeople ${AppLocalizations.instance.person}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 32),
            
            // Nombre de repas par jour
            Row(
              children: [
                Icon(
                  Icons.local_dining_rounded,
                  color: colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.instance.mealsPerDayLabel,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppLocalizations.instance.howManyMeals,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Slider(
                        value: _mealsPerDay.toDouble(),
                        min: 1,
                        max: 3,
                        divisions: 2,
                        label: '$_mealsPerDay',
                        onChanged: (value) {
                          setState(() {
                            _mealsPerDay = value.round();
                          });
                        },
                      ),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.secondaryContainer.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '$_mealsPerDay ${AppLocalizations.instance.mealsPerDayText}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.secondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '= ${_mealsPerDay * 7} ${AppLocalizations.instance.mealsPerWeekText}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Résumé
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceVariant.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colorScheme.outline.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppLocalizations.instance.listAdjusted(_numberOfPeople, _mealsPerDay, _mealsPerDay * 7),
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            AppLocalizations.instance.cancel,
          ),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.of(context).pop({
              'people': _numberOfPeople,
              'meals': _mealsPerDay,
            });
          },
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
          child: Text(
            AppLocalizations.instance.confirm,
          ),
        ),
      ],
    );
  }
}

// Classe utilitaire pour faciliter l'utilisation
class MealConfigDialog {
  static Future<Map<String, int>?> show(
    BuildContext context,
    bool isFrench,
  ) async {
    return showDialog<Map<String, int>>(
      context: context,
      builder: (context) => _MealConfigDialog(isFrench: isFrench),
    );
  }
}

