// enhanced_scanner_page.dart - Scanner amélioré avec codes-barres, factures et images

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart' if (dart.library.html) '../../utils/mobile_scanner_stub.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/modern_theme.dart';
import '../../theme/app_theme.dart';
import '../../app_localizations.dart';
import '../../services/price_history_service.dart';
import '../../services/grocery_cost_service.dart' show GroceryStore, Province, GroceryCostService;
import 'base_storage_page.dart'; // Pour utiliser la classe Ingredient
import 'ingredient_categories.dart'; // Pour CategoryManager

class EnhancedScannerPage extends StatefulWidget {
  const EnhancedScannerPage({super.key});

  @override
  State<EnhancedScannerPage> createState() => _EnhancedScannerPageState();
}

class _EnhancedScannerPageState extends State<EnhancedScannerPage>
    with TickerProviderStateMixin {
  final MobileScannerController _barcodeController = MobileScannerController();
  XFile? _selectedImage;
  final ImagePicker _imagePicker = ImagePicker();
  
  bool _isProcessing = false;
  String _statusMessage = AppLocalizations.instance.readyToScan;
  Map<String, dynamic>? _scannedProduct;
  double _detectedQuantity = 1.0;
  String _detectedUnit = 'pièce(s)';
  
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  // Scanner de code-barres
  Future<void> _handleBarcodeScan(BarcodeCapture capture) async {
    if (_isProcessing) return;
    
    final barcode = capture.barcodes.first.rawValue;
    if (barcode == null || barcode.isEmpty) return;

    setState(() {
      _isProcessing = true;
      _statusMessage = AppLocalizations.instance.codeDetected.replaceAll('%s', barcode);
    });

    HapticFeedback.mediumImpact();
    _barcodeController.stop();

    final productData = await _fetchProductFromBarcode(barcode);
    
    if (productData != null) {
      setState(() {
        _scannedProduct = productData;
        _detectedQuantity = _extractQuantityFromProduct(productData);
        _detectedUnit = _extractUnitFromProduct(productData);
        _statusMessage = AppLocalizations.instance.productFound;
      });
      _showProductDialog();
    } else {
      setState(() {
        _isProcessing = false;
        _statusMessage = AppLocalizations.instance.productNotFound;
      });
    }
  }

  // Récupérer les données du produit depuis Open Food Facts
  Future<Map<String, dynamic>?> _fetchProductFromBarcode(String barcode) async {
    try {
      final url = Uri.parse('https://world.openfoodfacts.org/api/v2/product/$barcode.json');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 1 && data['product'] != null) {
          return data['product'];
        }
      }
    } catch (e) {
      debugPrint('Erreur API Open Food Facts: $e');
    }
    return null;
  }

  // Extraire la quantité du produit
  double _extractQuantityFromProduct(Map<String, dynamic> product) {
    // Essayer de trouver la quantité dans différents champs
    if (product['quantity'] != null) {
      final qtyStr = product['quantity'].toString();
      final match = RegExp(r'(\d+\.?\d*)').firstMatch(qtyStr);
      if (match != null) {
        return double.tryParse(match.group(1) ?? '1') ?? 1.0;
      }
    }
    if (product['product_quantity'] != null) {
      return double.tryParse(product['product_quantity'].toString()) ?? 1.0;
    }
    return 1.0;
  }

  // Extraire l'unité du produit
  String _extractUnitFromProduct(Map<String, dynamic> product) {
    if (product['quantity'] != null) {
      final qtyStr = product['quantity'].toString().toLowerCase();
      if (qtyStr.contains('kg') || qtyStr.contains('g')) return 'g';
      if (qtyStr.contains('l') || qtyStr.contains('ml')) return 'ml';
      if (qtyStr.contains('unité') || qtyStr.contains('unit')) return 'unité';
    }
    return 'unité';
  }

  // Scanner une facture (image avec OCR)
  Future<void> _scanReceipt() async {
    final image = await _imagePicker.pickImage(source: ImageSource.camera);
    if (image == null) return;

    setState(() {
      _selectedImage = image;
      _isProcessing = true;
      _statusMessage = AppLocalizations.instance.analyzingReceipt;
    });

    HapticFeedback.mediumImpact();

    try {
      // Utiliser Gemini Vision pour analyser la facture
      final products = await _analyzeReceiptWithAI(image);
      
      setState(() {
        _isProcessing = false;
      });

      if (products.isNotEmpty) {
        _showReceiptProductsDialog(products);
      } else {
        _showErrorDialog('Aucun produit détecté sur la facture. Veuillez réessayer avec une image plus claire.');
      }
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });
      _showErrorDialog('Erreur lors de l\'analyse de la facture: ${e.toString()}');
    }
  }

  // Scanner une image depuis la galerie
  Future<void> _scanImageFromGallery() async {
    final image = await _imagePicker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    await _processImage(image);
  }

  // Prendre une photo avec l'appareil photo
  Future<void> _takePhoto() async {
    final image = await _imagePicker.pickImage(source: ImageSource.camera);
    if (image == null) return;
    await _processImage(image);
  }

  // Traiter l'image (galerie ou appareil photo)
  Future<void> _processImage(XFile imageFile) async {
    setState(() {
      _selectedImage = imageFile;
      _isProcessing = true;
      _statusMessage = 'Analyse de l\'image... (reconnaissance de plusieurs produits possible)';
    });

    HapticFeedback.mediumImpact();

    try {
      // Utiliser Gemini Vision pour reconnaître les produits (peut être plusieurs)
      final result = await _recognizeProductWithAI(imageFile);
      
      setState(() {
        _isProcessing = false;
      });

      // Vérifier si plusieurs produits ont été détectés
      if (result.containsKey('items') && (result['items'] as List).isNotEmpty) {
        final products = (result['items'] as List).map((item) => {
          'name': item['name'] ?? 'Produit non identifié',
          'quantity': (item['quantity'] ?? 1.0).toDouble(),
          'unit': item['unit'] ?? 'pièce(s)',
          'price': null, // Pas de prix pour une photo
        }).toList();
        
        // Afficher le dialogue avec plusieurs produits (comme pour les factures)
        _showReceiptProductsDialog(products);
      } else if (result.containsKey('product_name')) {
        // Format ancien (un seul produit) - pour compatibilité
        setState(() {
          _scannedProduct = result;
          _detectedQuantity = (result['detected_quantity'] ?? 1.0).toDouble();
          _detectedUnit = result['detected_unit'] ?? 'pièce(s)';
        });
        _showProductDialog();
      } else {
        // Aucun produit détecté
        _showErrorDialog('Aucun produit alimentaire détecté dans l\'image. Veuillez réessayer avec une image plus claire.');
      }
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });
      _showErrorDialog('Erreur lors de la reconnaissance: ${e.toString()}');
    }
  }

  // Convertir une image en base64
  Future<String> _imageToBase64(XFile imageFile) async {
    final bytes = await imageFile.readAsBytes();
    return base64Encode(bytes);
  }

  // Widget pour afficher une image depuis XFile (compatible web)
  Widget _buildImageFromXFile(XFile imageFile, {double? height, BoxFit fit = BoxFit.cover}) {
    // Utiliser Image.memory sur toutes les plateformes (XFile.readAsBytes() fonctionne partout)
    return FutureBuilder<List<int>>(
      future: imageFile.readAsBytes(),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Image.memory(
            Uint8List.fromList(snapshot.data!),
            height: height,
            fit: fit,
          );
        }
        return SizedBox(
          height: height,
          child: const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }

  /// Parse un format texte brut (ex: "name ail haché quantity 1 unit kg") en liste d'items
  List<Map<String, dynamic>> _parseTextFormatToItems(String text) {
    final items = <Map<String, dynamic>>[];
    
    // Patterns pour détecter les produits dans le format texte
    // Exemples: "name ail haché quantity 1 unit kg" ou "nom: Ail, quantité: 1, unité: kg"
    
    // Pattern 1: "name X quantity Y unit Z" - Format: "name ail haché quantity 1 unit kg"
    // Pattern amélioré : capturer le nom (peut contenir plusieurs mots) jusqu'à "quantity"
    // Format exact attendu : "name [nom avec espaces] quantity [nombre] unit [unité]"
    final pattern1 = RegExp(r'name\s+(.+?)\s+quantity\s+([0-9.]+)\s+unit\s+([^\s\n\r,]+)', caseSensitive: false, dotAll: true);
    final matches1 = pattern1.allMatches(text);
    
    for (final match in matches1) {
      final name = match.group(1)?.trim() ?? 'Produit inconnu';
      final quantityStr = match.group(2);
      final unitStr = match.group(3)?.trim();
      
      final quantity = quantityStr != null ? (double.tryParse(quantityStr) ?? 1.0) : 1.0;
      final unit = unitStr ?? 'pièce(s)';
      
      if (name.isNotEmpty && name.length > 1) {
        items.add({
          'name': name,
          'quantity': quantity,
          'unit': unit,
        });
        debugPrint('✅ Produit parsé (pattern 1): name="$name", quantity=$quantity, unit="$unit"');
      }
    }
    
    // Pattern 1b: Format avec quantity/unit optionnels
    if (items.isEmpty) {
      final pattern1b = RegExp(r'name\s+([^\n\r]+?)(?:\s+quantity\s+([0-9.]+))?(?:\s+unit\s+([^\s\n\r,]+))?', caseSensitive: false, dotAll: true);
      final matches1b = pattern1b.allMatches(text);
      
      for (final match in matches1b) {
        var name = match.group(1)?.trim() ?? 'Produit inconnu';
        // Nettoyer le nom (enlever "quantity" ou "unit" si capturés par erreur)
        name = name.replaceAll(RegExp(r'\s+quantity\s+.*$', caseSensitive: false), '').trim();
        final quantityStr = match.group(2);
        final unitStr = match.group(3)?.trim();
        
        final quantity = quantityStr != null ? (double.tryParse(quantityStr) ?? 1.0) : 1.0;
        final unit = unitStr ?? 'pièce(s)';
        
        if (name.isNotEmpty && name.length > 1 && !name.toLowerCase().startsWith('quantity')) {
          items.add({
            'name': name,
            'quantity': quantity,
            'unit': unit,
          });
          debugPrint('✅ Produit parsé (pattern 1b): name="$name", quantity=$quantity, unit="$unit"');
        }
      }
    }
    
    // Pattern 2: Format avec deux-points "nom: X, quantité: Y, unité: Z"
    if (items.isEmpty) {
      final pattern2 = RegExp(r'(?:nom|name)[:：]\s*([^,]+?)(?:[,，]\s*(?:quantité|quantity)[:：]\s*([0-9.]+))?(?:[,，]\s*(?:unité|unit)[:：]\s*([^\s,]+))?', caseSensitive: false);
      final matches2 = pattern2.allMatches(text);
      
      for (final match in matches2) {
        final name = match.group(1)?.trim() ?? 'Produit inconnu';
        final quantity = double.tryParse(match.group(2) ?? '1.0') ?? 1.0;
        final unit = match.group(3)?.trim() ?? 'pièce(s)';
        
        items.add({
          'name': name,
          'quantity': quantity,
          'unit': unit,
        });
      }
    }
    
    // Pattern 3: Si on trouve juste un nom de produit (fallback simple)
    if (items.isEmpty && text.trim().isNotEmpty && !text.trim().startsWith('{')) {
      // Essayer d'extraire au moins le nom du produit
      final lines = text.split(RegExp(r'[\n\r]+'));
      for (final line in lines) {
        final trimmedLine = line.trim();
        if (trimmedLine.isNotEmpty && !trimmedLine.toLowerCase().contains('json') && !trimmedLine.toLowerCase().contains('items')) {
          // Extraire le nom (tout ce qui n'est pas un nombre ou une unité)
          final nameMatch = RegExp(r'([a-zA-ZÀ-ÿ\s]+)', caseSensitive: false).firstMatch(trimmedLine);
          if (nameMatch != null) {
            final name = nameMatch.group(1)?.trim() ?? '';
            if (name.length > 2) { // Ignorer les mots trop courts
              // Extraire quantité et unité si présents
              final qtyMatch = RegExp(r'([0-9.]+)\s*([a-zA-Z]+)?').firstMatch(trimmedLine);
              final quantity = qtyMatch != null ? (double.tryParse(qtyMatch.group(1) ?? '1.0') ?? 1.0) : 1.0;
              final unit = qtyMatch?.group(2)?.trim() ?? 'pièce(s)';
              
              items.add({
                'name': name,
                'quantity': quantity,
                'unit': unit,
              });
              break; // Prendre seulement le premier produit trouvé
            }
          }
        }
      }
    }
    
    debugPrint('📋 Items parsés depuis format texte: ${items.length}');
    return items;
  }

  // Reconnaître un produit avec Gemini Vision
  Future<Map<String, dynamic>> _recognizeProductWithAI(XFile imageFile) async {
    // Cette méthode peut maintenant retourner plusieurs produits dans un format {'items': [...]}
    try {
      final imageBase64 = await _imageToBase64(imageFile);
      final mimeType = imageFile.path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      
      // Récupérer la clé API depuis .env ou utiliser la valeur par défaut
      final geminiApiKey = dotenv.env['GEMINI_API_KEY'] ?? 'AIzaSyCaOs259kb5xQNjs2zsIkE2-Srcx5Z3e5Q';
      
      if (geminiApiKey.isEmpty) {
        throw Exception('Clé API Gemini non configurée. Veuillez ajouter GEMINI_API_KEY dans le fichier .env');
      }
      
      // Debug: Afficher les 4 premiers caractères de la clé API
      debugPrint('🔑 Clé utilisée (4 premiers caractères) : ${geminiApiKey.substring(0, 4)}...');
      
      // Utiliser la même URL que le générateur de recettes (gemini-2.0-flash)
      final endpoints = [
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent',
      ];
      
      for (final endpoint in endpoints) {
        final prompt = '''Analyse cette image et identifie TOUS les produits alimentaires visibles (frigo, garde-manger, étagère, etc.).

INSTRUCTIONS STRICTES:
1. Liste TOUS les produits alimentaires distincts visibles sur l'image (ex: lait, tomates, pommes, œufs, pain, viande, fromage, yaourt, etc.)
2. Si c'est un aliment en vrac ou sans emballage, identifie-le par son nom (ex: pommes, carottes, filets de poulet, œufs) en te basant sur la forme et la couleur.
3. Pour chaque produit, détecte la QUANTITÉ si visible (ex: 500g, 1L, 12 unités, 4 pièces). Si non visible, estime une quantité raisonnable :
   - Pour un seul item visible : 1.0
   - Pour plusieurs items du même type : compte le nombre visible (ex: 4 pommes = 4.0)
   - Pour des emballages : utilise la quantité indiquée sur l'emballage
4. Détecte l'UNITÉ si visible (g, kg, L, ml, pièce, unité, canne(s), boîte(s)). Pour les items en vrac, utilise « pièce(s) » pour les fruits/légumes/œufs individuels et « kg » si plusieurs items en vrac sont visibles.
5. Si plusieurs produits identiques sont visibles (ex: 2 bouteilles de lait), compte-les et indique la quantité totale.

🔍 IDENTIFICATION CRITIQUE - CATÉGORIE ET STOCKAGE :
Pour CHAQUE produit, tu DOIS déterminer :
- Si c'est FRAIS, EN CONSERVE (boîte/canne), SEC, ou ÉPICE
- La CATÉGORIE précise selon la liste ci-dessous
- Le STOCKAGE approprié : "ingredients_frigo", "ingredients_gardemanger", ou "ingredients_epices"

📋 CATÉGORIES DISPONIBLES :
FRIGO (ingredients_frigo) :
- fruits_legumes : Fruits et légumes FRAIS (tomates fraîches, pommes, carottes, salade, etc.)
- viandes_poissons : Viandes et poissons FRAIS (poulet, bœuf, saumon frais, etc.)
- produits_laitiers_oeufs : Produits laitiers et œufs (lait, fromage, yaourt, œufs, etc.)
- boulangerie : Pain et produits de boulangerie
- condiments_epices : Condiments frais (mayonnaise, ketchup, moutarde, pesto frais)
- divers : Autres produits frais

GARDE-MANGER (ingredients_gardemanger) :
- cereales_pates : Céréales et pâtes (riz, quinoa, pâtes, couscous, farine, etc.)
- conserves : TOUS les produits EN CONSERVE/BOÎTE/CANNE :
  * Légumes en conserve (tomates en conserve, maïs en conserve, petits pois en conserve, soupe en conserve, etc.)
  * Légumineuses en conserve (haricots, pois chiches, lentilles en conserve)
  * Poissons en conserve (thon, sardines, maquereau en conserve)
  * Tout produit dans une boîte ou canne (soupe, légumes, fruits, etc.)
- produits_secs : Produits secs (sucre, farine, chocolat, fruits secs, noix, biscuits)
- condiments_epices : Condiments et épices sèches (huile, vinaigre, sauce soja, épices en poudre)
- boissons : Boissons (eau, jus, soda, café, thé)
- boulangerie : Pain (peut être dans les deux)
- divers : Autres produits secs ou stables

ÉPICES (ingredients_epices) :
- epices_douces : Épices douces (cannelle, vanille, curcuma, muscade, cumin, etc.)
- epices_fortes : Épices fortes (piment, poivre, paprika, cayenne, etc.)
- herbes : Herbes séchées (thym, romarin, origan, basilic séché, etc.)
- melanges : Mélanges d'épices (curry, garam masala, herbes de Provence, etc.)
- divers : Autres épices

⚠️ RÈGLES CRITIQUES POUR LE STOCKAGE :
- PRODUITS EN CONSERVE/BOÎTE/CANNE → Toujours "ingredients_gardemanger" avec catégorie "conserves"
  Exemples: "Soupe tomate en conserve", "Petits pois en conserve", "Haricots en conserve", "Thon en boîte"
- PRODUITS FRAIS → "ingredients_frigo" avec catégorie appropriée (fruits_legumes, viandes_poissons, etc.)
- CÉRÉALES/PÂTES secs → "ingredients_gardemanger" avec catégorie "cereales_pates"
- ÉPICES (sel, poivre, épices en poudre) → "ingredients_epices" avec catégorie appropriée

⚠️ CRITIQUE - FORMAT DE RÉPONSE OBLIGATOIRE :
Tu DOIS répondre UNIQUEMENT avec un objet JSON valide, sans aucun texte avant ou après.
Ne mets PAS de texte explicatif, ne mets PAS de markdown, ne mets PAS de commentaires.
Juste le JSON brut, rien d'autre.

Format JSON EXACT à utiliser :
{
  "items": [
    {
      "name": "nom du produit en français",
      "quantity": nombre,
      "unit": "unité",
      "category": "id_de_catégorie",
      "storage": "ingredients_frigo" ou "ingredients_gardemanger" ou "ingredients_epices"
    }
  ]
}

Exemples de réponses VALIDES :
Exemple 1 (produit frais):
{
  "items": [
    {"name": "Tomates fraîches", "quantity": 6.0, "unit": "pièce(s)", "category": "fruits_legumes", "storage": "ingredients_frigo"}
  ]
}

Exemple 2 (conserves):
{
  "items": [
    {"name": "Soupe tomate en conserve", "quantity": 2.0, "unit": "canne(s)", "category": "conserves", "storage": "ingredients_gardemanger"},
    {"name": "Petits pois en conserve", "quantity": 1.0, "unit": "boîte(s)", "category": "conserves", "storage": "ingredients_gardemanger"}
  ]
}

Exemple 3 (mixte):
{
  "items": [
    {"name": "Lait 2%", "quantity": 2.0, "unit": "L", "category": "produits_laitiers_oeufs", "storage": "ingredients_frigo"},
    {"name": "Riz basmati", "quantity": 500.0, "unit": "g", "category": "cereales_pates", "storage": "ingredients_gardemanger"},
    {"name": "Cannelle en poudre", "quantity": 1.0, "unit": "pièce(s)", "category": "epices_douces", "storage": "ingredients_epices"}
  ]
}

INTERDIT : Ne pas utiliser de format texte comme "name X quantity Y". Tu DOIS utiliser uniquement le format JSON ci-dessus avec "category" et "storage" pour CHAQUE produit.''';

        final response = await http.post(
          Uri.parse('$endpoint?key=$geminiApiKey'),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': prompt},
                  {
                    'inline_data': {
                      'mime_type': mimeType,
                      'data': imageBase64,
                    },
                  },
                ],
              },
            ],
            'generationConfig': {
              'temperature': 0.1,
              'maxOutputTokens': 2000, // Plus de tokens pour permettre plusieurs produits
            },
          }),
        );

        // Log de la réponse pour déboguer
        debugPrint('🔍 Réponse API - Status: ${response.statusCode}');
        debugPrint('🔍 Endpoint utilisé: $endpoint');
        
        if (response.statusCode != 200) {
          debugPrint('❌ ERREUR GOOGLE DÉTAILLÉE : ${response.body}');
          try {
            final errorData = json.decode(response.body);
            final errorMessage = errorData['error']?['message'] ?? 'Erreur API inconnue';
            throw Exception('Erreur API (${response.statusCode}): $errorMessage');
          } catch (e) {
            throw Exception('Erreur API (${response.statusCode}): ${response.body}');
          }
        }
    
        final data = json.decode(response.body);
        debugPrint('✅ Données reçues');
        
        final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? '';
        debugPrint('📝 Texte complet reçu: $text');
        debugPrint('📝 Texte extrait (premiers 500 caractères): ${text.length > 500 ? text.substring(0, 500) + "..." : text}');
        
        if (text.isEmpty) {
          throw Exception('Réponse API vide - aucun texte retourné par Gemini');
        }
        
        // Nettoyer le texte (retirer markdown, espaces en trop, etc.)
        String cleanedText = text.trim();
        cleanedText = cleanedText.replaceAll(RegExp(r'```json\s*'), '');
        cleanedText = cleanedText.replaceAll(RegExp(r'```\s*'), '');
        cleanedText = cleanedText.replaceAll(RegExp(r'`'), '');
        
        // Essayer d'extraire le JSON avec plusieurs méthodes
        Map<String, dynamic> imageData;
        List<dynamic> items = [];
        
        try {
          // Méthode 1 : Chercher un objet JSON complet avec accolades (trouver le premier { et le dernier })
          final firstBrace = cleanedText.indexOf('{');
          final lastBrace = cleanedText.lastIndexOf('}');
          
          if (firstBrace != -1 && lastBrace != -1 && lastBrace > firstBrace) {
            final jsonString = cleanedText.substring(firstBrace, lastBrace + 1);
            debugPrint('📦 JSON extrait: $jsonString');
            
            // Nettoyer encore plus le JSON (retirer les caractères invalides)
            String finalJson = jsonString
                .replaceAll(RegExp(r'[\u200B-\u200D\uFEFF]'), '') // Retirer les caractères invisibles
                .trim();
            
            try {
              imageData = json.decode(finalJson) as Map<String, dynamic>;
              items = imageData['items'] as List? ?? [];
              
              // Si le format ancien est utilisé (un seul produit), le convertir
              if (items.isEmpty && imageData.containsKey('product_name')) {
                items = [
                  {
                    'name': imageData['product_name'] ?? 'Produit non identifié',
                    'quantity': imageData['detected_quantity'] ?? 1.0,
                    'unit': imageData['detected_unit'] ?? 'pièce(s)',
                  }
                ];
              }
              debugPrint('✅ JSON parsé avec succès: ${items.length} items');
            } catch (jsonError) {
              debugPrint('❌ Erreur décodage JSON: $jsonError');
              debugPrint('📦 JSON qui a échoué: $finalJson');
              // JSON mal formé, essayer le parsing texte
              items = _parseTextFormatToItems(cleanedText);
              if (items.isEmpty) {
                throw Exception('JSON mal formé et parsing texte échoué');
              }
            }
          } else {
            // Pas d'accolades trouvées, essayer directement le parsing texte
            debugPrint('⚠️ Aucune accolade trouvée, tentative de parsing format texte...');
            items = _parseTextFormatToItems(cleanedText);
            if (items.isEmpty) {
              throw Exception('Format de réponse non reconnu - pas d\'accolades JSON et parsing texte vide');
            }
          }
        } catch (e) {
          debugPrint('❌ Erreur parsing générale: $e');
          debugPrint('📝 Texte qui a causé l\'erreur: $cleanedText');
          
          // Dernier recours : Parser le format texte brut
          try {
            items = _parseTextFormatToItems(cleanedText);
            if (items.isEmpty) {
              throw Exception('Format de réponse invalide - JSON non trouvé et parsing texte échoué. Texte: ${cleanedText.substring(0, 200)}...');
            }
          } catch (e2) {
            debugPrint('❌ Échec parsing format texte: $e2');
            throw Exception('Format de réponse invalide - Impossible de parser. Erreur JSON: $e. Erreur texte: $e2. Texte reçu (premiers 200 chars): ${cleanedText.substring(0, cleanedText.length > 200 ? 200 : cleanedText.length)}...');
          }
        }
        
        debugPrint('✅ ${items.length} produit(s) identifié(s) dans l\'image');
        
        // Convertir en format compatible avec _showReceiptProductsDialog
        final products = items.map((item) {
          final itemMap = item is Map<String, dynamic> ? item : item as Map;
          final detectedCategory = itemMap['category'] as String?;
          final detectedStorage = itemMap['storage'] as String?;
          
          return {
            'name': itemMap['name'] ?? 'Produit non identifié',
            'quantity': (itemMap['quantity'] ?? itemMap['detected_quantity'] ?? 1.0).toDouble(),
            'unit': itemMap['unit'] ?? itemMap['detected_unit'] ?? 'pièce(s)',
            'category': detectedCategory, // Catégorie détectée par l'IA
            'storage': detectedStorage, // Stockage détecté par l'IA
            'price': null, // Pas de prix pour une photo de frigo
          };
        }).toList();
        
        return {'items': products};
      }
      
      throw Exception('Aucun endpoint disponible');
    } catch (e) {
      debugPrint('Erreur reconnaissance produit: $e');
      rethrow;
    }
  }

  // Analyser une facture avec Gemini Vision
  Future<List<Map<String, dynamic>>> _analyzeReceiptWithAI(XFile imageFile) async {
    try {
      final imageBase64 = await _imageToBase64(imageFile);
      final mimeType = imageFile.path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      
      // Récupérer la clé API depuis .env ou utiliser la valeur par défaut
      final geminiApiKey = dotenv.env['GEMINI_API_KEY'] ?? 'AIzaSyCaOs259kb5xQNjs2zsIkE2-Srcx5Z3e5Q';
      
      if (geminiApiKey.isEmpty) {
        throw Exception('Clé API Gemini non configurée. Veuillez ajouter GEMINI_API_KEY dans le fichier .env');
      }
      
      // Debug: Afficher les 4 premiers caractères de la clé API
      debugPrint('🔑 Clé utilisée (4 premiers caractères) : ${geminiApiKey.substring(0, 4)}...');
      
      // Utiliser la même URL que le générateur de recettes (gemini-1.5-flash)
      final endpoints = [
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent',
      ];
      
      for (final endpoint in endpoints) {
        final prompt = '''Analyse cette image de facture/reçu d'épicerie et extrais TOUS les produits alimentaires avec leurs PRIX, CATÉGORIES et STOCKAGE.

INSTRUCTIONS STRICTES:
1. Liste TOUS les produits alimentaires visibles sur la facture
2. Pour chaque produit, détecte:
   - Le nom du produit
   - Le PRIX (en dollars canadiens, ex: 4.99)
   - La quantité et l'unité si visibles
   - La CATÉGORIE appropriée (voir liste ci-dessous)
   - Le STOCKAGE approprié : "ingredients_frigo", "ingredients_gardemanger", ou "ingredients_epices"
3. Détecte aussi:
   - Le nom du magasin (ex: Provigo, Metro, IGA, Maxi, Super C, etc.)
   - La date d'achat (si visible sur la facture)
4. Ignore les totaux, taxes, et informations non-alimentaires

📋 CATÉGORIES ET STOCKAGE (IDENTIQUES AU PROMPT DES IMAGES) :
- PRODUITS EN CONSERVE/BOÎTE/CANNE → "ingredients_gardemanger" avec catégorie "conserves"
- PRODUITS FRAIS → "ingredients_frigo" avec catégorie appropriée (fruits_legumes, viandes_poissons, produits_laitiers_oeufs, etc.)
- CÉRÉALES/PÂTES secs → "ingredients_gardemanger" avec catégorie "cereales_pates"
- ÉPICES → "ingredients_epices" avec catégorie appropriée (epices_douces, epices_fortes, herbes, melanges)

⚠️ CRITIQUE - FORMAT DE RÉPONSE OBLIGATOIRE :
Tu DOIS répondre UNIQUEMENT avec un objet JSON valide, sans aucun texte avant ou après.
Ne mets PAS de texte explicatif, ne mets PAS de markdown, ne mets PAS de commentaires.
Juste le JSON brut, rien d'autre.

Format JSON EXACT à utiliser :
{
  "store": "nom du magasin ou null si non détecté",
  "date": "YYYY-MM-DD ou null si non détecté",
  "items": [
    {
      "name": "nom du produit",
      "price": prix_en_dollars,
      "quantity": nombre,
      "unit": "unité",
      "category": "id_de_catégorie",
      "storage": "ingredients_frigo" ou "ingredients_gardemanger" ou "ingredients_epices"
    }
  ]
}

Exemple de réponse:
{
  "store": "Provigo",
  "date": "2024-01-15",
  "items": [
    {"name": "Lait 2%", "price": 5.99, "quantity": 2.0, "unit": "L", "category": "produits_laitiers_oeufs", "storage": "ingredients_frigo"},
    {"name": "Soupe tomate en conserve", "price": 3.49, "quantity": 2.0, "unit": "canne(s)", "category": "conserves", "storage": "ingredients_gardemanger"},
    {"name": "Petits pois en conserve", "price": 2.99, "quantity": 1.0, "unit": "boîte(s)", "category": "conserves", "storage": "ingredients_gardemanger"}
  ]
}

INTERDIT : Ne pas utiliser de format texte. Tu DOIS utiliser uniquement le format JSON ci-dessus avec "category" et "storage" pour CHAQUE produit.''';

        final response = await http.post(
          Uri.parse('$endpoint?key=$geminiApiKey'),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': prompt},
                  {
                    'inline_data': {
                      'mime_type': mimeType,
                      'data': imageBase64,
                    },
                  },
                ],
              },
            ],
            'generationConfig': {
              'temperature': 0.1,
              'maxOutputTokens': 2000,
            },
          }),
        );

        // Log de la réponse pour déboguer
        debugPrint('🔍 Réponse API Facture - Status: ${response.statusCode}');
        debugPrint('🔍 Endpoint utilisé: $endpoint');
        
        if (response.statusCode != 200) {
          debugPrint('❌ ERREUR GOOGLE DÉTAILLÉE : ${response.body}');
          try {
            final errorData = json.decode(response.body);
            final errorMessage = errorData['error']?['message'] ?? 'Erreur API inconnue';
            throw Exception('Erreur API (${response.statusCode}): $errorMessage');
          } catch (e) {
            throw Exception('Erreur API (${response.statusCode}): ${response.body}');
          }
        }
        
        final data = json.decode(response.body);
        debugPrint('✅ Données facture reçues');
        
        final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? '';
        debugPrint('📝 Texte extrait (facture): ${text.substring(0, text.length > 300 ? 300 : text.length)}');
        
        if (text.isEmpty) {
          throw Exception('Réponse API vide - aucun texte retourné par Gemini');
        }
        
        // Extraire le JSON object de la réponse (pattern amélioré)
        final jsonMatch = RegExp(r'\{[\s\S]*?\}').firstMatch(text);
        if (jsonMatch == null) {
          debugPrint('⚠️ Impossible d\'extraire JSON de la réponse facture');
          throw Exception('Format de réponse invalide - JSON non trouvé');
        }
        
        final receiptData = json.decode(jsonMatch.group(0)!) as Map<String, dynamic>;
        final items = receiptData['items'] as List? ?? [];
        debugPrint('✅ ${items.length} produits extraits de la facture');
        
        if (items.isEmpty) {
          debugPrint('⚠️ Aucun produit dans la facture');
        }
        
        return items.map((p) {
          final detectedCategory = p['category'] as String?;
          final detectedStorage = p['storage'] as String?;
          return {
            'name': p['name'] ?? 'Produit inconnu',
            'price': (p['price'] ?? 0.0).toDouble(),
            'quantity': (p['quantity'] ?? 1.0).toDouble(),
            'unit': p['unit'] ?? 'pièce(s)',
            'category': detectedCategory, // Catégorie détectée par l'IA
            'storage': detectedStorage, // Stockage détecté par l'IA
            'store': receiptData['store'],
            'date': receiptData['date'],
          };
        }).toList();
      }
      
      throw Exception('Aucun endpoint disponible');
    } catch (e, stackTrace) {
      debugPrint('❌ Erreur analyse facture: $e');
      debugPrint('❌ Stack trace: $stackTrace');
      rethrow; // Re-lancer l'erreur pour qu'elle soit affichée à l'utilisateur
    }
  }

  // Afficher un dialogue d'erreur
  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Erreur'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // Afficher le dialogue de confirmation du produit
  void _showProductDialog() {
    if (_scannedProduct == null) return;

    final productName = _scannedProduct!['product_name'] ?? 
                       _scannedProduct!['product_name_fr'] ?? 
                       AppLocalizations.instance.unnamedProduct;
    
    showDialog(
      context: context,
      builder: (context) => _ProductConfirmationDialog(
        productName: productName,
        initialQuantity: _detectedQuantity,
        initialUnit: _detectedUnit,
        onSave: (storageKey, quantity, unit) {
          _saveProduct(productName, quantity, unit, storageKey);
        },
      ),
    ).then((_) {
      setState(() {
        _scannedProduct = null;
        _isProcessing = false;
        _statusMessage = AppLocalizations.instance.readyToScan;
      });
      _barcodeController.start();
    });
  }

  // Afficher le dialogue des produits de facture OU de photo de frigo
  void _showReceiptProductsDialog(List<Map<String, dynamic>> products) async {
    // Extraire les informations de la facture (magasin, date) du premier produit
    final firstProduct = products.isNotEmpty ? products.first : null;
    final storeName = firstProduct?['store'] as String?;
    final dateStr = firstProduct?['date'] as String?;
    
    // Vérifier si on a des prix (facture) ou pas (photo de frigo)
    final hasPrices = products.any((p) => p['price'] != null && p['price'] > 0);
    
    // Détecter le magasin et la province (uniquement si on a des prix/facture)
    if (hasPrices && storeName != null) {
      final prefs = await SharedPreferences.getInstance();
      final provinceStr = prefs.getString('selected_province') ?? 'quebec';
      final province = GroceryCostService.provinceFromString(provinceStr) ?? Province.quebec;
      
      GroceryStore? store;
      // Essayer de détecter le magasin depuis le nom
      final storeNameLower = storeName.toLowerCase();
      if (storeNameLower.contains('provigo')) {
        store = GroceryStore.provigo;
      } else if (storeNameLower.contains('maxi')) {
        store = GroceryStore.maxi;
      } else if (storeNameLower.contains('super c') || storeNameLower.contains('superc')) {
        store = GroceryStore.superC;
      } else if (storeNameLower.contains('iga')) {
        store = GroceryStore.iga;
      } else if (storeNameLower.contains('metro')) {
        store = GroceryStore.metro;
      } else if (storeNameLower.contains('walmart')) {
        store = GroceryStore.walmart;
      } else if (storeNameLower.contains('costco')) {
        store = GroceryStore.costco;
      }
      
      // Générer un ID unique pour cette facture
      final receiptId = DateTime.now().millisecondsSinceEpoch.toString();
      
      // Enregistrer les prix dans l'historique (uniquement si on a des prix)
      final itemsToRecord = products.where((p) => p['price'] != null && p['price'] > 0).map((p) => {
        'name': p['name'] as String,
        'price': p['price'] as double,
        'quantity': p['quantity'] != null ? '${p['quantity']} ${p['unit']}' : null,
        'store': store ?? GroceryStore.generic,
        'province': province,
        'date': dateStr,
      }).toList();
      
      if (itemsToRecord.isNotEmpty) {
        await PriceHistoryService.recordPricesFromReceipt(
          items: itemsToRecord,
          receiptId: receiptId,
        );
      }
    }
    
    showDialog(
      context: context,
      builder: (dialogContext) => _ReceiptProductsDialog(
        products: products,
        storeName: hasPrices ? storeName : null, // Ne pas afficher le nom du magasin si pas de prix
        dateStr: hasPrices ? dateStr : null, // Ne pas afficher la date si pas de prix
        parentContext: context, // Passer le contexte de la page principale
        saveProductFunc: _saveProduct, // Passer la fonction de sauvegarde avec paramètre silent
        onSave: (productName, quantity, unit, storageKey, detectedCategory) {
          _saveProduct(productName, quantity, unit, storageKey, detectedCategory: detectedCategory);
        },
      ),
    );
  }

  // Sauvegarder le produit dans l'inventaire avec le format Ingredient complet
  Future<bool> _saveProduct(String name, double quantity, String unit, String storageKey, {String? detectedCategory, bool silent = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final currentList = prefs.getStringList(storageKey) ?? [];
    
    // Vérifier si le produit existe déjà
    final normalizedName = name.toLowerCase().trim();
    final alreadyExists = currentList.any((item) {
      try {
        final decoded = jsonDecode(item) as Map<String, dynamic>;
        return (decoded['name'] as String? ?? '').toLowerCase().trim() == normalizedName;
      } catch (_) {
        return false;
      }
    });
    
    if (alreadyExists) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"$name" est déjà dans l\'inventaire.'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return false; // Indiquer que le produit n'a pas été ajouté
    }
    
    // Utiliser la catégorie détectée par l'IA si disponible, sinon utiliser CategoryManager
    String category = detectedCategory ?? 'divers';
    if (category == 'divers' || category.isEmpty) {
      try {
        category = await CategoryManager.detectCategory(name, storageKey);
      } catch (e) {
        debugPrint('Erreur détection catégorie: $e');
      }
    }
    
    debugPrint('💾 Sauvegarde: "$name" → Catégorie: "$category", Stockage: "$storageKey"');
    
    // Créer un objet Ingredient complet
    final ingredient = Ingredient(
      name: name,
      quantity: quantity,
      unit: unit,
      formatDetail: null,
      purchaseDate: DateTime.now(),
      category: category,
      expirationDate: null,
      shelfLifeDays: null,
    );
    
    // Sauvegarder au format JSON complet avec un flag pour indiquer que l'utilisateur a choisi manuellement où mettre cet item
    final ingredientJson = ingredient.toJson();
    ingredientJson['userSelectedStorage'] = storageKey; // Flag pour indiquer que l'utilisateur a choisi ce storageKey
    final productEntry = jsonEncode(ingredientJson);
    currentList.add(productEntry);
    await prefs.setStringList(storageKey, currentList);

    if (!silent && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Produit ajouté avec succès !'),
          backgroundColor: ModernColors.success,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
    
    return true; // Indiquer que le produit a été ajouté avec succès
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Scanner Intelligent"),
        centerTitle: true, // Pour centrer le titre
      ),
      body: Container(
        color: Colors.white, // Fond blanc
        child: SafeArea(
          child: Column(
            children: [
              // Tabs
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: ModernColors.surfaceVariant.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    gradient: ModernColors.primaryGradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  labelColor: ModernColors.background,
                  unselectedLabelColor: ModernColors.textSecondary,
                  tabs: const [
                    Tab(icon: Icon(Icons.qr_code_scanner), text: 'Code-barres'),
                    Tab(icon: Icon(Icons.receipt_long), text: 'Facture'),
                    Tab(icon: Icon(Icons.image), text: 'Image'),
                  ],
                ),
              ),
              
              // Contenu selon l'onglet
              Expanded(
                child: Stack(
                  children: [
                    // Grosse icône grise au centre pour combler le vide
                    Center(
                      child: Icon(
                        Icons.qr_code_scanner,
                        size: 200,
                        color: AppTheme.textSecondary.withOpacity(0.2), // Gris très clair
                      ),
                    ),
                    // Contenu des onglets par-dessus
                    TabBarView(
                      controller: _tabController,
                      children: [
                        _buildBarcodeScanner(),
                        _buildReceiptScanner(),
                        _buildImageScanner(),
                      ],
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

  Widget _buildBarcodeScanner() {
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              MobileScanner(
                controller: _barcodeController,
                onDetect: _handleBarcodeScan,
              ),
              // Overlay avec instructions
              Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.75), // Légèrement plus opaque pour meilleure lisibilité
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.5), // Bordure avec couleur primaire
                    width: 2,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.qr_code_scanner,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Cadrez le code-barres dans le cadre',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              if (_isProcessing)
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Theme.of(context).colorScheme.primary, // Couleur primaire du thème
                  ),
                )
              else
                Text(
                  _statusMessage,
                  style: TextStyle(
                    color: AppTheme.textSecondary, // Utilise AppTheme pour cohérence
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReceiptScanner() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          GlassmorphismCard(
            child: Column(
              children: [
                Icon(
                  Icons.receipt_long_rounded,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary, // Couleur primaire du thème
                ),
                const SizedBox(height: 20),
                const Text(
                  'Scanner une facture',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: ModernColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Prenez une photo de votre facture pour extraire automatiquement les produits et leurs quantités',
                  style: TextStyle(
                    fontSize: 14,
                    color: ModernColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                GradientButton(
                  text: 'PRENDRE UNE PHOTO',
                  icon: Icons.camera_alt_rounded,
                  onPressed: _isProcessing ? null : _scanReceipt,
                  foregroundColor: Colors.white, // Texte et icône blancs
                ),
              ],
            ),
          ),
          if (_selectedImage != null) ...[
            const SizedBox(height: 20),
            Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: _buildImageFromXFile(
                    _selectedImage!,
                    height: 200,
                    fit: BoxFit.cover,
                  ),
                ),
                if (_isProcessing)
                  Container(
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _statusMessage,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'L\'IA analyse votre image...',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ] else if (_isProcessing) ...[
            const SizedBox(height: 30),
            GlassmorphismCard(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(ModernColors.primary),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _statusMessage,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: ModernColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'L\'IA analyse votre image...',
                      style: TextStyle(
                        fontSize: 14,
                        color: ModernColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildImageScanner() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          GlassmorphismCard(
            child: Column(
              children: [
                Icon(
                  Icons.image_rounded,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary, // Couleur primaire du thème
                ),
                const SizedBox(height: 20),
                const Text(
                  'Scanner une image',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: ModernColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Photographiez ou sélectionnez une image pour reconnaître UN ou PLUSIEURS produits (frigo, étagère, etc.)',
                  style: TextStyle(
                    fontSize: 14,
                    color: ModernColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                // Bouton pour prendre une photo
                GradientButton(
                  text: 'PRENDRE UNE PHOTO',
                  icon: Icons.camera_alt_rounded,
                  onPressed: _isProcessing ? null : _takePhoto,
                  foregroundColor: Colors.white, // Texte et icône blancs
                ),
                const SizedBox(height: 12),
                // Bouton pour choisir depuis la galerie
                ElevatedButton.icon(
                  onPressed: _isProcessing ? null : _scanImageFromGallery,
                  icon: const Icon(Icons.photo_library_rounded, color: Colors.white),
                  label: const Text(
                    'CHOISIR DEPUIS LA GALERIE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary, // Couleur primaire du thème
                    foregroundColor: Colors.white, // Texte et icône blancs
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 2,
                  ),
                ),
              ],
            ),
          ),
          if (_selectedImage != null) ...[
            const SizedBox(height: 20),
            Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: _buildImageFromXFile(
                    _selectedImage!,
                    height: 200,
                    fit: BoxFit.cover,
                  ),
                ),
                if (_isProcessing)
                  Container(
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _statusMessage,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'L\'IA analyse votre image...',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ] else if (_isProcessing) ...[
            const SizedBox(height: 30),
            GlassmorphismCard(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(ModernColors.primary),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _statusMessage,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: ModernColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'L\'IA analyse votre image...',
                      style: TextStyle(
                        fontSize: 14,
                        color: ModernColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Dialogue de confirmation du produit
class _ProductConfirmationDialog extends StatefulWidget {
  final String productName;
  final double initialQuantity;
  final String initialUnit;
  final Function(String, double, String) onSave;

  const _ProductConfirmationDialog({
    required this.productName,
    required this.initialQuantity,
    required this.initialUnit,
    required this.onSave,
  });

  @override
  State<_ProductConfirmationDialog> createState() => _ProductConfirmationDialogState();
}

class _ProductConfirmationDialogState extends State<_ProductConfirmationDialog> {
  late double _quantity;
  late String _unit;
  String _selectedStorage = 'ingredients_frigo';

  @override
  void initState() {
    super.initState();
    _quantity = widget.initialQuantity;
    _unit = widget.initialUnit;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: GlassmorphismCard(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  size: 48,
                  color: ModernColors.success,
                ),
                const SizedBox(height: 16),
                Text(
                  widget.productName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: ModernColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                
                // Sélecteur de quantité
                Row(
                  children: [
                    const Text(
                      'Quantité:',
                      style: TextStyle(color: ModernColors.textSecondary),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextField(
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: ModernColors.textPrimary),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: ModernColors.surfaceVariant.withOpacity(0.3),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onChanged: (value) {
                          _quantity = double.tryParse(value) ?? 1.0;
                        },
                        controller: TextEditingController(
                          text: _quantity.toString(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    DropdownButton<String>(
                      value: _unit,
                      items: ['pièce(s)', 'g', 'kg', 'ml', 'L', 'tasse(s)', 'c. à soupe', 'c. à thé'].map((u) {
                        return DropdownMenuItem(value: u, child: Text(u));
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _unit = value);
                      },
                    ),
                  ],
                ),
                
                const SizedBox(height: 20),
                
                // Sélecteur de stockage
                const Text(
                  'Ajouter à:',
                  style: TextStyle(
                    color: ModernColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildStorageOption(
                        'Frigo',
                        Icons.kitchen_rounded,
                        ModernColors.info,
                        'ingredients_frigo',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildStorageOption(
                        'Garde-Manger',
                        Icons.inventory_2_rounded,
                        Colors.orange,
                        'ingredients_gardemanger',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildStorageOption(
                        'Épices',
                        Icons.grass_rounded,
                        ModernColors.success,
                        'ingredients_epices',
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 24),
                
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Annuler'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GradientButton(
                        text: 'Ajouter',
                        icon: Icons.add_rounded,
                        onPressed: () {
                          widget.onSave(_selectedStorage, _quantity, _unit);
                          Navigator.pop(context);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStorageOption(String label, IconData icon, Color color, String key) {
    final isSelected = _selectedStorage == key;
    return GestureDetector(
      onTap: () => setState(() => _selectedStorage = key),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withOpacity(0.2)
              : ModernColors.surfaceVariant.withOpacity(0.3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? color : ModernColors.textSecondary),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? color : ModernColors.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Dialogue pour les produits de facture
class _ReceiptProductsDialog extends StatefulWidget {
  final List<Map<String, dynamic>> products;
  final String? storeName;
  final String? dateStr;
  final Function(String, double, String, String, String?) onSave;
  final BuildContext parentContext; // Contexte de la page principale pour afficher les messages
  final Future<bool> Function(String, double, String, String, {String? detectedCategory, bool silent}) saveProductFunc; // Fonction de sauvegarde avec paramètre silent

  const _ReceiptProductsDialog({
    required this.products,
    this.storeName,
    this.dateStr,
    required this.onSave,
    required this.parentContext,
    required this.saveProductFunc,
  });

  @override
  State<_ReceiptProductsDialog> createState() => _ReceiptProductsDialogState();
}

class _ReceiptProductsDialogState extends State<_ReceiptProductsDialog> {
  // Map pour stocker la sélection de stockage de chaque produit (index -> storageKey)
  // Par défaut, utilise le storage détecté par l'IA, mais peut être modifié par l'utilisateur
  final Map<int, String> _storageSelections = {};

  @override
  void initState() {
    super.initState();
    // Initialiser les sélections avec le storage détecté par l'IA, sinon détecter automatiquement
    for (int i = 0; i < widget.products.length; i++) {
      final product = widget.products[i];
      final detectedStorage = product['storage'] as String?;
      
      if (detectedStorage != null && detectedStorage.isNotEmpty) {
        _storageSelections[i] = detectedStorage;
        debugPrint('✅ Storage détecté par IA pour "${product['name']}": $detectedStorage');
      } else {
        // Fallback : détecter automatiquement selon le nom du produit
        final name = product['name'] as String? ?? '';
        String defaultStorage = _detectStorageFromName(name);
        
        _storageSelections[i] = defaultStorage;
        debugPrint('🔍 Storage auto-détecté pour "${name}": $defaultStorage');
      }
    }
  }

  /// Détecter automatiquement le storage approprié selon le nom du produit
  /// Utilise CategoryManager pour une détection intelligente de toutes les catégories
  String _detectStorageFromName(String name) {
    // Utiliser CategoryManager pour une détection intelligente basée sur toutes les catégories
    try {
      final detectedStorage = CategoryManager.detectStorageKeyForIngredient(name);
      debugPrint('🔍 Storage détecté par CategoryManager pour "$name": $detectedStorage');
      return detectedStorage;
    } catch (e) {
      debugPrint('⚠️ Erreur lors de la détection du storage pour "$name": $e');
      // Fallback : logique simple en cas d'erreur
      final nameLower = name.toLowerCase();
      
      // Détection basique des épices
      if (nameLower.contains('épice') || nameLower.contains('epice') ||
          (nameLower.contains('sel') && !nameLower.contains('salade')) ||
          nameLower.contains('poivre') ||
          nameLower.contains('cannelle') || nameLower.contains('curcuma') || nameLower.contains('cumin') ||
          nameLower.contains('paprika') || nameLower.contains('piment') || nameLower.contains('curry')) {
        return 'ingredients_epices';
      }
      // Détection basique des conserves
      else if (nameLower.contains('conserve') || nameLower.contains('boîte') || nameLower.contains('boite') ||
               nameLower.contains('canne') || nameLower.contains('en boîte') || nameLower.contains('en boite') ||
               nameLower.contains('thon en') || nameLower.contains('sardine en')) {
        return 'ingredients_gardemanger';
      }
      // Par défaut, Frigo
      else {
        return 'ingredients_frigo';
      }
    }
  }

  void _updateStorageSelection(int index, String storageKey) {
    setState(() {
      _storageSelections[index] = storageKey;
    });
  }

  Future<void> _addAllProducts() async {
    int successCount = 0;
    int skippedCount = 0;
    
    // Fermer le dialogue immédiatement pour éviter les interactions multiples
    Navigator.pop(context);
    
    // Attendre un petit délai pour que le dialogue se ferme
    await Future.delayed(const Duration(milliseconds: 100));
    
    // Sauvegarder tous les produits un par un (séquentiellement pour éviter les conflits)
    for (int i = 0; i < widget.products.length; i++) {
      final product = widget.products[i];
      final storageKey = _storageSelections[i] ?? product['storage'] ?? 'ingredients_frigo';
      final detectedCategory = product['category'] as String?;
      
      // Appeler la fonction de sauvegarde avec silent: true pour éviter les messages individuels
      try {
        final success = await widget.saveProductFunc(
          product['name'] as String,
          product['quantity'] as double,
          product['unit'] as String,
          storageKey,
          detectedCategory: detectedCategory,
          silent: true, // Mode silencieux pour éviter les messages individuels
        );
        
        if (success) {
          successCount++;
          debugPrint('✅ Produit ajouté: "${product['name']}"');
        } else {
          skippedCount++; // Produit déjà existant ou erreur
          debugPrint('⚠️ Produit déjà existant ou erreur: "${product['name']}"');
        }
        
        // Petit délai entre chaque ajout pour éviter la surcharge
        await Future.delayed(const Duration(milliseconds: 50));
      } catch (e) {
        skippedCount++;
        debugPrint('❌ Erreur lors de l\'ajout de "${product['name']}": $e');
      }
    }
    
    // Afficher un message de résumé avec le contexte de la page principale
    if (widget.parentContext.mounted) {
      String message;
      if (successCount > 0 && skippedCount == 0) {
        message = '✅ $successCount produit(s) ajouté(s) avec succès !';
      } else if (successCount > 0 && skippedCount > 0) {
        message = '✅ $successCount produit(s) ajouté(s). $skippedCount déjà présent(s).';
      } else if (skippedCount > 0) {
        message = '⚠️ $skippedCount produit(s) déjà présent(s) dans l\'inventaire.';
      } else {
        message = '❌ Aucun produit ajouté.';
      }
      
      ScaffoldMessenger.of(widget.parentContext).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: successCount > 0 ? ModernColors.success : Colors.orange,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: GlassmorphismCard(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Produits détectés',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: ModernColors.textPrimary,
                  ),
                ),
                if (widget.storeName != null || widget.dateStr != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (widget.storeName != null) ...[
                        Icon(Icons.store, size: 16, color: ModernColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          widget.storeName!,
                          style: TextStyle(
                            fontSize: 14,
                            color: ModernColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      if (widget.storeName != null && widget.dateStr != null)
                        Text(' • ', style: TextStyle(color: ModernColors.textSecondary)),
                      if (widget.dateStr != null) ...[
                        Icon(Icons.calendar_today, size: 16, color: ModernColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          widget.dateStr!,
                          style: TextStyle(
                            fontSize: 14,
                            color: ModernColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                  // Afficher le message "Prix enregistrés" uniquement si on a des prix (facture)
                  if (widget.storeName != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: ModernColors.success.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle, size: 16, color: ModernColors.success),
                          const SizedBox(width: 6),
                          Text(
                            'Prix enregistrés dans l\'historique',
                            style: TextStyle(
                              fontSize: 12,
                              color: ModernColors.success,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 20),
                ...widget.products.asMap().entries.map((entry) {
                  final index = entry.key;
                  final product = entry.value;
                  final currentStorage = _storageSelections[index] ?? 'ingredients_frigo';
                  return _ReceiptProductItem(
                    product: product,
                    index: index,
                    selectedStorage: currentStorage,
                    onStorageChanged: (storageKey) => _updateStorageSelection(index, storageKey),
                    onSave: widget.onSave,
                  );
                }),
                const Divider(height: 32),
                GradientButton(
                  text: 'TOUT AJOUTER À L\'INVENTAIRE',
                  icon: Icons.playlist_add_check_rounded,
                  onPressed: _addAllProducts,
                  foregroundColor: Colors.white,
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Fermer'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReceiptProductItem extends StatelessWidget {
  final Map<String, dynamic> product;
  final int index;
  final String selectedStorage;
  final Function(String) onStorageChanged;
  final Function(String, double, String, String, String?) onSave;

  const _ReceiptProductItem({
    required this.product,
    required this.index,
    required this.selectedStorage,
    required this.onStorageChanged,
    required this.onSave,
  });

  /// Obtenir les informations d'affichage pour le storage (nom, icône, couleur)
  Map<String, dynamic> _getStorageInfo(String storageKey) {
    switch (storageKey) {
      case 'ingredients_frigo':
        return {
          'name': 'Frigo',
          'icon': Icons.kitchen_rounded,
          'color': ModernColors.info,
        };
      case 'ingredients_gardemanger':
        return {
          'name': 'Garde-Manger',
          'icon': Icons.inventory_2_rounded,
          'color': Colors.orange,
        };
      case 'ingredients_epices':
        return {
          'name': 'Épices',
          'icon': Icons.grass_rounded,
          'color': ModernColors.success,
        };
      default:
        return {
          'name': 'Autre',
          'icon': Icons.storage_rounded,
          'color': Colors.grey,
        };
    }
  }

  /// Afficher un dialogue pour modifier le storage
  void _showStorageEditDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Changer l\'emplacement'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildStorageOptionDialog(dialogContext, context, 'ingredients_frigo', 'Frigo', Icons.kitchen_rounded, ModernColors.info),
            const SizedBox(height: 8),
            _buildStorageOptionDialog(dialogContext, context, 'ingredients_gardemanger', 'Garde-Manger', Icons.inventory_2_rounded, Colors.orange),
            const SizedBox(height: 8),
            _buildStorageOptionDialog(dialogContext, context, 'ingredients_epices', 'Épices', Icons.grass_rounded, ModernColors.success),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
  }

  Widget _buildStorageOptionDialog(BuildContext dialogContext, BuildContext parentContext, String storageKey, String label, IconData icon, Color color) {
    final isSelected = selectedStorage == storageKey;
    return InkWell(
      onTap: () {
        onStorageChanged(storageKey);
        Navigator.pop(dialogContext); // Fermer le dialogue de modification
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.2) : Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? color : Colors.grey),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? color : Colors.black87,
              ),
            ),
            const Spacer(),
            if (isSelected)
              Icon(Icons.check_circle, color: color, size: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: ModernColors.surfaceVariant.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ÉTAGE 1: Nom du produit (gauche) + Prix (droite)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Nom du produit - prend toute la place disponible
              Flexible(
                child: Text(
                  product['name'],
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: ModernColors.textPrimary,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Prix (si disponible)
              if (product['price'] != null && product['price'] > 0) ...[
                const SizedBox(width: 12),
                Text(
                  '\$${product['price'].toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: ModernColors.primary,
                  ),
                ),
              ],
            ],
          ),
          
          // ÉTAGE 2: Quantité/Unité + Badge Storage + Boutons Modifier/Ajouter
          const SizedBox(height: 12),
          Row(
            children: [
              // Quantité et unité (gauche) - Formatage correct de la quantité
              Flexible(
                flex: 2,
                child: Builder(
                  builder: (context) {
                    final qty = product['quantity'];
                    final qtyStr = qty is double && qty == qty.toInt()
                        ? qty.toInt().toString()
                        : qty.toString();
                    return Text(
                      '$qtyStr ${product['unit']}',
                      style: TextStyle(
                        fontSize: 14,
                        color: ModernColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    );
                  },
                ),
              ),
              
              const SizedBox(width: 4),
              
              // Badge d'affichage du storage détecté (centre) - Padding réduit
              Builder(
                builder: (context) {
                  final storageInfo = _getStorageInfo(selectedStorage);
                  return Flexible(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: (storageInfo['color'] as Color).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: (storageInfo['color'] as Color).withOpacity(0.5),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            storageInfo['icon'] as IconData,
                            size: 14,
                            color: storageInfo['color'] as Color,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              storageInfo['name'] as String,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: storageInfo['color'] as Color,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              
              const SizedBox(width: 4),
              
              // Bouton Modifier (centre-droite) - Taille réduite
              IconButton(
                icon: Icon(
                  Icons.edit_rounded,
                  color: ModernColors.textSecondary,
                  size: 18,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 32,
                  minHeight: 32,
                ),
                onPressed: () => _showStorageEditDialog(context),
                tooltip: 'Modifier l\'emplacement',
              ),
              
              // Bouton Ajouter (droite) - Taille réduite
              IconButton(
                icon: const Icon(
                  Icons.add_circle_rounded,
                  color: ModernColors.success,
                  size: 24,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 32,
                  minHeight: 32,
                ),
                onPressed: () {
                  final detectedCategory = product['category'] as String?;
                  onSave(
                    product['name'],
                    product['quantity'],
                    product['unit'],
                    selectedStorage,
                    detectedCategory,
                  );
                },
                tooltip: 'Ajouter ce produit',
              ),
            ],
          ),
        ],
      ),
    );
  }
}


