import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../config.dart';
import 'web_page_screen.dart';

/// Scans the attendance QR shown by the faculty and opens the marking page
class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _handled = false;

  void _onDetect(BarcodeCapture capture) {
    if (_handled || capture.barcodes.isEmpty) return;
    final value = capture.barcodes.first.rawValue ?? '';

    if (!value.startsWith(kBaseUrl) || !value.contains('/student/attendance/scan/')) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('This is not an EduPortal attendance QR code.')));
      return;
    }

    _handled = true;
    _controller.stop();
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => WebPageScreen(path: value.substring(kBaseUrl.length), title: 'Mark Attendance'),
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Attendance QR'),
        actions: [
          IconButton(icon: const Icon(Icons.flash_on), onPressed: () => _controller.toggleTorch(), tooltip: 'Flash'),
        ],
      ),
      body: Stack(children: [
        MobileScanner(controller: _controller, onDetect: _onDetect),
        Center(
          child: Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(border: Border.all(color: kGold, width: 4), borderRadius: BorderRadius.circular(18)),
          ),
        ),
        const Positioned(
          left: 0,
          right: 0,
          bottom: 40,
          child: Text(
            'Point the camera at the QR code shown in class',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 16, shadows: [Shadow(blurRadius: 6)]),
          ),
        ),
      ]),
    );
  }
}
