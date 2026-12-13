import '../../../core/network/api_client.dart';
import '../../projectmates/models/project_skill.dart';
import '../models/public_user_profile.dart';

class UserProfileService {
  const UserProfileService(this._apiClient);

  final ApiClient _apiClient;

  Future<PublicUserProfile> getPublicProfile(int userId) async {
    final response = await _apiClient.get(
      'api/users/$userId/public-profile',
      authenticated: true,
    );
    try {
      return PublicUserProfile.fromJson(response);
    } on FormatException {
      throw const ApiException(
        message: 'The server returned an invalid user profile.',
      );
    }
  }

  Future<PublicUserProfile> updateMyProfile({
    String? bio,
    String? degreeProgram,
    int? semester,
    int? graduationYear,
    List<int>? skillIds,
  }) async {
    final response = await _apiClient.put(
      'api/users/me/profile',
      body: {
        'bio': bio,
        'degreeProgram': degreeProgram,
        'semester': semester,
        'graduationYear': graduationYear,
        'skillIDs': skillIds,
      },
      authenticated: true,
    );
    try {
      return PublicUserProfile.fromJson(response);
    } on FormatException {
      throw const ApiException(
        message: 'The server returned an invalid user profile.',
      );
    }
  }

  Future<List<ProjectSkill>> getSkillCatalog() async {
    final response = await _apiClient.getList(
      'api/projects/skills',
      authenticated: true,
    );
    try {
      return response.map(ProjectSkill.fromJson).toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }
}
