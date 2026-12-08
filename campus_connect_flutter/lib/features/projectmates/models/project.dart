import 'project_skill.dart';

class CampusProject {
  const CampusProject({
    required this.id,
    required this.title,
    required this.description,
    required this.projectType,
    required this.teamCapacity,
    required this.status,
    required this.creatorName,
    required this.requiredSkills,
    required this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String title;
  final String description;
  final String projectType;
  final int teamCapacity;
  final String status;
  final String creatorName;
  final List<ProjectSkill> requiredSkills;
  final DateTime createdAt;
  final DateTime? updatedAt;

  factory CampusProject.fromJson(Map<String, dynamic> json) {
    final id = json['projectID'];
    final title = json['title'];
    final description = json['description'];
    final projectType = json['projectType'];
    final teamCapacity = json['teamCapacity'];
    final status = json['projectStatus'];
    final creatorName = json['creatorName'];
    final skills = json['requiredSkills'];
    final createdAtValue = json['createdAt'];
    final updatedAtValue = json['updatedAt'];
    if (id is! num ||
        title is! String ||
        description is! String ||
        projectType is! String ||
        teamCapacity is! num ||
        status is! String ||
        creatorName is! String ||
        skills is! List ||
        skills.any((skill) => skill is! Map<String, dynamic>) ||
        createdAtValue is! String ||
        (updatedAtValue != null && updatedAtValue is! String)) {
      throw const FormatException('The server returned an invalid project.');
    }

    final createdAt = DateTime.tryParse(createdAtValue);
    final updatedAt = updatedAtValue == null
        ? null
        : DateTime.tryParse(updatedAtValue as String);
    if (createdAt == null || (updatedAtValue != null && updatedAt == null)) {
      throw const FormatException('The server returned an invalid project date.');
    }

    return CampusProject(
      id: id.toInt(),
      title: title,
      description: description,
      projectType: projectType,
      teamCapacity: teamCapacity.toInt(),
      status: status,
      creatorName: creatorName,
      requiredSkills: skills
          .cast<Map<String, dynamic>>()
          .map(ProjectSkill.fromJson)
          .toList(growable: false),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
