// mobile_scanner_stub.dart - Stub pour mobile_scanner sur le web
import 'package:flutter/material.dart';

class Barcode {
  final String? rawValue;
  Barcode({this.rawValue});
}

class BarcodeCapture {
  final List<Barcode> barcodes;
  BarcodeCapture({required this.barcodes});
}

class MobileScannerController {
  void dispose() {}
  void start() {}
  void stop() {}
  void toggleTorch() {}
  void switchCamera() {}
}

class MobileScanner extends StatelessWidget {
  final MobileScannerController controller;
  final Future<void> Function(BarcodeCapture)? onDetect;
  
  const MobileScanner({
    super.key,
    required this.controller,
    this.onDetect,
  });
  
  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.camera_alt, size: 64, color: Colors.white),
            SizedBox(height: 16),
            Text(
              'Scanner non disponible sur le web',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            SizedBox(height: 8),
            Text(
              'Utilisez la fonctionnalité de scan d\'image à la place',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
