class AssignRepresentativeResponse {
  const AssignRepresentativeResponse({
    required this.userId,
    required this.roleName,
    required this.departmentId,
    required this.departmentName,
    required this.updatedAt,
  });

  final int userId;
  final String roleName;
  final int departmentId;
  final String departmentName;
  final DateTime updatedAt;

  factory AssignRepresentativeResponse.fromJson(Map<String, dynamic> json) {
    final userId = json['userID'];
    final roleName = json['roleName'];
    final departmentId = json['departmentID'];
    final departmentName = json['departmentName'];
    final updatedAtValue = json['updatedAt'];
    if (userId is! num ||
        roleName is! String ||
        departmentId is! num ||
        departmentName is! String ||
        updatedAtValue is! String) {
      throw const FormatException(
        'The server returned an invalid assign representative response.',
      );
    }
    final updatedAt = DateTime.tryParse(updatedAtValue);
    if (updatedAt == null) {
      throw const FormatException(
        'The server returned an invalid assign representative response date.',
      );
    }
    return AssignRepresentativeResponse(
      userId: userId.toInt(),
      roleName: roleName,
      departmentId: departmentId.toInt(),
      departmentName: departmentName,
      updatedAt: updatedAt.toUtc(),
    );
  }
}