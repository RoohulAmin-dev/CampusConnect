import '../../../core/network/api_client.dart';
import '../models/pending_registration.dart';

class AdminApprovalService {
  const AdminApprovalService({required this.apiClient});

  final ApiClient apiClient;

  Future<List<PendingRegistration>> getPendingRegistrations() async {
    final rows = await apiClient.getList(
      'api/admin/registrations/pending',
      authenticated: true,
    );
    try {
      return rows.map(PendingRegistration.fromJson).toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<void> approve(int userId) async {
    await apiClient.patch(
      'api/admin/registrations/$userId/approve',
      authenticated: true,
    );
  }

  Future<void> reject(int userId) async {
    await apiClient.patch(
      'api/admin/registrations/$userId/reject',
      authenticated: true,
    );
  }
}
