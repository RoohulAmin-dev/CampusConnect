import 'dart:convert';

import 'package:campus_connect_app/core/network/api_client.dart';
import 'package:campus_connect_app/core/storage/credential_store.dart';
import 'package:campus_connect_app/features/complaints/data/complaint_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  late _MemoryCredentialStore credentialStore;

  setUp(() {
    credentialStore = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'representative-test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
  });

  test('department queue parses only the representative DTO fields', () async {
    late http.BaseRequest capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request;
      return http.Response(jsonEncode([_departmentComplaint]), 200);
    });

    final complaints = await service.getDepartmentComplaints();

    expect(capturedRequest.url.path, '/api/complaints/department');
    expect(
      capturedRequest.headers['authorization'],
      'Bearer representative-test-token',
    );
    expect(complaints.single.id, 15);
    expect(complaints.single.studentName, 'Student Reporter');
    expect(complaints.single.status, 'UnderReview');
  });

  test(
    'status updates use the existing patch route and request contract',
    () async {
      late http.Request capturedRequest;
      final service = _service(credentialStore, (request) async {
        capturedRequest = request as http.Request;
        return http.Response(
          jsonEncode({
            'complaintID': 15,
            'previousStatus': 'UnderReview',
            'status': 'InProgress',
            'assignedToUserID': 84,
            'updatedAt': '2026-12-08T11:00:00Z',
          }),
          200,
        );
      });

      await service.updateComplaintStatus(
        complaintId: 15,
        status: 'InProgress',
        remarks: '  A technician is investigating.  ',
      );

      expect(capturedRequest.method, 'PATCH');
      expect(capturedRequest.url.path, '/api/complaints/15/status');
      expect(jsonDecode(capturedRequest.body), {
        'status': 'InProgress',
        'remarks': 'A technician is investigating.',
      });
    },
  );

  test('official responses use the existing response route', () async {
    late http.Request capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request as http.Request;
      return http.Response(
        jsonEncode({
          'responseID': 4,
          'complaintID': 15,
          'responseText': 'A technician has been assigned.',
          'representativeName': 'Department Representative',
          'createdAt': '2026-12-08T11:00:00Z',
        }),
        201,
      );
    });

    await service.addOfficialResponse(
      complaintId: 15,
      responseText: '  A technician has been assigned.  ',
    );

    expect(capturedRequest.method, 'POST');
    expect(capturedRequest.url.path, '/api/complaints/15/responses');
    expect(jsonDecode(capturedRequest.body), {
      'responseText': 'A technician has been assigned.',
    });
  });

  test('submitComplaint sends department selection and parses response', () async {
    late http.Request capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request as http.Request;
      return http.Response(
        jsonEncode({
          'complaintID': 20,
          'departmentID': 5,
          'departmentName': 'Computer Science',
          'title': 'Wi-Fi issue',
          'description': 'Connection drops',
          'category': 'IT',
          'priority': 'Normal',
          'status': 'Submitted',
          'createdAt': '2026-12-10T10:00:00Z',
        }),
        201,
      );
    });

    final complaint = await service.submitComplaint(
      departmentId: 5,
      title: '  Wi-Fi issue  ',
      description: '  Connection drops  ',
      category: 'IT',
    );

    expect(capturedRequest.method, 'POST');
    expect(capturedRequest.url.path, '/api/complaints');
    expect(jsonDecode(capturedRequest.body), {
      'departmentID': 5,
      'title': 'Wi-Fi issue',
      'description': 'Connection drops',
      'category': 'IT',
    });
    expect(complaint.id, 20);
    expect(complaint.title, 'Wi-Fi issue');
  });
}

const _departmentComplaint = {
  'complaintID': 15,
  'studentName': 'Student Reporter',
  'title': 'Wi-Fi access point issue',
  'description': 'Connection drops in the library.',
  'category': 'IT',
  'priority': 'Normal',
  'status': 'UnderReview',
  'createdAt': '2026-12-08T10:00:00Z',
};

ComplaintService _service(
  CredentialStore credentialStore,
  Future<http.Response> Function(http.BaseRequest) handler,
) {
  return ComplaintService(
    apiClient: ApiClient(
      baseUrl: 'http://localhost:5000',
      credentialStore: credentialStore,
      httpClient: _FakeHttpClient(handler),
    ),
  );
}

class _MemoryCredentialStore implements CredentialStore {
  _MemoryCredentialStore(this.credentials);

  StoredCredentials? credentials;

  @override
  Future<void> clear() async => credentials = null;

  @override
  Future<StoredCredentials?> read() async => credentials;

  @override
  Future<void> write(StoredCredentials value) async {
    credentials = value;
  }
}

class _FakeHttpClient extends http.BaseClient {
  _FakeHttpClient(this.handler);

  final Future<http.Response> Function(http.BaseRequest) handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await handler(request);
    return http.StreamedResponse(
      Stream.value(utf8.encode(response.body)),
      response.statusCode,
      headers: response.headers,
      reasonPhrase: response.reasonPhrase,
    );
  }
}
