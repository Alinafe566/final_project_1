import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/report_controller.dart';
import '../controllers/scan_controller.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  final _locationController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final reportController = Provider.of<ReportController>(context);
    final scanResult = ModalRoute.of(context)?.settings.arguments as ScanResult?;

    return Scaffold(
      appBar: AppBar(title: const Text('Report Counterfeit')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            if (scanResult != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Product: ${scanResult.productName}'),
                      Text('Batch ID: ${scanResult.batchId}'),
                      const Text('Status: FAKE', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'Location (where you found this product)',
                hintText: 'e.g., Store name, city',
              ),
            ),
            const SizedBox(height: 24),
            reportController.loading
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: () async {
                      if (_locationController.text.isNotEmpty) {
                        final success = await reportController.reportCounterfeit(
                          productName: scanResult?.productName ?? 'Unknown',
                          batchId: scanResult?.batchId ?? 'Unknown',
                          location: _locationController.text,
                        );
                        
                        if (success && mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Report submitted successfully')),
                          );
                          Navigator.pop(context);
                        }
                      }
                    },
                    child: const Text('Submit Report'),
                  ),
          ],
        ),
      ),
    );
  }
}