import '../../../core/network/api_client.dart';
import '../models/project.dart';
import '../models/project_application.dart';
import '../models/project_skill.dart';
import '../models/project_team.dart';

class ProjectMatesService {
  const ProjectMatesService({required this.apiClient});

  final ApiClient apiClient;

  Future<List<ProjectSkill>> getSkills() async {
    final response = await apiClient.getList(
      'api/projects/skills',
      authenticated: true,
    );
    try {
      return response.map(ProjectSkill.fromJson).toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<List<CampusProject>> getProjects({
    String? search,
    int? skillId,
  }) async {
    final queryParameters = <String, String>{};
    final searchTerm = search?.trim();
    if (searchTerm != null && searchTerm.isNotEmpty) {
      queryParameters['search'] = searchTerm;
    }
    if (skillId != null) {
      queryParameters['skillId'] = skillId.toString();
    }
    final path = Uri(
      path: 'api/projects',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    ).toString();
    final response = await apiClient.getList(path, authenticated: true);
    try {
      return response.map(CampusProject.fromJson).toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<CampusProject> getProject(int projectId) async {
    final response = await apiClient.get(
      'api/projects/$projectId',
      authenticated: true,
    );
    try {
      return CampusProject.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<CampusProject> createProject({
    required String title,
    required String description,
    required String projectType,
    required int teamCapacity,
    required List<int> requiredSkillIds,
  }) async {
    final response = await apiClient.post(
      'api/projects',
      body: {
        'title': title.trim(),
        'description': description.trim(),
        'projectType': projectType,
        'teamCapacity': teamCapacity,
        'requiredSkillIDs': requiredSkillIds,
      },
      authenticated: true,
    );
    try {
      return CampusProject.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<List<ProjectTeamMember>> getProjectMembers(int projectId) async {
    final response = await apiClient.getList(
      'api/projects/$projectId/members',
      authenticated: true,
    );
    try {
      return response
          .map(ProjectTeamMember.fromJson)
          .toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<ProjectApplication> submitApplication({
    required int projectId,
    required String? message,
  }) async {
    final normalizedMessage = message?.trim();
    final response = await apiClient.post(
      'api/projects/$projectId/applications',
      body: {
        'applicationMessage': normalizedMessage == null ||
                normalizedMessage.isEmpty
            ? null
            : normalizedMessage,
      },
      authenticated: true,
    );
    try {
      return ProjectApplication.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<List<ProjectApplication>> getMyApplications() async {
    final response = await apiClient.getList(
      'api/projects/my-applications',
      authenticated: true,
    );
    try {
      return response
          .map(ProjectApplication.fromJson)
          .toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<List<ProjectApplicant>> getProjectApplications(int projectId) async {
    final response = await apiClient.getList(
      'api/projects/$projectId/applications',
      authenticated: true,
    );
    try {
      return response
          .map(ProjectApplicant.fromJson)
          .toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<void> acceptApplication({
    required int projectId,
    required int applicationId,
  }) async {
    await apiClient.patch(
      'api/projects/$projectId/applications/$applicationId/accept',
      authenticated: true,
    );
  }

  Future<void> rejectApplication({
    required int projectId,
    required int applicationId,
  }) async {
    await apiClient.patch(
      'api/projects/$projectId/applications/$applicationId/reject',
      authenticated: true,
    );
  }

  Future<List<MyProjectTeam>> getMyTeams() async {
    final response = await apiClient.getList(
      'api/projects/my-teams',
      authenticated: true,
    );
    try {
      return response.map(MyProjectTeam.fromJson).toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }
}
