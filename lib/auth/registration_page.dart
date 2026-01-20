// registration_page.dart - Page d'enregistrement pour nouveaux utilisateurs

import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app_localizations.dart';
import '../main.dart';
import '../enhanced_home_page.dart';

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key});

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Hasher le mot de passe
      final passwordHash = _hashPassword(_passwordController.text);
      final userName = _nameController.text.trim();
      // Normaliser l'email (minuscules, sans espaces) pour éviter les problèmes de casse
      final userEmail = _emailController.text.trim().toLowerCase();
      
      debugPrint('=== DEBUG ENREGISTREMENT ===');
      debugPrint('userName: $userName');
      debugPrint('userEmail: $userEmail');
      debugPrint('passwordHash: ${passwordHash.substring(0, 10)}...');
      
      // Sauvegarder les informations de l'utilisateur
      await prefs.setString('user_name', userName);
      await prefs.setString('user_email', userEmail);
      await prefs.setString('user_password_hash', passwordHash);
      await prefs.setBool('user_registered', true);
      await prefs.setBool('user_logged_in', true);
      await prefs.setString('registration_date', DateTime.now().toIso8601String());
      
      // Si l'option "enregistrer mes codes" est activée, sauvegarder aussi pour connexion rapide
      final saveCredentials = prefs.getBool('save_credentials') ?? false;
      if (saveCredentials) {
        await prefs.setString('saved_email', userEmail);
        await prefs.setString('saved_password_hash', passwordHash);
        debugPrint('Identifiants sauvegardés pour connexion rapide');
      }

      // Vérification que le hash a bien été sauvegardé
      final savedHash = prefs.getString('user_password_hash');
      final savedRegistered = prefs.getBool('user_registered');
      debugPrint('Vérification sauvegarde:');
      debugPrint('  savedHash: ${savedHash != null && savedHash.isNotEmpty ? "OK" : "ERREUR"}');
      debugPrint('  savedRegistered: $savedRegistered');
      
      if (savedHash == null || savedHash.isEmpty) {
        throw Exception('Erreur: Le mot de passe n\'a pas pu être sauvegardé');
      }
      
      if (savedRegistered != true) {
        throw Exception('Erreur: L\'état d\'enregistrement n\'a pas pu être sauvegardé');
      }

      if (!mounted) return;

      // Naviguer vers la page d'accueil
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const EnhancedHomePage()),
      );
    } catch (e) {
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.instance.isFrench
                ? 'Erreur lors de l\'enregistrement. Veuillez réessayer.'
                : 'Registration error. Please try again.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFrench = AppLocalizations.instance.isFrench;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primary,
              AppColors.primaryDark,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimensions.spacingXLarge),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.spacingXLarge),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Logo/Titre
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.restaurant_menu_rounded,
                              size: 60,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spacingLarge),
                          
                          // Titre
                          Text(
                            isFrench ? 'Bienvenue sur Alimenia' : 'Welcome to Alimenia',
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppDimensions.spacingSmall),
                        
                          Text(
                            isFrench 
                                ? 'Créez votre compte pour commencer'
                                : 'Create your account to get started',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppDimensions.spacingXLarge),

                          // Champ Nom
                          TextFormField(
                            controller: _nameController,
                            decoration: InputDecoration(
                              labelText: isFrench ? 'Nom' : 'Name',
                              hintText: isFrench ? 'Votre nom' : 'Your name',
                              prefixIcon: const Icon(Icons.person_outline),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                              ),
                            ),
                            textCapitalization: TextCapitalization.words,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return isFrench 
                                    ? 'Veuillez entrer votre nom'
                                    : 'Please enter your name';
                              }
                              if (value.trim().length < 2) {
                                return isFrench 
                                    ? 'Le nom doit contenir au moins 2 caractères'
                                    : 'Name must be at least 2 characters';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppDimensions.spacingMedium),

                          // Champ Email (obligatoire)
                          TextFormField(
                            controller: _emailController,
                            decoration: InputDecoration(
                              labelText: isFrench ? 'Email *' : 'Email *',
                              hintText: isFrench ? 'votre@email.com' : 'your@email.com',
                              prefixIcon: const Icon(Icons.email_outlined),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                              ),
                            ),
                            keyboardType: TextInputType.emailAddress,
                            textCapitalization: TextCapitalization.none,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return isFrench 
                                    ? 'Veuillez entrer votre email'
                                    : 'Please enter your email';
                              }
                              final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                              if (!emailRegex.hasMatch(value.trim())) {
                                return isFrench 
                                    ? 'Veuillez entrer un email valide'
                                    : 'Please enter a valid email';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppDimensions.spacingMedium),

                          // Champ Mot de passe
                          TextFormField(
                            controller: _passwordController,
                            decoration: InputDecoration(
                              labelText: isFrench ? 'Mot de passe' : 'Password',
                              hintText: isFrench ? 'Créez un mot de passe' : 'Create a password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword 
                                      ? Icons.visibility_outlined 
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                              ),
                            ),
                            obscureText: _obscurePassword,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return isFrench 
                                    ? 'Veuillez entrer un mot de passe'
                                    : 'Please enter a password';
                              }
                              if (value.length < 4) {
                                return isFrench 
                                    ? 'Le mot de passe doit contenir au moins 4 caractères'
                                    : 'Password must be at least 4 characters';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppDimensions.spacingMedium),

                          // Champ Confirmation mot de passe
                          TextFormField(
                            controller: _confirmPasswordController,
                            decoration: InputDecoration(
                              labelText: isFrench ? 'Confirmer le mot de passe' : 'Confirm password',
                              hintText: isFrench ? 'Répétez le mot de passe' : 'Repeat password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirmPassword 
                                      ? Icons.visibility_outlined 
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscureConfirmPassword = !_obscureConfirmPassword;
                                  });
                                },
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                              ),
                            ),
                            obscureText: _obscureConfirmPassword,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return isFrench 
                                    ? 'Veuillez confirmer le mot de passe'
                                    : 'Please confirm password';
                              }
                              if (value != _passwordController.text) {
                                return isFrench 
                                    ? 'Les mots de passe ne correspondent pas'
                                    : 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppDimensions.spacingXLarge),

                          // Bouton d'enregistrement
                          ElevatedButton(
                            onPressed: _isLoading ? null : _register,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppDimensions.spacingMedium,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                              ),
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : Text(
                                    isFrench ? 'Commencer' : 'Get Started',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: AppDimensions.spacingMedium),

                          // Texte informatif
                          Text(
                            isFrench 
                                ? 'En continuant, vous acceptez nos conditions d\'utilisation'
                                : 'By continuing, you agree to our terms of use',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textHint,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

