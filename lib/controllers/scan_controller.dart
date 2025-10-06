import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/validators.dart';
import '../utils/logger.dart';
import '../services/location_service.dart' as loc_service;

class ScanResult {
  final String productName;
  final bool isAuthentic;
  final String batchId;
  final String message;
  final DateTime scannedAt;

  ScanResult({
    required this.productName,
    required this.isAuthentic,
    required this.batchId,
    required this.message,
    DateTime? scannedAt,
  }) : scannedAt = scannedAt ?? DateTime.now();
}

class ScanController extends ChangeNotifier {
  final SupabaseClient supabase = Supabase.instance.client;
  final loc_service.LocationService _locationService =
      loc_service.LocationService();

  ScanResult? _result;
  ScanResult? get result => _result;

  bool _loading = false;
  bool get loading => _loading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> scanProduct(String rawQRData) async {
    final currentUser = supabase.auth.currentUser;
    if (currentUser == null) {
      _setError('Please log in to scan products');
      return;
    }

    _setLoading(true);
    _clearError();

    try {
      // Parse QR data (could be JSON, URL, or plain batch ID)
      final batchId = _parseBatchId(rawQRData);

      if (!Validators.isValidBatchId(batchId)) {
        _setResult(
          ScanResult(
            productName: 'Invalid',
            isAuthentic: false,
            batchId: batchId,
            message: 'Invalid QR code format',
          ),
        );
        return;
      }

      AppLogger.info('Scanning product with batch ID: $batchId');

      // Query product from database
      final response = await supabase
          .from('products')
          .select('id, name, batch_id, created_at')
          .eq('batch_id', batchId)
          .maybeSingle();

      ScanResult scanResult;
      if (response == null) {
        scanResult = ScanResult(
          productName: 'Unknown Product',
          isAuthentic: false,
          batchId: batchId,
          message: 'Product not found in our database',
        );
      } else {
        scanResult = ScanResult(
          productName: response['name'] ?? 'Unknown',
          isAuthentic: true, // Existence in DB = authentic
          batchId: batchId,
          message: 'Product Verified Successfully! ✓',
        );
      }

      _setResult(scanResult);

      // Save scan history with location
      await _saveScanHistory(scanResult, currentUser.id);

      AppLogger.info(
        'Scan completed for batch: $batchId, authentic: ${scanResult.isAuthentic}',
      );
    } on PostgrestException catch (e) {
      _setError('Database error: ${e.message}');
      AppLogger.error('Scan database error: ${e.message}');
    } catch (e) {
      _setError('Failed to scan product. Please try again.');
      AppLogger.error('Scan error: $e');
    } finally {
      _setLoading(false);
    }
  }

  String _parseBatchId(String rawQRData) {
    try {
      // Try parsing as JSON first
      if (rawQRData.startsWith('{')) {
        if (rawQRData.contains('"batch_id"')) {
          final start = rawQRData.indexOf('"batch_id":"') + 12;
          final end = rawQRData.indexOf('"', start);
          if (end > start) {
            return rawQRData.substring(start, end);
          }
        }
      }

      // Try parsing as URL
      if (rawQRData.startsWith('http')) {
        final uri = Uri.parse(rawQRData);
        final batchId =
            uri.queryParameters['batch_id'] ??
            (uri.pathSegments.isNotEmpty ? uri.pathSegments.last : '');
        if (batchId.isNotEmpty) return batchId;
      }

      // Treat as plain batch ID
      return rawQRData.trim();
    } catch (e) {
      AppLogger.warning('Failed to parse QR data, using as plain text: $e');
      return rawQRData.trim();
    }
  }

  Future<void> _saveScanHistory(ScanResult result, String userId) async {
    try {
      // Get location if available
      final location = await _locationService.getCurrentLocation();

      await supabase.from('scan_history').insert({
        'user_id': userId,
        'product_name': result.productName,
        'batch_id': result.batchId,
        'is_authentic': result.isAuthentic,
        'scanned_at': result.scannedAt.toIso8601String(),
        if (location != null) 'latitude': location.latitude,
        if (location != null) 'longitude': location.longitude,
      });

      AppLogger.info('Scan history saved for user: $userId');
    } on PostgrestException catch (e) {
      AppLogger.error('Failed to save scan history: ${e.message}');
      // Don't throw - scan was successful, history is optional
    } catch (e) {
      AppLogger.error('Scan history save error: $e');
    }
  }

  void clearResult() {
    _result = null;
    _clearError();
    notifyListeners();
  }

  void _setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  void _setResult(ScanResult result) {
    _result = result;
    notifyListeners();

    // Auto-clear result after timeout
    _startAutoClearTimer();
  }

  // Auto-clear result after timeout
  void _startAutoClearTimer() {
    Future.delayed(const Duration(minutes: 5), () {
      if (_result != null) {
        clearResult();
      }
    });
  }
}
