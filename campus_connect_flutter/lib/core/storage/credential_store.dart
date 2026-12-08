import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StoredCredentials {
  const StoredCredentials({
    required this.accessToken,
    required this.expiresAtUtc,
  });

  final String accessToken;
  final DateTime expiresAtUtc;
}

abstract interface class CredentialStore {
  Future<StoredCredentials?> read();
  Future<void> write(StoredCredentials credentials);
  Future<void> clear();
}

class SecureCredentialStore implements CredentialStore {
  const SecureCredentialStore(this._storage);

  static const _tokenKey = 'campus_connect_access_token';
  static const _expiryKey = 'campus_connect_access_token_expiry';

  final FlutterSecureStorage _storage;

  @override
  Future<StoredCredentials?> read() async {
    final values = await Future.wait([
      _storage.read(key: _tokenKey),
      _storage.read(key: _expiryKey),
    ]);
    final token = values[0];
    final expiryValue = values[1];
    if (token == null || token.isEmpty || expiryValue == null) {
      return null;
    }

    final expiresAtUtc = DateTime.tryParse(expiryValue);
    if (expiresAtUtc == null) {
      await clear();
      return null;
    }
    return StoredCredentials(
      accessToken: token,
      expiresAtUtc: expiresAtUtc.toUtc(),
    );
  }

  @override
  Future<void> write(StoredCredentials credentials) async {
    await _storage.write(key: _tokenKey, value: credentials.accessToken);
    await _storage.write(
      key: _expiryKey,
      value: credentials.expiresAtUtc.toUtc().toIso8601String(),
    );
  }

  @override
  Future<void> clear() async {
    await Future.wait([
      _storage.delete(key: _tokenKey),
      _storage.delete(key: _expiryKey),
    ]);
  }
}
