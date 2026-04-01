import '../services/api_service.dart';

class VolunteerRepository {
  final ApiService _apiService = ApiService();

  Future<List<dynamic>> getAvailableTasks() async {
    return await _apiService.get('/volunteer/tasks');
  }

  Future<Map<String, dynamic>> acceptTask(int taskId) async {
    return await _apiService.post('/volunteer/accept-task', {'taskId': taskId});
  }

  Future<void> rejectTask(int taskId) async {
    await _apiService.post('/volunteer/reject-task', {'taskId': taskId});
  }

  Future<void> updateTaskStatus(
    int taskId,
    String status, {
    double? latitude,
    double? longitude,
    String? eta,
  }) async {
    await _apiService.post('/volunteer/update-status', {
      'taskId': taskId,
      'status': status,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (eta != null) 'eta': eta,
    });
  }

  Future<Map<String, dynamic>> updateAvailability({
    required bool availability,
    double? latitude,
    double? longitude,
  }) async {
    return await _apiService.put('/volunteer/availability', {
      'availability': availability,
      'latitude': latitude,
      'longitude': longitude,
    });
  }
}
