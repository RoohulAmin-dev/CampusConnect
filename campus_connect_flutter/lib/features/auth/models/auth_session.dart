import 'session_user.dart';

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.expiresAtUtc,
    required this.user,
  });

  final String accessToken;
  final DateTime expiresAtUtc;
  final SessionUser user;
}

class RegistrationResult {
  const RegistrationResult({
    required this.accountStatus,
    required this.message,
  });

  final String accountStatus;
  final String message;
}
