import '../../../core/network/api_client.dart';
import '../models/eligible_student_for_representative.dart';
import '../models/pending_registration.dart';
import '../models/assign_representative_response.dart';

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

  Future<List<EligibleStudentForRepresentative>> getEligibleStudentsForRepresentative() async {
    final rows = await apiClient.getList(
      'api/admin/students/eligible-for-representative',
      authenticated: true,
    );
    try {
      return rows.map(EligibleStudentForRepresentative.fromJson).toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<AssignRepresentativeResponse> assignRepresentative({
    required int userId,
    required int departmentId,
  }) async {
    final response = await apiClient.post(
      'api/admin/representatives',
      body: {
        'UserID': userId,
        'DepartmentID': departmentId,
      },
      authenticated: true,
    );
    try {
      return AssignRepresentativeResponse.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }
}
