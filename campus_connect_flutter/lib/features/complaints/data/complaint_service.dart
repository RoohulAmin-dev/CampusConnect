import '../../../core/network/api_client.dart';
import '../models/complaint.dart';
import '../models/complaint_details.dart';
import '../models/department_complaint.dart';

class ComplaintService {
  const ComplaintService({required this.apiClient});

  final ApiClient apiClient;

  Future<List<DepartmentComplaint>> getDepartmentComplaints() async {
    final response = await apiClient.getList(
      'api/complaints/department',
      authenticated: true,
    );
    try {
      return response.map(DepartmentComplaint.fromJson).toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<void> updateComplaintStatus({
    required int complaintId,
    required String status,
    String? remarks,
  }) async {
    final normalizedRemarks = remarks?.trim();
    await apiClient.patch(
      'api/complaints/$complaintId/status',
      body: {
        'status': status,
        'remarks': normalizedRemarks == null || normalizedRemarks.isEmpty
            ? null
            : normalizedRemarks,
      },
      authenticated: true,
    );
  }

  Future<void> addOfficialResponse({
    required int complaintId,
    required String responseText,
  }) async {
    await apiClient.post(
      'api/complaints/$complaintId/responses',
      body: {'responseText': responseText.trim()},
      authenticated: true,
    );
  }

  Future<List<Complaint>> getMyComplaints() async {
    final response = await apiClient.getList(
      'api/complaints/my',
      authenticated: true,
    );
    try {
      return response.map(Complaint.fromJson).toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<ComplaintDetails> getComplaintDetails(int complaintId) async {
    final response = await apiClient.get(
      'api/complaints/$complaintId',
      authenticated: true,
    );
    try {
      return ComplaintDetails.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<Complaint> submitComplaint({
    required int departmentId,
    required String title,
    required String description,
    required String category,
  }) async {
    final response = await apiClient.post(
      'api/complaints',
      body: {
        'departmentID': departmentId,
        'title': title.trim(),
        'description': description.trim(),
        'category': category,
      },
      authenticated: true,
    );
    try {
      return Complaint.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }
}
