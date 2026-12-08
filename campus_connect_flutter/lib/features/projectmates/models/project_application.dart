class ProjectApplication {
  const ProjectApplication({
    required this.id,
    required this.projectId,
    required this.projectTitle,
    required this.projectCreatorName,
    required this.status,
    required this.appliedAt,
    this.message,
  });

  final int id;
  final int projectId;
  final String projectTitle;
  final String projectCreatorName;
  final String status;
  final DateTime appliedAt;
  final String? message;

  factory ProjectApplication.fromJson(Map<String, dynamic> json) {
    final id = json['applicationID'];
    final projectId = json['projectID'];
    final projectTitle = json['projectTitle'];
    final creatorName = json['projectCreatorName'];
    final message = json['applicationMessage'];
    final status = json['applicationStatus'];
    final appliedAtValue = json['appliedAt'];
    if (id is! num ||
        projectId is! num ||
        projectTitle is! String ||
        creatorName is! String ||
        (message != null && message is! String) ||
        status is! String ||
        appliedAtValue is! String) {
      throw const FormatException(
        'The server returned an invalid project application.',
      );
    }
    final appliedAt = DateTime.tryParse(appliedAtValue);
    if (appliedAt == null) {
      throw const FormatException(
        'The server returned an invalid application date.',
      );
    }
    return ProjectApplication(
      id: id.toInt(),
      projectId: projectId.toInt(),
      projectTitle: projectTitle,
      projectCreatorName: creatorName,
      message: message as String?,
      status: status,
      appliedAt: appliedAt,
    );
  }
}

class ProjectApplicant {
  const ProjectApplicant({
    required this.id,
    required this.fullName,
    required this.status,
    required this.appliedAt,
    this.departmentName,
    this.message,
  });

  final int id;
  final String fullName;
  final String? departmentName;
  final String? message;
  final String status;
  final DateTime appliedAt;

  factory ProjectApplicant.fromJson(Map<String, dynamic> json) {
    final id = json['applicationID'];
    final fullName = json['applicantName'];
    final departmentName = json['departmentName'];
    final message = json['applicationMessage'];
    final status = json['applicationStatus'];
    final appliedAtValue = json['appliedAt'];
    if (id is! num ||
        fullName is! String ||
        (departmentName != null && departmentName is! String) ||
        (message != null && message is! String) ||
        status is! String ||
        appliedAtValue is! String) {
      throw const FormatException(
        'The server returned an invalid project applicant.',
      );
    }
    final appliedAt = DateTime.tryParse(appliedAtValue);
    if (appliedAt == null) {
      throw const FormatException(
        'The server returned an invalid application date.',
      );
    }
    return ProjectApplicant(
      id: id.toInt(),
      fullName: fullName,
      departmentName: departmentName as String?,
      message: message as String?,
      status: status,
      appliedAt: appliedAt,
    );
  }
}
