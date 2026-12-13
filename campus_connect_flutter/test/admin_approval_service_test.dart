import 'dart:convert';

import 'package:campus_connect_app/core/network/api_client.dart';
import 'package:campus_connect_app/core/storage/credential_store.dart';
import 'package:campus_connect_app/features/admin/data/admin_approval_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  late _MemoryCredentialStore credentialStore;

  setUp(() {
    credentialStore = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'admin-test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
  });

  test('getPendingRegistrations parses only the DTO fields', () async {
    late http.BaseRequest capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request;
      return http.Response(jsonEncode([_pendingRegistrationJson]), 200);
    });

    final registrations = await service.getPendingRegistrations();

    expect(capturedRequest.url.path, '/api/admin/registrations/pending');
    expect(
      capturedRequest.headers['authorization'],
      'Bearer admin-test-token',
    );
    expect(registrations.single.userId, 42);
    expect(registrations.single.fullName, 'John Doe');
    expect(registrations.single.email, 'john.doe@example.com');
  });

  test('getEligibleStudentsForRepresentative fetches and parses students', () async {
    late http.BaseRequest capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request;
      return http.Response(jsonEncode([_eligibleStudentJson, _eligibleStudentJson2]), 200);
    });

    final students = await service.getEligibleStudentsForRepresentative();

    expect(capturedRequest.url.path, '/api/admin/students/eligible-for-representative');
    expect(
      capturedRequest.headers['authorization'],
      'Bearer admin-test-token',
    );
    expect(students.length, 2);
    expect(students[0].userId, 101);
    expect(students[0].fullName, 'Alice Student');
    expect(students[0].email, 'alice@university.edu');
    expect(students[0].departmentId, 5);
    expect(students[0].departmentName, 'Computer Science');
    expect(students[1].userId, 102);
    expect(students[1].fullName, 'Bob Student');
    expect(students[1].email, 'bob@university.edu');
    expect(students[1].departmentId, null);
    expect(students[1].departmentName, null);
  });

  test('assignRepresentative posts the correct request contract', () async {
    late http.Request capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request as http.Request;
      return http.Response(
        jsonEncode({
          'userID': 101,
          'roleName': 'DepartmentRepresentative',
          'departmentID': 5,
          'departmentName': 'Computer Science',
          'updatedAt': '2026-12-10T10:00:00Z',
        }),
        201,
      );
    });

    final response = await service.assignRepresentative(
      userId: 101,
      departmentId: 5,
    );

    expect(capturedRequest.method, 'POST');
    expect(capturedRequest.url.path, '/api/admin/representatives');
    expect(jsonDecode(capturedRequest.body), {
      'UserID': 101,
      'DepartmentID': 5,
    });
    expect(response.userId, 101);
    expect(response.roleName, 'DepartmentRepresentative');
    expect(response.departmentId, 5);
    expect(response.departmentName, 'Computer Science');
  });

  test('approve calls the correct endpoint', () async {
    late http.BaseRequest capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request;
      return http.Response('', 200);
    });

    await service.approve(42);

    expect(capturedRequest.method, 'PATCH');
    expect(capturedRequest.url.path, '/api/admin/registrations/42/approve');
  });

  test('reject calls the correct endpoint', () async {
    late http.BaseRequest capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request;
      return http.Response('', 200);
    });

    await service.reject(42);

    expect(capturedRequest.method, 'PATCH');
    expect(capturedRequest.url.path, '/api/admin/registrations/42/reject');
  });
}

const _pendingRegistrationJson = {
  'userID': 42,
  'fullName': 'John Doe',
  'email': 'john.doe@example.com',
  'registrationNo': 'CS2023001',
  'universityCode': 'UNIV01',
  'departmentName': 'Computer Science',
  'createdAt': '2026-12-08T10:00:00Z',
};

const _eligibleStudentJson = {
  'userID': 101,
  'fullName': 'Alice Student',
  'email': 'alice@university.edu',
  'departmentID': 5,
  'departmentName': 'Computer Science',
};

const _eligibleStudentJson2 = {
  'userID': 102,
  'fullName': 'Bob Student',
  'email': 'bob@university.edu',
  'departmentID': null,
  'departmentName': null,
};

AdminApprovalService _service(
  CredentialStore credentialStore,
  Future<http.Response> Function(http.BaseRequest) handler,
) {
  return AdminApprovalService(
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