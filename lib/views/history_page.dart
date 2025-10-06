import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/history_controller.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<HistoryController>(context, listen: false).loadHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final historyController = Provider.of<HistoryController>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Scan History')),
      body: historyController.loading
          ? const Center(child: CircularProgressIndicator())
          : historyController.history.isEmpty
              ? const Center(child: Text('No scan history'))
              : ListView.builder(
                  itemCount: historyController.history.length,
                  itemBuilder: (context, index) {
                    final scan = historyController.history[index];
                    return ListTile(
                      title: Text(scan.productName),
                      subtitle: Text('Batch: ${scan.batchId}'),
                      trailing: Icon(
                        scan.isAuthentic ? Icons.check_circle : Icons.cancel,
                        color: scan.isAuthentic ? Colors.green : Colors.red,
                      ),
                    );
                  },
                ),
    );
  }
}