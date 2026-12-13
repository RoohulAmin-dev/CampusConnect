class SessionUser {
  const SessionUser({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.registrationNo,
    required this.universityCode,
    required this.roles,
    this.departmentId,
    this.profileImageUrl,
  });

  final int userId;
  final String fullName;
  final String email;
  final String registrationNo;
  final String universityCode;
  final int? departmentId;
  final String? profileImageUrl;
  final List<String> roles;

  bool get isStudent => roles.contains('Student');
  bool get isDepartmentRepresentative =>
      roles.contains('DepartmentRepresentative');
  bool get isAdministrator => roles.contains('Administrator');

  factory SessionUser.fromJson(Map<String, dynamic> json) {
    final rolesValue = json['roles'];
    if (rolesValue is! List || rolesValue.any((role) => role is! String)) {
      throw const FormatException('The user response has invalid roles.');
    }

    return SessionUser(
      userId: _requiredInt(json, 'userID'),
      fullName: _requiredString(json, 'fullName'),
      email: _requiredString(json, 'email'),
      registrationNo: _requiredString(json, 'registrationNo'),
      universityCode: _requiredString(json, 'universityCode'),
      departmentId: (json['departmentID'] as num?)?.toInt(),
      profileImageUrl: _optionalString(json, 'profileImageUrl'),
      roles: List<String>.unmodifiable(rolesValue.cast<String>()),
    );
  }

  static int _requiredInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is num) return value.toInt();
    throw FormatException('The user response is missing $key.');
  }

  static String _requiredString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String) return value;
    throw FormatException('The user response is missing $key.');
  }

  static String? _optionalString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is String) return value;
    throw FormatException('The user response has an invalid $key.');
  }
}
