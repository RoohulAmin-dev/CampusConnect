class EligibleStudentForRepresentative {
  const EligibleStudentForRepresentative({
    required this.userId,
    required this.fullName,
    required this.email,
    this.departmentId,
    this.departmentName,
  });

  final int userId;
  final String fullName;
  final String email;
  final int? departmentId;
  final String? departmentName;

  factory EligibleStudentForRepresentative.fromJson(Map<String, dynamic> json) {
    final userId = json['userID'];
    final fullName = json['fullName'];
    final email = json['email'];
    final departmentId = json['departmentID'];
    final departmentName = json['departmentName'];
    if (userId is! num ||
        fullName is! String ||
        email is! String ||
        (departmentId != null && departmentId is! num) ||
        (departmentName != null && departmentName is! String)) {
      throw const FormatException(
        'The server returned an invalid eligible student.',
      );
    }
    return EligibleStudentForRepresentative(
      userId: userId.toInt(),
      fullName: fullName,
      email: email,
      departmentId: departmentId?.toInt(),
      departmentName: departmentName as String?,
    );
  }

  String get displayName => '$fullName ($email)';

  String get displayDepartment {
    if (departmentName != null) return departmentName!;
    if (departmentId != null) return 'Department ID: $departmentId';
    return 'No department';
  }
}