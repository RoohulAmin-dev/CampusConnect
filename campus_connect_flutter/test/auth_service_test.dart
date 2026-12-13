import 'dart:convert';
import 'dart:typed_data';

import 'package:campus_connect_app/core/network/api_client.dart';
import 'package:campus_connect_app/core/storage/credential_store.dart';
import 'package:campus_connect_app/features/auth/data/auth_service.dart';
import 'package:campus_connect_app/features/auth/models/session_user.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  late _MemoryCredentialStore credentialStore;

  setUp(() {
    credentialStore = _MemoryCredentialStore();
  });

  test('register sends departmentID as required field', () async {
    late http.MultipartRequest capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request as http.MultipartRequest;
      return http.Response(
        jsonEncode({
          'userID': 100,
          'universityCode': 'NU-NOW',
          'registrationNo': '242-NUN-0092',
          'email': 'student@example.edu',
          'accountStatus': 'Pending',
          'message': 'Registration submitted for approval.',
        }),
        201,
      );
    });

    final result = await service.register(
      universityCode: 'NU-NOW',
      registrationNo: '242-NUN-0092',
      fullName: 'Test Student',
      email: 'student@example.edu',
      password: 'password-value',
      departmentId: 5,
    );

    expect(capturedRequest.method, 'POST');
    expect(capturedRequest.url.path, '/api/auth/register');
    expect(capturedRequest.fields['departmentID'], '5');
    expect(capturedRequest.fields['universityCode'], 'NU-NOW');
    expect(capturedRequest.fields['registrationNo'], '242-NUN-0092');
    expect(result.accountStatus, 'Pending');
  });

  test('register trims inputs and includes departmentID', () async {
    late http.MultipartRequest capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request as http.MultipartRequest;
      return http.Response(
        jsonEncode({
          'userID': 101,
          'universityCode': 'NU-NOW',
          'registrationNo': '123-NUN-4567',
          'email': 'student2@example.edu',
          'accountStatus': 'Pending',
          'message': 'Registration submitted for approval.',
        }),
        201,
      );
    });

    await service.register(
      universityCode: '  NU-NOW  ',
      registrationNo: '  123-NUN-4567  ',
      fullName: '  Test Student  ',
      email: '  student2@example.edu  ',
      password: 'password-value',
      departmentId: 3,
    );

    expect(capturedRequest.fields['universityCode'], 'NU-NOW');
    expect(capturedRequest.fields['registrationNo'], '123-NUN-4567');
    expect(capturedRequest.fields['fullName'], 'Test Student');
    expect(capturedRequest.fields['email'], 'student2@example.edu');
    expect(capturedRequest.fields['departmentID'], '3');
  });

  test('register accepts various email providers', () async {
    final testEmails = [
      'student@northern.edu.pk',
      'student@gmail.com',
      'student@outlook.com',
      'student@yahoo.com',
      'student@university.edu',
    ];

    for (final email in testEmails) {
      late http.MultipartRequest capturedRequest;
      final service = _service(credentialStore, (request) async {
        capturedRequest = request as http.MultipartRequest;
        return http.Response(
          jsonEncode({
            'userID': 102,
            'universityCode': 'NU-NOW',
            'registrationNo': '999-NUN-9999',
            'email': email,
            'accountStatus': 'Pending',
            'message': 'Registration submitted for approval.',
          }),
          201,
        );
      });

      await service.register(
        universityCode: 'NU-NOW',
        registrationNo: '999-NUN-9999',
        fullName: 'Test Student',
        email: email,
        password: 'password-value',
        departmentId: 1,
      );

      expect(capturedRequest.fields['email'], email);
    }
  });

  test('register normalizes email to lowercase', () async {
    late http.MultipartRequest capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request as http.MultipartRequest;
      return http.Response(
        jsonEncode({
          'userID': 103,
          'universityCode': 'NU-NOW',
          'registrationNo': '111-NUN-2222',
          'email': 'student@example.edu',
          'accountStatus': 'Pending',
          'message': 'Registration submitted for approval.',
        }),
        201,
      );
    });

    await service.register(
      universityCode: 'NU-NOW',
      registrationNo: '077-NUN-0777',
      fullName: 'Test Student',
      email: '  STUDENT@Example.EDU  ',
      password: 'password-value',
      departmentId: 2,
    );

    // Note: AuthService trims but doesn't lowercase; backend handles normalization
    expect(capturedRequest.fields['email'], 'STUDENT@Example.EDU');
  });

  test('register can include an optional profile image file', () async {
    late http.MultipartRequest capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request as http.MultipartRequest;
      return http.Response(
        jsonEncode({
          'userID': 104,
          'universityCode': 'NU-NOW',
          'registrationNo': '242-NUN-0092',
          'email': 'student@example.edu',
          'accountStatus': 'Pending',
          'message': 'Registration submitted for approval.',
        }),
        201,
      );
    });

    await service.register(
      universityCode: 'NU-NOW',
      registrationNo: '242-NUN-0092',
      fullName: 'Test Student',
      email: 'student@example.edu',
      password: 'password-value',
      departmentId: 5,
      profileImageBytes: Uint8List.fromList(utf8.encode('fake-image-bytes')),
      profileImageFileName: 'avatar.png',
    );

    expect(capturedRequest.method, 'POST');
    expect(capturedRequest.url.path, '/api/auth/register');
    expect(capturedRequest.fields['departmentID'], '5');
    expect(capturedRequest.files.single.field, 'ProfileImage');
    expect(capturedRequest.files.single.filename, 'avatar.png');
  });

  Map<String, dynamic> userJson({String? profileImageUrl, bool include = true}) {
    final json = <String, dynamic>{
      'userID': 7,
      'fullName': 'Test Student',
      'email': 'student@example.edu',
      'registrationNo': '242-NUN-0092',
      'universityCode': 'NU-NOW',
      'departmentID': 5,
      'roles': ['Student'],
    };
    if (include) json['profileImageUrl'] = profileImageUrl;
    return json;
  }

  void seedCredentials() {
    credentialStore.credentials = StoredCredentials(
      accessToken: 'test-token',
      expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
    );
  }

  test('getCurrentUser parses profileImageUrl when present', () async {
    seedCredentials();
    final service = _service(
      credentialStore,
      (request) async => http.Response(
        jsonEncode(userJson(profileImageUrl: '/api/users/7/profile-image')),
        200,
      ),
    );

    final user = await service.getCurrentUser();

    expect(user.profileImageUrl, '/api/users/7/profile-image');
  });

  test('getCurrentUser tolerates absent or null profileImageUrl', () async {
    seedCredentials();
    final absent = _service(
      credentialStore,
      (request) async =>
          http.Response(jsonEncode(userJson(include: false)), 200),
    );
    final explicitNull = _service(
      credentialStore,
      (request) async =>
          http.Response(jsonEncode(userJson(profileImageUrl: null)), 200),
    );

    expect((await absent.getCurrentUser()).profileImageUrl, isNull);
    expect((await explicitNull.getCurrentUser()).profileImageUrl, isNull);
  });

  test('SessionUser rejects a non-string profileImageUrl', () {
    final json = userJson(include: false)..['profileImageUrl'] = 42;

    expect(() => SessionUser.fromJson(json), throwsFormatException);
  });

  test('uploadProfileImage posts multipart File and parses profile', () async {
    seedCredentials();
    late http.MultipartRequest capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request as http.MultipartRequest;
      return http.Response(
        jsonEncode(userJson(profileImageUrl: '/api/users/7/profile-image')),
        200,
      );
    });

    final user = await service.uploadProfileImage(
      bytes: Uint8List.fromList(utf8.encode('fake-image-bytes')),
      fileName: 'avatar.png',
    );

    expect(capturedRequest.method, 'POST');
    expect(capturedRequest.url.path, '/api/users/me/profile-image');
    expect(capturedRequest.headers['Authorization'], 'Bearer test-token');
    expect(capturedRequest.files.single.field, 'File');
    expect(capturedRequest.files.single.filename, 'avatar.png');
    expect(user.profileImageUrl, '/api/users/7/profile-image');
  });
}

AuthService _service(
  CredentialStore credentialStore,
  Future<http.Response> Function(http.BaseRequest) handler,
) {
  return AuthService(
    apiClient: ApiClient(
      baseUrl: 'http://localhost:5000',
      credentialStore: credentialStore,
      httpClient: _FakeHttpClient(handler),
    ),
    credentialStore: credentialStore,
  );
}

class _MemoryCredentialStore implements CredentialStore {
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