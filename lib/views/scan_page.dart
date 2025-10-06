import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../controllers/scan_controller.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  bool _scanning = false;

  void _startScan(BuildContext context) async {
    setState(() => _scanning = true);

    final batchId = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => QRScanView()),
    );

    setState(() => _scanning = false);

    if (batchId != null && batchId is String) {
      await Provider.of<ScanController>(
        context,
        listen: false,
      ).scanProduct(batchId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scanController = Provider.of<ScanController>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Product'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.pushNamed(context, '/history'),
          ),
          IconButton(
            icon: const Icon(Icons.report),
            onPressed: () => Navigator.pushNamed(context, '/report'),
          ),
        ],
      ),
      body: Center(
        child: scanController.loading
            ? const CircularProgressIndicator()
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton.icon(
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Scan QR Code'),
                    onPressed: _scanning ? null : () => _startScan(context),
                  ),
                  const SizedBox(height: 32),
                  if (scanController.result != null)
                    Card(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            Text(
                              scanController.result!.productName,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text('Batch ID: ${scanController.result!.batchId}'),
                            const SizedBox(height: 8),
                            Text(
                              scanController.result!.message,
                              style: TextStyle(
                                color: scanController.result!.isAuthentic
                                    ? Colors.green
                                    : Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (!scanController.result!.isAuthentic)
                              Padding(
                                padding: const EdgeInsets.only(top: 12.0),
                                child: ElevatedButton.icon(
                                  icon: const Icon(Icons.report),
                                  label: const Text('Report Counterfeit'),
                                  onPressed: () {
                                    Navigator.pushNamed(
                                      context,
                                      '/report',
                                      arguments: scanController.result,
                                    );
                                  },
                                ),
                              ),
                            TextButton(
                              onPressed: scanController.clearResult,
                              child: const Text('Clear Result'),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class QRScanView extends StatelessWidget {
  const QRScanView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan QR Code')),
      body: MobileScanner(
        onDetect: (barcodeCapture) {
          final barcodes = barcodeCapture.barcodes;
          if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
            Navigator.pop(context, barcodes.first.rawValue);
          }
        },
      ),
    );
  }
}
