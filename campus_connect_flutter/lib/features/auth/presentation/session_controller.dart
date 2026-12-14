import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/credential_store.dart';
import '../data/auth_service.dart';
import '../models/auth_session.dart';
import '../models/session_user.dart';

enum SessionStatus { loading, signedOut, signedIn }

class SessionController extends ChangeNotifier {
  SessionController({
    required this._authService,
    required this._apiClient,
    required this._credentialStore,
  }) {
    _apiClient.onUnauthorized = _expireSession;
  }

  final AuthService _authService;
  final ApiClient _apiClient;
  final CredentialStore _credentialStore;

  SessionStatus _status = SessionStatus.loading;
  SessionUser? _user;
  String? _restoreError;
  int _profileImageVersion = 0;
  int _notificationVersion = 0;

  SessionStatus get status => _status;
  SessionUser? get user => _user;
  String? get restoreError => _restoreError;
  int get profileImageVersion => _profileImageVersion;
  int get notificationVersion => _notificationVersion;
  bool get isLoading => _status == SessionStatus.loading;
  bool get isSignedIn => _status == SessionStatus.signedIn;
  ApiClient get apiClient => _apiClient;

  Future<void> restore() async {
    final credentials = await _credentialStore.read();
    if (credentials == null ||
        !credentials.expiresAtUtc.isAfter(DateTime.now().toUtc())) {
      await _credentialStore.clear();
      _setSignedOut();
      return;
    }

    try {
      _user = await _authService.getCurrentUser();
      _restoreError = null;
      _status = SessionStatus.signedIn;
      notifyListeners();
    } on ApiException catch (exception) {
      if (exception.statusCode == 401) {
        await _credentialStore.clear();
        _setSignedOut();
        return;
      }
      _restoreError = exception.message;
      _setSignedOut();
    }
  }

  Future<AuthSession> login({
    required String universityCode,
    required String email,
    required String password,
  }) async {
    final session = await _authService.login(
      universityCode: universityCode,
      email: email,
      password: password,
    );
    _user = session.user;
    _restoreError = null;
    _status = SessionStatus.signedIn;
    notifyListeners();
    return session;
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
  }) {
    return _authService.register(
      universityCode: universityCode,
      registrationNo: registrationNo,
      fullName: fullName,
      email: email,
      password: password,
      departmentId: departmentId,
      profileImageBytes: profileImageBytes,
      profileImageFileName: profileImageFileName,
    );
  }

  void bumpNotificationVersion() {
    _notificationVersion++;
    notifyListeners();
  }

  Future<SessionUser> uploadProfileImage({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final user = await _authService.uploadProfileImage(
      bytes: bytes,
      fileName: fileName,
    );
    _user = user;
    _profileImageVersion++;
    notifyListeners();
    return user;
  }

  Future<void> signOut() async {
    await _credentialStore.clear();
    _setSignedOut();
  }

  Future<void> _expireSession() async {
    await _credentialStore.clear();
    _setSignedOut();
  }

  void _setSignedOut() {
    _user = null;
    _status = SessionStatus.signedOut;
    notifyListeners();
  }
}
