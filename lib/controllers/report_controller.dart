import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/validators.dart';
import '../utils/logger.dart';
import '../services/location_service.dart' as location_service;

class ReportController extends ChangeNotifier {
  final SupabaseClient supabase = Supabase.instance.client;
  final location_service.LocationService _locationService = location_service.LocationService();

  bool _loading = false;
  bool get loading => _loading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> reportCounterfeit({
    required String productName,
    required String batchId,
    required String location,
    String? description,
  }) async {
    final currentUser = supabase.auth.currentUser;
    if (currentUser == null) {
      _setError('Please log in to report counterfeits');
      return false;
    }

    if (!Validators.isValidBatchId(batchId)) {
      _setError('Invalid batch ID format');
      return false;
    }

    if (location.trim().isEmpty) {
      _setError('Please provide a location');
      return false;
    }

    _setLoading(true);
    _clearError();

    try {
      // Get current location if available
      final locationData = await _locationService.getCurrentLocation();

      await supabase.from('counterfeit_reports').insert({
        'user_id': currentUser.id,
        'product_name': Validators.sanitizeText(productName),
        'batch_id': batchId,
        'location': Validators.sanitizeText(location),
        'description': description != null
            ? Validators.sanitizeText(description)
            : null,
        'reported_at': DateTime.now().toIso8601String(),
        if (locationData != null) 'latitude': locationData.latitude,
        if (locationData != null) 'longitude': locationData.longitude,
      });

      AppLogger.info(
        'Counterfeit reported for batch: $batchId by user: ${currentUser.id}',
      );
      return true;
    } on PostgrestException catch (e) {
      _setError('Failed to submit report: ${e.message}');
      AppLogger.error('Report submission failed: ${e.message}');
      return false;
    } catch (e) {
      _setError('Failed to submit report. Please try again.');
      AppLogger.error('Report submission error: $e');
      return false;
    } finally {
      _setLoading(false);
    }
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
}
