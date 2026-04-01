import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';

class FoodRepository {
  final ApiService _apiService = ApiService();
  final Random _random = Random();

  String _generateClientRequestId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final salt = _random.nextInt(9000) + 1000;
    return 'REQ_${timestamp}_$salt';
  }

  Future<void> _cache(String key, Object value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(value));
  }

  Future<T?> _readCache<T>(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return null;
    return jsonDecode(raw) as T;
  }

  Future<List<Map<String, dynamic>>> _loadQueue() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('offline_donation_queue');
    if (raw == null) return <Map<String, dynamic>>[];
    final items = List<dynamic>.from(jsonDecode(raw) as List<dynamic>);
    return items.map(_normalizeQueueItem).toList();
  }

  Map<String, dynamic> _normalizeQueueItem(dynamic item) {
    if (item is Map<String, dynamic> && item.containsKey('payload')) {
      return Map<String, dynamic>.from(item);
    }
    final payload = Map<String, dynamic>.from(item as Map);
    final clientId = payload['client_request_id']?.toString() ?? _generateClientRequestId();
    payload['client_request_id'] = clientId;
    return {
      'id': clientId,
      'status': 'pending',
      'attempts': 0,
      'created_at': DateTime.now().toIso8601String(),
      'last_error': null,
      'payload': payload,
    };
  }

  Future<void> _saveQueue(List<Map<String, dynamic>> queue) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('offline_donation_queue', jsonEncode(queue));
  }

  Future<List<Map<String, dynamic>>> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('offline_donation_history');
    if (raw == null) return <Map<String, dynamic>>[];
    final items = List<dynamic>.from(jsonDecode(raw) as List<dynamic>);
    return items.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<void> _saveHistory(List<Map<String, dynamic>> history) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('offline_donation_history', jsonEncode(history));
  }

  Future<void> _saveOfflineDonation(Map<String, dynamic> foodData) async {
    final queue = await _loadQueue();
    final clientId = foodData['client_request_id']?.toString() ?? _generateClientRequestId();
    foodData['client_request_id'] = clientId;
    final exists = queue.any((entry) => entry['id'] == clientId);
    if (exists) return;
    queue.add({
      'id': clientId,
      'status': 'pending',
      'attempts': 0,
      'created_at': DateTime.now().toIso8601String(),
      'last_error': null,
      'payload': foodData,
    });
    await _saveQueue(queue);
  }

  bool _isDuplicateError(Object error) {
    final message = error.toString().toLowerCase();
    return message.contains('already processed') || message.contains('duplicate');
  }

  Future<Map<String, int>> syncPendingDonations() async {
    final queue = await _loadQueue();
    if (queue.isEmpty) {
      return {'synced': 0, 'failed': 0, 'duplicate': 0, 'remaining': 0};
    }

    var synced = 0;
    var failed = 0;
    var duplicate = 0;

    for (final entry in queue) {
      final status = entry['status']?.toString() ?? 'pending';
      if (status != 'pending' && status != 'failed') continue;
      entry['status'] = 'syncing';
      await _saveQueue(queue);

      final payload = Map<String, dynamic>.from(entry['payload'] as Map);
      payload['client_request_id'] ??= entry['id'];
      try {
        final response = await _apiService.post('/food/add', payload);
        final duplicateFlag = response is Map && response['duplicate'] == true;
        entry['status'] = duplicateFlag ? 'duplicate' : 'synced';
        entry['last_error'] = null;
        entry['attempts'] = (entry['attempts'] ?? 0) + 1;
        if (duplicateFlag) {
          duplicate++;
        } else {
          synced++;
        }
      } catch (error) {
        entry['attempts'] = (entry['attempts'] ?? 0) + 1;
        if (_isDuplicateError(error)) {
          entry['status'] = 'duplicate';
          entry['last_error'] = null;
          duplicate++;
        } else {
          entry['status'] = 'failed';
          entry['last_error'] = error.toString();
          failed++;
        }
      }
    }

    final history = await _loadHistory();
    for (final entry in queue.where((item) {
      final status = item['status']?.toString();
      return status == 'synced' || status == 'duplicate';
    })) {
      history.insert(0, {
        ...entry,
        'resolved_at': DateTime.now().toIso8601String(),
      });
    }
    if (history.length > 30) {
      history.removeRange(30, history.length);
    }

    final remaining = queue.where((item) {
      final status = item['status']?.toString();
      return status != 'synced' && status != 'duplicate';
    }).toList();

    await _saveQueue(remaining);
    await _saveHistory(history);
    return {'synced': synced, 'failed': failed, 'duplicate': duplicate, 'remaining': remaining.length};
  }

  Future<int> pendingOfflineDonations() async {
    final queue = await _loadQueue();
    return queue.where((entry) {
      final status = entry['status']?.toString();
      return status == 'pending' || status == 'failed' || status == 'syncing';
    }).length;
  }

  Future<List<Map<String, dynamic>>> getOfflineQueue() async {
    return _loadQueue();
  }

  Future<List<Map<String, dynamic>>> getOfflineHistory() async {
    return _loadHistory();
  }

  Future<List<dynamic>> getAvailableFood() async {
    try {
      final data = await _apiService.get('/food/available') as List<dynamic>;
      await _cache('cached_available_food', data);
      return data;
    } catch (_) {
      return await _readCache<List<dynamic>>('cached_available_food') ?? <dynamic>[];
    }
  }

  Future<Map<String, dynamic>> getDonorStats() async {
    try {
      final data = Map<String, dynamic>.from(await _apiService.get('/food/donor-stats') as Map);
      await _cache('cached_donor_stats', data);
      return data;
    } catch (_) {
      final cached = await _readCache<Map<String, dynamic>>('cached_donor_stats');
      if (cached != null) return Map<String, dynamic>.from(cached);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getAnalytics() async {
    try {
      final data = Map<String, dynamic>.from(await _apiService.get('/food/analytics') as Map);
      await _cache('cached_analytics', data);
      return data;
    } catch (_) {
      final cached = await _readCache<Map<String, dynamic>>('cached_analytics');
      if (cached != null) return Map<String, dynamic>.from(cached);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> addFood(Map<String, dynamic> foodData) async {
    foodData['client_request_id'] ??= _generateClientRequestId();
    try {
      return Map<String, dynamic>.from(await _apiService.post('/food/add', foodData) as Map);
    } catch (_) {
      await _saveOfflineDonation(foodData);
      return {
        'message': 'Donation saved offline and queued for sync.',
        'queued': true,
        'client_request_id': foodData['client_request_id'],
      };
    }
  }

  Future<Map<String, dynamic>> getSafetyStatus(int donationId) async {
    return Map<String, dynamic>.from(await _apiService.get('/food/safety-check/$donationId') as Map);
  }

  Future<Map<String, dynamic>> updateInventory(int donationId, String remainingQuantity) async {
    return Map<String, dynamic>.from(await _apiService.put('/food/inventory/$donationId', {
      'remainingQuantity': remainingQuantity,
    }) as Map);
  }

  Future<Map<String, dynamic>> getReceipt(int donationId) async {
    return Map<String, dynamic>.from(await _apiService.get('/food/receipt/$donationId') as Map);
  }

  Future<Map<String, dynamic>?> getVerification(int donationId) async {
    final response = await _apiService.get('/food/verification/$donationId');
    if (response == null) return null;
    return Map<String, dynamic>.from(response as Map);
  }

  Future<Map<String, dynamic>> verifyDelivery(int donationId, String otp) async {
    return Map<String, dynamic>.from(await _apiService.post('/food/verify-delivery/$donationId', {
      'otp': otp,
    }) as Map);
  }

  Future<Map<String, dynamic>> verifyQrToken(String qrToken) async {
    return Map<String, dynamic>.from(await _apiService.post('/food/verify-qr', {
      'qrToken': qrToken,
    }) as Map);
  }
}
