class ProjectTeamMember {
  const ProjectTeamMember({
    required this.userId,
    required this.fullName,
    required this.isProjectCreator,
    this.departmentName,
    this.joinedAt,
  });

  final int userId;
  final String fullName;
  final String? departmentName;
  final DateTime? joinedAt;
  final bool isProjectCreator;

  factory ProjectTeamMember.fromJson(Map<String, dynamic> json) {
    final userId = json['userID'];
    final fullName = json['fullName'];
    final departmentName = json['departmentName'];
    final joinedAtValue = json['joinedAt'];
    final isProjectCreator = json['isProjectCreator'];
    if (userId is! num ||
        fullName is! String ||
        (departmentName != null && departmentName is! String) ||
        (joinedAtValue != null && joinedAtValue is! String) ||
        isProjectCreator is! bool) {
      throw const FormatException(
        'The server returned an invalid project team member.',
      );
    }
    final joinedAt = joinedAtValue == null
        ? null
        : DateTime.tryParse(joinedAtValue as String);
    if (joinedAtValue != null && joinedAt == null) {
      throw const FormatException(
        'The server returned an invalid team membership date.',
      );
    }
    return ProjectTeamMember(
      userId: userId.toInt(),
      fullName: fullName,
      departmentName: departmentName as String?,
      joinedAt: joinedAt,
      isProjectCreator: isProjectCreator,
    );
  }
}

class MyProjectTeam {
  const MyProjectTeam({
    required this.projectId,
    required this.title,
    required this.description,
    required this.creatorName,
    required this.status,
    required this.teamCapacity,
    required this.currentMemberCount,
    this.joinedAt,
  });

  final int projectId;
  final String title;
  final String description;
  final String creatorName;
  final String status;
  final int teamCapacity;
  final int currentMemberCount;
  final DateTime? joinedAt;

  factory MyProjectTeam.fromJson(Map<String, dynamic> json) {
    final projectId = json['projectID'];
    final title = json['projectTitle'];
    final description = json['projectDescription'];
    final creatorName = json['projectCreator'];
    final status = json['projectStatus'];
    final capacity = json['teamCapacity'];
    final memberCount = json['currentMemberCount'];
    final joinedAtValue = json['joinedAt'];
    if (projectId is! num ||
        title is! String ||
        description is! String ||
        creatorName is! String ||
        status is! String ||
        capacity is! num ||
        memberCount is! num ||
        (joinedAtValue != null && joinedAtValue is! String)) {
      throw const FormatException('The server returned an invalid project team.');
    }
    final joinedAt = joinedAtValue == null
        ? null
        : DateTime.tryParse(joinedAtValue as String);
    if (joinedAtValue != null && joinedAt == null) {
      throw const FormatException(
        'The server returned an invalid team membership date.',
      );
    }
    return MyProjectTeam(
      projectId: projectId.toInt(),
      title: title,
      description: description,
      creatorName: creatorName,
      status: status,
      teamCapacity: capacity.toInt(),
      currentMemberCount: memberCount.toInt(),
      joinedAt: joinedAt,
    );
  }
}
