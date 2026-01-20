// login_page.dart - Page de connexion avec mot de passe

import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app_localizations.dart';
import '../main.dart';
import '../enhanced_home_page.dart';
import 'registration_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;
  String? _savedEmail;
  bool _hasSavedCredentials = false;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final saveCredentials = prefs.getBool('save_credentials') ?? false;
    
    if (saveCredentials) {
      // D'abord essayer saved_email (pour connexion rapide)
      var savedEmail = prefs.getString('saved_email') ?? '';
      
      // Si pas de saved_email, utiliser user_email comme fallback
      if (savedEmail.isEmpty) {
        savedEmail = prefs.getString('user_email') ?? '';
      }
      
      final savedPasswordHash = prefs.getString('saved_password_hash') ?? '';
      
      if (savedEmail.isNotEmpty) {
        setState(() {
          _savedEmail = savedEmail;
          _hasSavedCredentials = savedPasswordHash.isNotEmpty;
          _emailController.text = savedEmail;
        });
        debugPrint('Email chargé pour connexion rapide: $savedEmail');
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedEmail = prefs.getString('user_email') ?? '';
      final savedPasswordHash = prefs.getString('user_password_hash') ?? '';
      final isRegistered = prefs.getBool('user_registered') ?? false;

      // Debug: Afficher les valeurs pour diagnostiquer
      debugPrint('=== DEBUG CONNEXION ===');
      debugPrint('isRegistered: $isRegistered');
      debugPrint('savedEmail: $savedEmail');
      debugPrint('savedPasswordHash: ${savedPasswordHash.isNotEmpty ? "présent" : "vide"}');

      // Vérifier qu'un compte a été enregistré
      if (!isRegistered || savedPasswordHash.isEmpty) {
        debugPrint('ERREUR: Compte non enregistré ou mot de passe manquant');
        setState(() {
          _errorMessage = AppLocalizations.instance.isFrench
              ? 'Aucun compte trouvé. Veuillez vous enregistrer d\'abord.'
              : 'No account found. Please register first.';
          _isLoading = false;
        });
        return;
      }

      final enteredEmail = _emailController.text.trim();
      final enteredPasswordHash = _hashPassword(_passwordController.text);

      debugPrint('enteredEmail: $enteredEmail');
      debugPrint('enteredPasswordHash: ${enteredPasswordHash.substring(0, 10)}...');
      debugPrint('savedPasswordHash: ${savedPasswordHash.substring(0, 10)}...');

      // Vérifier que l'email est fourni (obligatoire maintenant)
      if (enteredEmail.isEmpty) {
        debugPrint('ERREUR: Email manquant');
        setState(() {
          _errorMessage = AppLocalizations.instance.isFrench
              ? 'Veuillez entrer votre email'
              : 'Please enter your email';
          _isLoading = false;
        });
        return;
      }

      // Vérifier que l'email correspond (comparaison insensible à la casse)
      if (savedEmail.isEmpty) {
        debugPrint('ERREUR: Aucun email enregistré');
        setState(() {
          _errorMessage = AppLocalizations.instance.isFrench
              ? 'Aucun compte trouvé avec cet email. Veuillez vous enregistrer d\'abord.'
              : 'No account found with this email. Please register first.';
          _isLoading = false;
        });
        return;
      }
      
      // Normaliser les emails pour la comparaison (minuscules, sans espaces)
      final normalizedEnteredEmail = enteredEmail.toLowerCase().trim();
      final normalizedSavedEmail = savedEmail.toLowerCase().trim();
      
      if (normalizedEnteredEmail != normalizedSavedEmail) {
        debugPrint('ERREUR: Email ne correspond pas');
        debugPrint('  Entré: "$normalizedEnteredEmail"');
        debugPrint('  Sauvegardé: "$normalizedSavedEmail"');
        setState(() {
          _errorMessage = AppLocalizations.instance.isFrench
              ? 'Email incorrect. Email enregistré: $savedEmail'
              : 'Incorrect email. Registered email: $savedEmail';
          _isLoading = false;
        });
        return;
      }

      // Vérifier le mot de passe (obligatoire)
      if (enteredPasswordHash != savedPasswordHash) {
        debugPrint('ERREUR: Mot de passe ne correspond pas');
        // Ne pas effacer le mot de passe, juste afficher l'erreur
        setState(() {
          _errorMessage = AppLocalizations.instance.isFrench
              ? 'Mot de passe incorrect. Veuillez réessayer.'
              : 'Incorrect password. Please try again.';
          _isLoading = false;
        });
        // Ne pas effacer le champ mot de passe, juste le focus
        _passwordController.selection = TextSelection.fromPosition(
          TextPosition(offset: _passwordController.text.length),
        );
        return;
      }

      debugPrint('SUCCÈS: Connexion réussie');
      
      // Enregistrer les identifiants si l'option est activée
      final saveCredentials = prefs.getBool('save_credentials') ?? false;
      if (saveCredentials) {
        // Sauvegarder l'email et le hash du mot de passe pour la connexion rapide
        await prefs.setString('saved_email', normalizedEnteredEmail);
        await prefs.setString('saved_password_hash', enteredPasswordHash);
        debugPrint('Identifiants sauvegardés pour connexion rapide');
        // Mettre à jour les variables d'état
        setState(() {
          _savedEmail = normalizedEnteredEmail;
          _hasSavedCredentials = true;
        });
      } else {
        // Supprimer les identifiants sauvegardés si l'option est désactivée
        await prefs.remove('saved_email');
        await prefs.remove('saved_password_hash');
        setState(() {
          _savedEmail = null;
          _hasSavedCredentials = false;
        });
      }
      
      // Connexion réussie
      await prefs.setBool('user_logged_in', true);
      await prefs.setString('last_login_date', DateTime.now().toIso8601String());

      if (!mounted) return;

      // Naviguer vers la page d'accueil
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const EnhancedHomePage()),
      );
    } catch (e) {
      if (!mounted) return;
      
      setState(() {
        _errorMessage = AppLocalizations.instance.isFrench
            ? 'Erreur lors de la connexion. Veuillez réessayer.'
            : 'Login error. Please try again.';
        _isLoading = false;
      });
    }
  }

  Future<void> _showResetDialog(BuildContext context) async {
    final isFrench = AppLocalizations.instance.isFrench;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isFrench ? 'Réinitialiser le compte' : 'Reset Account'),
        content: Text(
          isFrench
              ? 'Cette action supprimera toutes vos données d\'enregistrement. Vous devrez créer un nouveau compte. Êtes-vous sûr ?'
              : 'This action will delete all your registration data. You will need to create a new account. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(isFrench ? 'Annuler' : 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
            ),
            child: Text(isFrench ? 'Réinitialiser' : 'Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('user_name');
        await prefs.remove('user_email');
        await prefs.remove('user_password_hash');
        await prefs.setBool('user_registered', false);
        await prefs.setBool('user_logged_in', false);
        
        if (context.mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const RegistrationPage()),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isFrench
                    ? 'Erreur lors de la réinitialisation'
                    : 'Reset error',
              ),
              backgroundColor: AppColors.error,
            ),
          );
        }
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
                              Icons.lock_outline_rounded,
                              size: 60,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spacingLarge),
                          
                          // Titre
                          Text(
                            isFrench ? 'Connexion' : 'Login',
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppDimensions.spacingSmall),
                        
                          Text(
                            isFrench 
                                ? 'Connectez-vous à votre compte'
                                : 'Sign in to your account',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppDimensions.spacingXLarge),

                          // Message d'erreur
                          if (_errorMessage != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.error.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                                border: Border.all(color: AppColors.error.withOpacity(0.3)),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.error_outline, color: AppColors.error, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMessage!,
                                      style: TextStyle(
                                        color: AppColors.error,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppDimensions.spacingMedium),
                          ],

                          // Champ Email (obligatoire) avec autocomplete
                          Autocomplete<String>(
                            initialValue: _savedEmail != null 
                                ? TextEditingValue(text: _savedEmail!)
                                : null,
                            optionsBuilder: (TextEditingValue textEditingValue) {
                              if (textEditingValue.text.isEmpty && _savedEmail != null) {
                                return [_savedEmail!];
                              }
                              if (textEditingValue.text.isNotEmpty && _savedEmail != null) {
                                if (_savedEmail!.toLowerCase().contains(
                                    textEditingValue.text.toLowerCase())) {
                                  return [_savedEmail!];
                                }
                              }
                              return [];
                            },
                            onSelected: (String email) {
                              _emailController.text = email;
                            },
                            fieldViewBuilder: (
                              BuildContext context,
                              TextEditingController textEditingController,
                              FocusNode focusNode,
                              VoidCallback onFieldSubmitted,
                            ) {
                              // Synchroniser avec notre contrôleur
                              if (textEditingController.text != _emailController.text) {
                                textEditingController.text = _emailController.text;
                              }
                              _emailController.addListener(() {
                                if (textEditingController.text != _emailController.text) {
                                  textEditingController.text = _emailController.text;
                                }
                              });
                              
                              return TextFormField(
                                controller: textEditingController,
                                focusNode: focusNode,
                                decoration: InputDecoration(
                                  labelText: isFrench ? 'Email *' : 'Email *',
                                  hintText: isFrench ? 'votre@email.com' : 'your@email.com',
                                  prefixIcon: const Icon(Icons.email_outlined),
                                  suffixIcon: _hasSavedCredentials && _savedEmail != null
                                      ? IconButton(
                                          icon: const Icon(Icons.history, size: 20),
                                          tooltip: isFrench 
                                              ? 'Email enregistré'
                                              : 'Saved email',
                                          onPressed: () {
                                            _emailController.text = _savedEmail!;
                                            textEditingController.text = _savedEmail!;
                                          },
                                        )
                                      : null,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                                  ),
                                ),
                                keyboardType: TextInputType.emailAddress,
                                textCapitalization: TextCapitalization.none,
                                onFieldSubmitted: (String value) {
                                  onFieldSubmitted();
                                },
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
                              );
                            },
                          ),
                          const SizedBox(height: AppDimensions.spacingMedium),

                          // Champ Mot de passe avec indication
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextFormField(
                                controller: _passwordController,
                                decoration: InputDecoration(
                                  labelText: isFrench ? 'Mot de passe' : 'Password',
                                  hintText: isFrench ? 'Votre mot de passe' : 'Your password',
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (_hasSavedCredentials)
                                        IconButton(
                                          icon: const Icon(Icons.history, size: 20),
                                          tooltip: isFrench 
                                              ? 'Vous avez un mot de passe enregistré'
                                              : 'You have a saved password',
                                          onPressed: () {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  isFrench
                                                      ? 'Saisissez le mot de passe que vous avez enregistré'
                                                      : 'Enter the password you saved',
                                                ),
                                                duration: const Duration(seconds: 2),
                                              ),
                                            );
                                          },
                                        ),
                                      IconButton(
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
                                    ],
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                                  ),
                                ),
                                obscureText: _obscurePassword,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return isFrench 
                                        ? 'Veuillez entrer votre mot de passe'
                                        : 'Please enter your password';
                                  }
                                  if (value.length < 4) {
                                    return isFrench 
                                        ? 'Le mot de passe doit contenir au moins 4 caractères'
                                        : 'Password must be at least 4 characters';
                                  }
                                  return null;
                                },
                              ),
                              if (_hasSavedCredentials)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        size: 16,
                                        color: AppColors.textHint,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        isFrench
                                            ? 'Vous avez un mot de passe enregistré'
                                            : 'You have a saved password',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textHint,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppDimensions.spacingXLarge),

                          // Bouton de connexion
                          ElevatedButton(
                            onPressed: _isLoading ? null : _login,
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
                                    isFrench ? 'Se connecter' : 'Sign In',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: AppDimensions.spacingMedium),

                          // Lien vers la page d'enregistrement
                          TextButton(
                            onPressed: _isLoading ? null : () {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(builder: (context) => const RegistrationPage()),
                              );
                            },
                            child: Text(
                              isFrench 
                                  ? 'Créer un nouveau compte'
                                  : 'Create a new account',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spacingSmall),

                          // Bouton de réinitialisation (en cas de problème)
                          TextButton(
                            onPressed: _isLoading ? null : () => _showResetDialog(context),
                            child: Text(
                              isFrench 
                                  ? 'Réinitialiser mon compte'
                                  : 'Reset my account',
                              style: TextStyle(
                                color: AppColors.textHint,
                                fontSize: 12,
                              ),
                            ),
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

