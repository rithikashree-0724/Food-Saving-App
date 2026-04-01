import '../services/api_service.dart';

class NgoRepository {
  final ApiService _apiService = ApiService();

  Future<Map<String, dynamic>> getNgoDashboard() async {
    return await _apiService.get('/ngo/dashboard');
  }

  Future<Map<String, dynamic>> requestFood(int foodId) async {
    return await _apiService.post('/ngo/request', {'foodId': foodId});
  }

  Future<Map<String, dynamic>> confirmDelivery(int taskId) async {
    return await _apiService.post('/ngo/confirm-delivery', {'taskId': taskId});
  }

  Future<Map<String, dynamic>> getProfile() async {
    return await _apiService.get('/ngo/profile');
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> payload) async {
    return await _apiService.put('/ngo/profile', payload);
  }
}
