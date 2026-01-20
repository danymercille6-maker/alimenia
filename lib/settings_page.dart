// settings_page.dart - Page de paramètres avec sélection de langue

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_localizations.dart';
import 'theme/modern_theme.dart';
import 'auth/login_page.dart';
import 'auth/registration_page.dart';
import 'pages/recipes/deduction_history_page.dart';
import 'services/backup_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _selectedLanguage = 'fr';
  bool _isUploading = false;
  bool _isExporting = false;
  bool _isImporting = false;

  @override
  void initState() {
    super.initState();
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _selectedLanguage = prefs.getString('app_language') ?? 'fr';
    });
  }

  Future<void> _changeLanguage(String language) async {
    await AppLocalizations.instance.setLanguage(language);
    setState(() {
      _selectedLanguage = language;
    });
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.instance.isFrench
                ? 'Langue changée en français'
                : 'Language changed to English',
          ),
          backgroundColor: ModernColors.success,
        ),
      );
      Navigator.pop(context, true); // Retourner true pour indiquer un changement
    }
  }

  String _buildItemKey(Map<String, dynamic> data) {
    final name = data['name']?.toString().trim().toLowerCase() ?? '';
    final quantity = data['quantity']?.toString() ?? '';
    final unit = data['unit']?.toString().trim().toLowerCase() ?? '';
    final categorie = data['categorie']?.toString().trim().toLowerCase() ?? '';
    final storageKey = data['storageKey']?.toString().trim().toLowerCase() ?? '';
    return '$name|$quantity|$unit|$categorie|$storageKey';
  }

  Future<Set<String>> _fetchExistingKeys() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc('moi')
        .collection('inventory')
        .get();
    return snapshot.docs
        .map((doc) => _buildItemKey(doc.data()))
        .toSet();
  }

  Future<void> _uploadLocalData() async {
    if (_isUploading) return;
    setState(() {
      _isUploading = true;
    });

    int uploadedCount = 0;
    try {
      final existingKeys = await _fetchExistingKeys();
      final prefs = await SharedPreferences.getInstance();
      final dataByKey = <String, String>{
        'ingredients_frigo': 'Frigo',
        'ingredients_gardemanger': 'GardeManger',
        'ingredients_epices': 'Epices',
      };

      for (final entry in dataByKey.entries) {
        final itemsJson = prefs.getStringList(entry.key) ?? [];
        for (final raw in itemsJson) {
          final data = Map<String, dynamic>.from(jsonDecode(raw));
          data['categorie'] = entry.value;
          data['storageKey'] = entry.key;
          final key = _buildItemKey(data);
          if (existingKeys.contains(key)) continue;
          await FirebaseFirestore.instance
              .collection('users')
              .doc('moi')
              .collection('inventory')
              .add(data);
          existingKeys.add(key);
          uploadedCount++;
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Succès ! $uploadedCount items envoyés'),
            backgroundColor: ModernColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: ModernColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  Future<void> _confirmUpload() async {
    final isFrench = AppLocalizations.instance.isFrench;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isFrench
            ? 'Confirmer l\'upload'
            : 'Confirm upload'),
        content: Text(isFrench
            ? 'Envoyer vos données locales vers le cloud ? Les doublons seront ignorés.'
            : 'Upload your local data to the cloud? Duplicates will be skipped.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(isFrench ? 'Annuler' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(isFrench ? 'Confirmer' : 'Confirm'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _uploadLocalData();
    }
  }

  Future<void> _exportLocalBackup() async {
    if (_isExporting) return;
    setState(() {
      _isExporting = true;
    });

    final isFrench = AppLocalizations.instance.isFrench;
    final ok = await BackupService().exportUserData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok
              ? (isFrench
                  ? 'Export terminé. Envoie le fichier vers ton PC.'
                  : 'Export done. Send the file to your PC.')
              : (isFrench
                  ? 'Erreur pendant l\'export.'
                  : 'Export failed.')),
          backgroundColor: ok ? ModernColors.success : ModernColors.error,
        ),
      );
      setState(() {
        _isExporting = false;
      });
    }
  }

  Future<void> _importLocalBackup() async {
    if (_isImporting) return;
    setState(() {
      _isImporting = true;
    });

    final isFrench = AppLocalizations.instance.isFrench;
    final ok = await BackupService().restoreUserData();
    if (mounted) {
      if (ok) {
        await _loadLanguage();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok
              ? (isFrench
                  ? 'Import terminé. Ferme et relance l\'app si besoin.'
                  : 'Import done. Restart the app if needed.')
              : (isFrench
                  ? 'Import annulé ou invalide.'
                  : 'Import cancelled or invalid.')),
          backgroundColor: ok ? ModernColors.success : ModernColors.error,
        ),
      );
      setState(() {
        _isImporting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.instance;
    final isFrench = loc.isFrench;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.settings),
        centerTitle: true, // Centrer le titre
        // Afficher le bouton retour si on peut revenir en arrière
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        automaticallyImplyLeading: Navigator.canPop(context), // Activer automatiquement si on peut revenir
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: ModernColors.backgroundGradient,
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              GlassmorphismCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.language_rounded,
                          color: ModernColors.primary,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          loc.language,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: ModernColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildLanguageOption(
                      'fr',
                      loc.french,
                      Icons.flag_rounded,
                      Colors.blue,
                    ),
                    const SizedBox(height: 12),
                    _buildLanguageOption(
                      'en',
                      loc.english,
                      Icons.flag_outlined,
                      Colors.red,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Section Connexion rapide
              GlassmorphismCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.vpn_key_rounded,
                          color: ModernColors.primary,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          isFrench ? 'Connexion rapide' : 'Quick Login',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: ModernColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    FutureBuilder<bool>(
                      future: SharedPreferences.getInstance().then((prefs) => 
                        prefs.getBool('save_credentials') ?? false),
                      builder: (context, snapshot) {
                        final saveCredentials = snapshot.data ?? false;
                        return SwitchListTile(
                          title: Text(
                            isFrench 
                                ? 'Enregistrer mes identifiants'
                                : 'Save my credentials',
                            style: const TextStyle(
                              fontSize: 16,
                              color: ModernColors.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            isFrench
                                ? 'Pré-remplir l\'email à la prochaine connexion'
                                : 'Pre-fill email on next login',
                            style: const TextStyle(
                              fontSize: 12,
                              color: ModernColors.textSecondary,
                            ),
                          ),
                          value: saveCredentials,
                          onChanged: (value) async {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setBool('save_credentials', value);
                            
                            if (!value) {
                              // Supprimer les identifiants sauvegardés si désactivé
                              await prefs.remove('saved_email');
                              await prefs.remove('saved_password_hash');
                            }
                            
                            if (mounted) {
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    value
                                        ? (isFrench 
                                            ? 'Identifiants enregistrés'
                                            : 'Credentials saved')
                                        : (isFrench 
                                            ? 'Identifiants supprimés'
                                            : 'Credentials removed'),
                                  ),
                                  backgroundColor: ModernColors.success,
                                ),
                              );
                            }
                          },
                          activeColor: ModernColors.primary,
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Section Recettes Nutritionnelles
              GlassmorphismCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.restaurant_menu_rounded,
                          color: ModernColors.primary,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          isFrench ? 'Recettes Nutritionnelles' : 'Nutritional Recipes',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: ModernColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    FutureBuilder<bool>(
                      future: SharedPreferences.getInstance().then((prefs) => 
                        prefs.getBool('recipe_nutrition_tracking') ?? false),
                      builder: (context, snapshot) {
                        final nutritionTracking = snapshot.data ?? false;
                        return SwitchListTile(
                          title: Text(
                            isFrench 
                                ? 'Générer des recettes selon mes objectifs nutritionnels'
                                : 'Generate recipes based on my nutrition goals',
                            style: const TextStyle(
                              fontSize: 16,
                              color: ModernColors.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            isFrench
                                ? 'Les recettes seront ajustées pour respecter vos calories et macronutriments quotidiens'
                                : 'Recipes will be adjusted to match your daily calories and macronutrients',
                            style: const TextStyle(
                              fontSize: 12,
                              color: ModernColors.textSecondary,
                            ),
                          ),
                          value: nutritionTracking,
                          onChanged: (value) async {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setBool('recipe_nutrition_tracking', value);
                            
                            if (mounted) {
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    value
                                        ? (isFrench 
                                            ? 'Génération nutritionnelle activée'
                                            : 'Nutritional generation enabled')
                                        : (isFrench 
                                            ? 'Génération nutritionnelle désactivée'
                                            : 'Nutritional generation disabled'),
                                  ),
                                  backgroundColor: ModernColors.success,
                                ),
                              );
                            }
                          },
                          activeColor: ModernColors.primary,
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      leading: const Icon(
                        Icons.history,
                        color: ModernColors.primary,
                      ),
                      title: Text(
                        isFrench
                            ? 'Historique des déductions'
                            : 'Deduction History',
                        style: const TextStyle(
                          fontSize: 16,
                          color: ModernColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        isFrench
                            ? 'Voir l\'historique des ingrédients déduits'
                            : 'View deduction history',
                        style: const TextStyle(
                          fontSize: 12,
                          color: ModernColors.textSecondary,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right,
                        color: ModernColors.textSecondary,
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const _DeductionHistoryPageWrapper(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Section Transfert local
              GlassmorphismCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.swap_horiz_rounded,
                          color: ModernColors.primary,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          isFrench ? 'Transfert' : 'Transfer',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: ModernColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isFrench
                          ? 'Exporte depuis l\'ancien app, puis importe ici.'
                          : 'Export from the old app, then import here.',
                      style: const TextStyle(
                        fontSize: 14,
                        color: ModernColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isExporting ? null : _exportLocalBackup,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ModernColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              vertical: 14, horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isExporting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                isFrench
                                    ? 'EXPORTER MES LISTES'
                                    : 'EXPORT MY LISTS',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isImporting ? null : _importLocalBackup,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ModernColors.warning,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              vertical: 14, horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isImporting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                isFrench
                                    ? 'IMPORTER UNE SAUVEGARDE'
                                    : 'IMPORT A BACKUP',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Section Cloud
              GlassmorphismCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.cloud_upload_rounded,
                          color: ModernColors.error,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          isFrench ? 'Cloud' : 'Cloud',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: ModernColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isFrench
                          ? 'Envoyer vos données locales vers Firebase.'
                          : 'Upload your local data to Firebase.',
                      style: const TextStyle(
                        fontSize: 14,
                        color: ModernColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isUploading ? null : _confirmUpload,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ModernColors.error,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              vertical: 14, horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isUploading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                '☁️ UPLOAD VERS LE CLOUD',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Section À propos
              GlassmorphismCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: ModernColors.info,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          isFrench ? 'À propos' : 'About',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: ModernColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Alimenia (v1.2)\nSystème de Gestion de Carburant Biologique.\n\nInspiré par l\'Halymenia, une algue rouge fractale capable de produire sa propre énergie de façon autonome dans les profondeurs.\n\nCette application n\'est pas un livre de cuisine. C\'est un outil de calibration pour votre machine biologique. Tout est une représentation. Gérez vos inputs.',
                      style: const TextStyle(
                        fontSize: 14,
                        color: ModernColors.textSecondary,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Section Déconnexion
              GlassmorphismCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.logout_rounded,
                          color: ModernColors.error,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          loc.account,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: ModernColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Informations du compte
                    FutureBuilder<SharedPreferences>(
                      future: SharedPreferences.getInstance(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const SizedBox.shrink();
                        }
                        final prefs = snapshot.data!;
                        final userName = prefs.getString('user_name') ?? '';
                        final userEmail = prefs.getString('user_email') ?? '';
                        
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (userName.isNotEmpty) ...[
                              Row(
                                children: [
                                  const Icon(Icons.person, size: 16, color: ModernColors.textSecondary),
                                  const SizedBox(width: 8),
                                  Text(
                                    userName,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: ModernColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                            ],
                            if (userEmail.isNotEmpty) ...[
                              Row(
                                children: [
                                  const Icon(Icons.email, size: 16, color: ModernColors.textSecondary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      userEmail,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: ModernColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                            ],
                          ],
                        );
                      },
                    ),
                    // Bouton de déconnexion
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.logout_rounded, size: 20),
                        label: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12.0),
                          child: Text(
                            loc.logout,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        onPressed: () => _showLogoutDialog(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ModernColors.error,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showLogoutDialog(BuildContext context) async {
    final isFrench = AppLocalizations.instance.isFrench;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isFrench ? 'Déconnexion' : 'Logout'),
        content: Text(
          isFrench
              ? 'Êtes-vous sûr de vouloir vous déconnecter ?'
              : 'Are you sure you want to logout?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(isFrench ? 'Annuler' : 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: ModernColors.error,
            ),
            child: Text(isFrench ? 'Déconnexion' : 'Logout'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('user_logged_in', false);
      
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const _LoginPageWrapper()),
          (route) => false,
        );
      }
    }
  }

  Widget _buildLanguageOption(
    String languageCode,
    String languageName,
    IconData icon,
    Color color,
  ) {
    final isSelected = _selectedLanguage == languageCode;
    
    return InkWell(
      onTap: () => _changeLanguage(languageCode),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? ModernColors.primary.withOpacity(0.1)
              : ModernColors.surfaceVariant.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? ModernColors.primary
                : ModernColors.outline.withOpacity(0.3),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? ModernColors.primary : color, size: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                languageName,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: ModernColors.textPrimary,
                ),
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle_rounded,
                color: ModernColors.primary,
                size: 24,
              ),
          ],
        ),
      ),
    );
  }
}

// Wrapper pour éviter les imports circulaires
class _DeductionHistoryPageWrapper extends StatelessWidget {
  const _DeductionHistoryPageWrapper();

  @override
  Widget build(BuildContext context) {
    return const DeductionHistoryPage();
  }
}

class _LoginPageWrapper extends StatelessWidget {
  const _LoginPageWrapper();
  
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: SharedPreferences.getInstance().then((prefs) => 
        prefs.getBool('user_registered') ?? false),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final isRegistered = snapshot.data ?? false;
        if (!isRegistered) {
          return const RegistrationPage();
        } else {
          return const LoginPage();
        }
      },
    );
  }
}

