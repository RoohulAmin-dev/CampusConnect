import 'dart:typed_data';

import '../../../core/network/api_client.dart';
import '../../../core/storage/credential_store.dart';
import '../models/auth_session.dart';
import '../models/session_user.dart';
import '../models/department.dart';

class AuthService {
  const AuthService({required this._apiClient, required this._credentialStore});

  final ApiClient _apiClient;
  final CredentialStore _credentialStore;

  Future<AuthSession> login({
    required String universityCode,
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post(
      'api/auth/login',
      body: {
        'universityCode': universityCode.trim(),
        'email': email.trim(),
        'password': password,
      },
    );
    final accessToken = response['accessToken'];
    final tokenType = response['tokenType'];
    final expiryValue = response['expiresAtUtc'];
    final userValue = response['user'];
    if (accessToken is! String ||
        accessToken.isEmpty ||
        tokenType is! String ||
        tokenType.toLowerCase() != 'bearer' ||
        expiryValue is! String ||
        userValue is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'The server returned an invalid sign-in response.',
      );
    }

    late final DateTime expiresAtUtc;
    try {
      expiresAtUtc = DateTime.parse(expiryValue).toUtc();
    } on FormatException {
      throw const ApiException(
        message: 'The server returned an invalid sign-in response.',
      );
    }
    if (!expiresAtUtc.isAfter(DateTime.now().toUtc())) {
      throw const ApiException(
        message: 'The server returned an expired sign-in session.',
      );
    }

    final user = SessionUser.fromJson(userValue);
    if (!user.isStudent &&
        !user.isDepartmentRepresentative &&
        !user.isAdministrator) {
      throw const ApiException(
        message: 'This account does not have access to CampusConnect.',
      );
    }
    final session = AuthSession(
      accessToken: accessToken,
      expiresAtUtc: expiresAtUtc,
      user: user,
    );
    await _credentialStore.write(
      StoredCredentials(accessToken: accessToken, expiresAtUtc: expiresAtUtc),
    );
    return session;
  }

  Future<List<Department>> getDepartments(String universityCode) async {
    final response = await _apiClient.getList(
      'api/departments',
      queryParameters: {'universityCode': universityCode.trim()},
    );
    try {
      return response.map(Department.fromJson).toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<RegistrationResult> register({
    required String universityCode,
    required String registrationNo,
    required String fullName,
    required String email,
    required String password,
    required int departmentId,
    Uint8List? profileImageBytes,
    String? profileImageFileName,
  }) async {
    final response = await _apiClient.postMultipart(
      'api/auth/register',
      fieldName: 'ProfileImage',
      bytes: profileImageBytes,
      fileName: profileImageFileName,
      fields: {
        'universityCode': universityCode.trim(),
        'registrationNo': registrationNo.trim(),
        'fullName': fullName.trim(),
        'email': email.trim(),
        'password': password,
        'departmentID': '$departmentId',
      },
    );
    final accountStatus = response['accountStatus'];
    final message = response['message'];
    if (accountStatus is! String || message is! String) {
      throw const ApiException(
        message: 'The server returned an invalid registration response.',
      );
    }
    return RegistrationResult(accountStatus: accountStatus, message: message);
  }

  Future<SessionUser> getCurrentUser() async {
    final response = await _apiClient.get('api/users/me', authenticated: true);
    try {
      return SessionUser.fromJson(response);
    } on FormatException {
      throw const ApiException(
        message: 'The server returned an invalid user profile.',
      );
    }
  }

  Future<SessionUser> uploadProfileImage({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final response = await _apiClient.postMultipart(
      'api/users/me/profile-image',
      fieldName: 'File',
      bytes: bytes,
      fileName: fileName,
      authenticated: true,
    );
    try {
      return SessionUser.fromJson(response);
    } on FormatException {
      throw const ApiException(
        message: 'The server returned an invalid user profile.',
      );
    }
  }
}
