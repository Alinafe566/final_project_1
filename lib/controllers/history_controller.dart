import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/logger.dart';

class ScanHistory {
  final String productName;
  final String batchId;
  final bool isAuthentic;
  final DateTime scannedAt;
  final double? latitude;
  final double? longitude;

  ScanHistory({
    required this.productName,
    required this.batchId,
    required this.isAuthentic,
    required this.scannedAt,
    this.latitude,
    this.longitude,
  });

  factory ScanHistory.fromJson(Map<String, dynamic> json) {
    return ScanHistory(
      productName: json['product_name'] ?? 'Unknown',
      batchId: json['batch_id'] ?? '',
      isAuthentic: json['is_authentic'] ?? false,
      scannedAt: DateTime.tryParse(json['scanned_at'] ?? '') ?? DateTime.now(),
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
    );
  }
}

class HistoryController extends ChangeNotifier {
  final SupabaseClient supabase = Supabase.instance.client;

  List<ScanHistory> _history = [];
  List<ScanHistory> get history => _history;

  bool _loading = false;
  bool get loading => _loading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int _currentPage = 0;
  final int _pageSize = 20;
  bool _hasMore = true;
  bool get hasMore => _hasMore;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadHistory({bool refresh = false}) async {
    final currentUser = supabase.auth.currentUser;
    if (currentUser == null) {
      _setError('Please log in to view history');
      return;
    }

    if (refresh) {
      _currentPage = 0;
      _history.clear();
      _hasMore = true;
    }

    if (!_hasMore || _loading) return;

    _setLoading(true);
    _clearError();

    try {
      final response = await supabase
          .from('scan_history')
          .select()
          .eq('user_id', currentUser.id)
          .order('scanned_at', ascending: false)
          .range(_currentPage * _pageSize, (_currentPage + 1) * _pageSize - 1);

      final newHistory = response
          .map<ScanHistory>((item) => ScanHistory.fromJson(item))
          .toList();

      if (refresh) {
        _history = newHistory;
      } else {
        _history.addAll(newHistory);
      }

      _hasMore = newHistory.length == _pageSize;
      _currentPage++;

      AppLogger.info(
        'Loaded ${newHistory.length} history items for user: ${currentUser.id}',
      );
    } on PostgrestException catch (e) {
      _setError('Failed to load history: ${e.message}');
      AppLogger.error('History load error: ${e.message}');
    } catch (e) {
      _setError('Failed to load history. Please try again.');
      AppLogger.error('History load error: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadMoreHistory() async {
    if (!_hasMore || _loading) return;
    await loadHistory();
  }

  List<ScanHistory> filterHistory({
    bool? isAuthentic,
    DateTime? fromDate,
    DateTime? toDate,
  }) {
    List<ScanHistory> filtered = _history;

    if (isAuthentic != null) {
      filtered = filtered
          .where((item) => item.isAuthentic == isAuthentic)
          .toList();
    }

    if (fromDate != null) {
      filtered = filtered
          .where((item) => item.scannedAt.isAfter(fromDate))
          .toList();
    }

    if (toDate != null) {
      filtered = filtered
          .where((item) => item.scannedAt.isBefore(toDate))
          .toList();
    }

    return filtered;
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
