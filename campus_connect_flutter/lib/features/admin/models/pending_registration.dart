class PendingRegistration {
  const PendingRegistration({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.registrationNo,
    required this.universityCode,
    required this.createdAt,
    this.departmentName,
  });

  final int userId;
  final String fullName;
  final String email;
  final String registrationNo;
  final String universityCode;
  final String? departmentName;
  final DateTime createdAt;

  factory PendingRegistration.fromJson(Map<String, dynamic> json) {
    final userId = json['userID'];
    final fullName = json['fullName'];
    final email = json['email'];
    final registrationNo = json['registrationNo'];
    final universityCode = json['universityCode'];
    final createdAtValue = json['createdAt'];
    final departmentName = json['departmentName'];
    if (userId is! num ||
        fullName is! String ||
        email is! String ||
        registrationNo is! String ||
        universityCode is! String ||
        createdAtValue is! String ||
        (departmentName != null && departmentName is! String)) {
      throw const FormatException(
        'The server returned an invalid pending registration.',
      );
    }

    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'The server returned an invalid pending registration date.',
      );
    }
    return PendingRegistration(
      userId: userId.toInt(),
      fullName: fullName,
      email: email,
      registrationNo: registrationNo,
      universityCode: universityCode,
      departmentName: departmentName as String?,
      createdAt: createdAt,
    );
  }
}
