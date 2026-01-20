import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_scanner/mobile_scanner.dart';

class BarcodeScannerPage extends StatefulWidget {
  final String title;

  const BarcodeScannerPage({super.key, required this.title});

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage> {
  final MobileScannerController cameraController = MobileScannerController(
    torchEnabled: false,
  );

  String _scanResultText = 'Cadrez un code-barres...';
  bool _isProcessing = false;
  bool _scanCompleted = false;

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }

  // --- Fonction d'Appel à l'API Open Food Facts ---
  Future<Map<String, dynamic>?> fetchProductData(String barcode) async {
    final url = Uri.parse(
        'https://world.openfoodfacts.org/api/v2/product/$barcode.json');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] == 1) {
          return data['product'];
        }
      }
    } catch (e) {
      print('Erreur lors de l\'appel API OFF: $e');
    }
    return null;
  }

  // --- Fonction de Gestion du Scan Réel ---
  void _handleBarcodeScan(BarcodeCapture barcodeCapture) async {
    if (_isProcessing || _scanCompleted) return;

    final String? barcodeValue = barcodeCapture.barcodes.first.rawValue;

    if (barcodeValue == null || barcodeValue.isEmpty) return;

    // Début du traitement
    setState(() {
      _isProcessing = true;
      _scanResultText = 'Code détecté: $barcodeValue. Recherche en cours...';
      cameraController.stop();
    });

    // Appel API
    final productData = await fetchProductData(barcodeValue);

    String? productName;

    if (productData != null) {
      productName = productData['product_name'] ?? 'Article non nommé';
      setState(() {
        _scanResultText = 'Produit trouvé : $productName';
      });
    } else {
      setState(() {
        _scanResultText = '❌ Produit non trouvé sur Open Food Facts.';
      });
      productName = null;
    }

    // Fin du traitement
    setState(() {
      _isProcessing = false;
      _scanCompleted = true;
    });

    // Renvoyer le nom du produit (ou null si non trouvé)
    if (mounted) {
      await Future.delayed(const Duration(milliseconds: 500));
      Navigator.of(context).pop(productName);
    }
  }

  // --- UI pour le Scan ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        elevation: 0,
      ),
      body: Column(
        children: <Widget>[
          // 1. Zone du Scanner
          Expanded(
            flex: 7,
            child: MobileScanner(
              controller: cameraController,
              onDetect: _handleBarcodeScan,
            ),
          ),

          // 2. Zone d'affichage du statut
          Expanded(
            flex: 3,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _scanResultText,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w500),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 15),
                    if (_isProcessing)
                      const CircularProgressIndicator()
                    else if (_scanCompleted)
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            _scanCompleted = false;
                            _scanResultText = 'Cadrez un code-barres...';
                          });
                          cameraController.start();
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Nouveau scan'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
