// deduction_history_page.dart - Page d'historique des déductions d'ingrédients
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/recipe_deduction_service.dart';

class DeductionHistoryPage extends StatefulWidget {
  const DeductionHistoryPage({super.key});

  @override
  State<DeductionHistoryPage> createState() => _DeductionHistoryPageState();
}

class _DeductionHistoryPageState extends State<DeductionHistoryPage> {
  List<RecipeDeductionHistory> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    try {
      final history = await RecipeDeductionService.getHistory();
      setState(() {
        _history = history;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _getStorageDisplayName(String storageKey) {
    switch (storageKey) {
      case 'ingredients_frigo':
        return 'Frigo';
      case 'ingredients_gardemanger':
        return 'Garde-manger';
      case 'ingredients_epices':
        return 'Épices';
      default:
        return storageKey;
    }
  }

  IconData _getStorageIcon(String storageKey) {
    switch (storageKey) {
      case 'ingredients_frigo':
        return Icons.kitchen;
      case 'ingredients_gardemanger':
        return Icons.store;
      case 'ingredients_epices':
        return Icons.restaurant;
      default:
        return Icons.inventory_2;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('HISTORIQUE DES DÉDUCTIONS'),
        elevation: 0,
        actions: [
          if (_history.isNotEmpty) ...[
            TextButton(
              onPressed: () => _showUndoLastDeductionDialog(),
              child: const Text(
                'ANNULER',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            TextButton(
              onPressed: () => _showClearHistoryDialog(),
              child: const Text(
                'EFFACER',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ],
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _history.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'AUCUNE DÉDUCTION',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: Colors.black87,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Divider(
                          thickness: 2,
                          color: Colors.black87,
                          height: 1,
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          "Aucune déduction enregistrée",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Les déductions apparaîtront ici après avoir utilisé des recettes.",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadHistory,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    itemCount: _history.length,
                    itemBuilder: (context, index) {
                      final entry = _history[_history.length - 1 - index];
                      return _buildHistoryCard(entry, colorScheme, textTheme);
                    },
                  ),
                ),
    );
  }

  Widget _buildHistoryCard(
    RecipeDeductionHistory entry,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    final dateFormat = DateFormat('dd/MM/yyyy à HH:mm');
    final isToday = entry.date.day == DateTime.now().day &&
        entry.date.month == DateTime.now().month &&
        entry.date.year == DateTime.now().year;
    final dateText = isToday
        ? 'Aujourd\'hui à ${DateFormat('HH:mm').format(entry.date)}'
        : dateFormat.format(entry.date);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.black87,
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: () => _showDeductionDetails(entry),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.recipeTitle.toUpperCase(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Colors.black87,
                  letterSpacing: 0.5,
                  height: 1.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(
                dateText.toUpperCase(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'PORTIONS: ${entry.portionsUsed} (SUR ${entry.portionsRecipe})',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'INGRÉDIENTS DÉDUITS: ${entry.ingredientsDeducted.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => _showUndoDeductionDialog(entry),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: const BorderSide(color: Colors.black87, width: 1),
                  ),
                  child: const Text(
                    'REMETTRE DANS L\'INVENTAIRE',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      letterSpacing: 1.0,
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

  void _showDeductionDetails(RecipeDeductionHistory entry) {
    final dateFormat = DateFormat('dd/MM/yyyy à HH:mm');
    final isToday = entry.date.day == DateTime.now().day &&
        entry.date.month == DateTime.now().month &&
        entry.date.year == DateTime.now().year;
    final dateText = isToday
        ? 'Aujourd\'hui à ${DateFormat('HH:mm').format(entry.date)}'
        : dateFormat.format(entry.date);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.restaurant_menu, color: Colors.blue),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                entry.recipeTitle,
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                dateText.toUpperCase(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'PORTIONS: ${entry.portionsUsed} (SUR ${entry.portionsRecipe})',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 16),
              const Divider(
                thickness: 1,
                color: Colors.black87,
                height: 1,
              ),
              const SizedBox(height: 12),
              const Text(
                'INGRÉDIENTS DÉDUITS',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              ...entry.ingredientsDeducted.map((deduction) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          deduction.wasSufficient
                              ? Icons.check_circle
                              : Icons.warning_amber,
                          size: 20,
                          color: deduction.wasSufficient
                              ? Colors.green
                              : Colors.orange,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                deduction.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Icon(
                                    _getStorageIcon(deduction.storageKey),
                                    size: 14,
                                    color: Colors.grey,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${deduction.quantityDeducted.toStringAsFixed(1)} ${deduction.unit} - ${_getStorageDisplayName(deduction.storageKey)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  if (!deduction.wasSufficient) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.orange.shade100,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'Stock insuffisant',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.orange.shade800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fermer'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop(); // Fermer le dialogue de détails
              _showUndoDeductionDialog(entry);
            },
            icon: const Icon(Icons.undo, size: 18),
            label: const Text('Remettre dans l\'inventaire'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _showUndoDeductionDialog(RecipeDeductionHistory entry) {
    final dateFormat = DateFormat('dd/MM/yyyy à HH:mm');
    final isToday = entry.date.day == DateTime.now().day &&
        entry.date.month == DateTime.now().month &&
        entry.date.year == DateTime.now().year;
    final dateText = isToday
        ? 'Aujourd\'hui à ${DateFormat('HH:mm').format(entry.date)}'
        : dateFormat.format(entry.date);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.undo, color: Colors.blue),
            SizedBox(width: 8),
            Text('Remettre dans l\'inventaire'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Voulez-vous remettre ces ingrédients dans l\'inventaire ?',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.recipeTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dateText,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${entry.ingredientsDeducted.length} ingrédient${entry.ingredientsDeducted.length > 1 ? 's' : ''} sera${entry.ingredientsDeducted.length > 1 ? 'ont' : ''} remis dans l\'inventaire.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _undoDeduction(entry);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Remettre dans l\'inventaire'),
          ),
        ],
      ),
    );
  }

  void _showUndoLastDeductionDialog() {
    if (_history.isEmpty) return;

    final lastDeduction = _history.last;
    final dateFormat = DateFormat('dd/MM/yyyy à HH:mm');
    final isToday = lastDeduction.date.day == DateTime.now().day &&
        lastDeduction.date.month == DateTime.now().month &&
        lastDeduction.date.year == DateTime.now().year;
    final dateText = isToday
        ? 'Aujourd\'hui à ${DateFormat('HH:mm').format(lastDeduction.date)}'
        : dateFormat.format(lastDeduction.date);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.undo, color: Colors.blue),
            SizedBox(width: 8),
            Text('Annuler la dernière déduction'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Voulez-vous annuler la dernière déduction ? Les ingrédients seront remis dans l\'inventaire.',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lastDeduction.recipeTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dateText,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${lastDeduction.ingredientsDeducted.length} ingrédient${lastDeduction.ingredientsDeducted.length > 1 ? 's' : ''} sera${lastDeduction.ingredientsDeducted.length > 1 ? 'ont' : ''} remis dans l\'inventaire.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _undoLastDeduction();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Annuler la déduction'),
          ),
        ],
      ),
    );
  }

  Future<void> _undoDeduction(RecipeDeductionHistory entry) async {
    // Trouver l'index de cette déduction dans l'historique
    final history = await RecipeDeductionService.getHistory();
    int? entryIndex;
    for (int i = 0; i < history.length; i++) {
      // Comparer par date et titre pour trouver la bonne entrée
      if (history[i].date == entry.date && 
          history[i].recipeTitle == entry.recipeTitle &&
          history[i].portionsUsed == entry.portionsUsed) {
        entryIndex = i;
        break;
      }
    }

    if (entryIndex == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.error, color: Colors.white),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Impossible de trouver cette déduction dans l\'historique.',
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    // Afficher un indicateur de chargement
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      final success = await RecipeDeductionService.undoDeductionAtIndex(entryIndex);

      if (!mounted) return;
      Navigator.of(context).pop(); // Fermer l'indicateur de chargement

      if (success) {
        // Recharger l'historique
        await _loadHistory();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Déduction annulée. Les ingrédients ont été remis dans l\'inventaire.',
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.error, color: Colors.white),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Impossible d\'annuler cette déduction.',
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop(); // Fermer l'indicateur de chargement

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Erreur lors de l\'annulation: $e'),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _undoLastDeduction() async {
    // Afficher un indicateur de chargement
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      final success = await RecipeDeductionService.undoLastDeduction();

      if (!mounted) return;
      Navigator.of(context).pop(); // Fermer l'indicateur de chargement

      if (success) {
        // Recharger l'historique
        await _loadHistory();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Dernière déduction annulée. Les ingrédients ont été remis dans l\'inventaire.',
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 3),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.error, color: Colors.white),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Impossible d\'annuler la dernière déduction. L\'historique est peut-être vide.',
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop(); // Fermer l'indicateur de chargement

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Erreur lors de l\'annulation: $e'),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _showClearHistoryDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning, color: Colors.orange),
            SizedBox(width: 8),
            Text('Effacer l\'historique'),
          ],
        ),
        content: const Text(
          'Êtes-vous sûr de vouloir effacer tout l\'historique des déductions ? Cette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _clearHistory();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Effacer'),
          ),
        ],
      ),
    );
  }

  Future<void> _clearHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('recipe_deduction_history');
      await _loadHistory();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Historique effacé'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de l\'effacement: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

