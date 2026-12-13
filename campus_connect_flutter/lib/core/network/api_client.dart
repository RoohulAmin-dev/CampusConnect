import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../storage/credential_store.dart';

class ApiException implements Exception {
  const ApiException({required this.message, this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    required String baseUrl,
    required this._credentialStore,
    http.Client? httpClient,
    this.onUnauthorized,
  }) : _baseUri = Uri.parse(baseUrl.endsWith('/') ? baseUrl : '$baseUrl/'),
       _httpClient = httpClient ?? http.Client();

  final Uri _baseUri;
  final CredentialStore _credentialStore;
  final http.Client _httpClient;
  Future<void> Function()? onUnauthorized;

  Future<Map<String, dynamic>> get(
    String path, {
    bool authenticated = false,
    Map<String, String>? queryParameters,
  }) async {
    final response = await _send(
      path,
      method: 'GET',
      authenticated: authenticated,
      queryParameters: queryParameters,
    );
    return _decodeObject(response);
  }

  Future<List<Map<String, dynamic>>> getList(
    String path, {
    bool authenticated = false,
    Map<String, String>? queryParameters,
  }) async {
    final response = await _send(
      path,
      method: 'GET',
      authenticated: authenticated,
      queryParameters: queryParameters,
    );
    return _decodeList(response);
  }

  Future<Uint8List> getBytes(String path, {bool authenticated = false}) async {
    final response = await _send(
      path,
      method: 'GET',
      authenticated: authenticated,
    );
    return response.bodyBytes;
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, Object?>? body,
    bool authenticated = false,
  }) async {
    final response = await _send(
      path,
      method: 'POST',
      body: body,
      authenticated: authenticated,
    );
    return _decodeObject(response);
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, Object?>? body,
    bool authenticated = false,
  }) async {
    final response = await _send(
      path,
      method: 'PATCH',
      body: body,
      authenticated: authenticated,
    );
    return _decodeObject(response);
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, Object?>? body,
    bool authenticated = false,
  }) async {
    final response = await _send(
      path,
      method: 'PUT',
      body: body,
      authenticated: authenticated,
    );
    return _decodeObject(response);
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    bool authenticated = false,
  }) async {
    final response = await _send(
      path,
      method: 'DELETE',
      authenticated: authenticated,
    );
    return _decodeObject(response);
  }

  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required String fieldName,
    Uint8List? bytes,
    String? fileName,
    Map<String, String>? fields,
    bool authenticated = false,
  }) async {
    final request = http.MultipartRequest('POST', _baseUri.resolve(path));
    request.headers.addAll(await _buildHeaders(authenticated: authenticated));
    if (fields != null) {
      request.fields.addAll(fields);
    }
    if (bytes != null && fileName != null) {
      request.files.add(
        http.MultipartFile.fromBytes(fieldName, bytes, filename: fileName),
      );
    }
    final response = await _sendRequest(request, authenticated: authenticated);
    return _decodeObject(response);
  }

  Future<http.Response> _send(
    String path, {
    required String method,
    Map<String, Object?>? body,
    required bool authenticated,
    Map<String, String>? queryParameters,
  }) async {
    final uri = queryParameters != null && queryParameters.isNotEmpty
        ? _baseUri.resolve(path).replace(queryParameters: queryParameters)
        : _baseUri.resolve(path);
    final request = http.Request(method, uri)
      ..headers.addAll(
        await _buildHeaders(
          authenticated: authenticated,
          hasJsonBody: body != null,
        ),
      );
    if (body != null) {
      request.body = jsonEncode(body);
    }
    return _sendRequest(request, authenticated: authenticated);
  }

  Future<Map<String, String>> _buildHeaders({
    required bool authenticated,
    bool hasJsonBody = false,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (hasJsonBody) {
      headers['Content-Type'] = 'application/json; charset=utf-8';
    }
    if (authenticated) {
      final credentials = await _credentialStore.read();
      if (credentials == null ||
          !credentials.expiresAtUtc.isAfter(DateTime.now().toUtc())) {
        await _credentialStore.clear();
        await onUnauthorized?.call();
        throw const ApiException(
          message: 'Your session has expired. Please sign in again.',
        );
      }
      headers['Authorization'] = 'Bearer ${credentials.accessToken}';
    }
    return headers;
  }

  Future<http.Response> _sendRequest(
    http.BaseRequest request, {
    required bool authenticated,
  }) async {
    late final http.StreamedResponse streamedResponse;
    try {
      streamedResponse = await _httpClient
          .send(request)
          .timeout(const Duration(seconds: 20));
    } on http.ClientException {
      throw const ApiException(
        message: 'Unable to reach CampusConnect. Check your connection and try again.',
      );
    } on TimeoutException {
      throw const ApiException(
        message: 'The request timed out. Please try again.',
      );
    }
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }

    final error = _readError(response);
    if (authenticated && response.statusCode == 401) {
      await _credentialStore.clear();
      await onUnauthorized?.call();
    }
    throw ApiException(message: error, statusCode: response.statusCode);
  }

  Map<String, dynamic> _decodeObject(http.Response response) {
    if (response.body.isEmpty) {
      return <String, dynamic>{};
    }
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } on FormatException {
      throw const ApiException(
        message: 'The server returned an invalid response.',
      );
    }
    throw const ApiException(
      message: 'The server returned an unexpected response.',
    );
  }

  List<Map<String, dynamic>> _decodeList(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is List &&
          decoded.every((item) => item is Map<String, dynamic>)) {
        return decoded.cast<Map<String, dynamic>>();
      }
    } on FormatException {
      throw const ApiException(
        message: 'The server returned an invalid response.',
      );
    }
    throw const ApiException(
      message: 'The server returned an unexpected response.',
    );
  }

  String _readError(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'];
        final title = decoded['title'];
        final message = decoded['message'];
        if (detail is String && detail.isNotEmpty) return detail;
        if (message is String && message.isNotEmpty) return message;
        if (title is String && title.isNotEmpty) return title;
      }
    } on FormatException {
      // Use the status-based message for non-JSON responses.
    }

    return switch (response.statusCode) {
      400 => 'Please check the information you entered.',
      401 =>
        'Your credentials are invalid or the account is awaiting approval.',
      403 => 'You do not have permission to perform this action.',
      404 => 'The requested resource could not be found.',
      >= 500 =>
        'The service is temporarily unavailable. Please try again later.',
      _ => 'The request could not be completed. Please try again.',
    };
  }
}
