import '../../../core/network/api_client.dart';
import '../models/community_post.dart';

class CommunityService {
  const CommunityService({required this.apiClient});

  final ApiClient apiClient;

  Future<List<CommunityPost>> getPosts() async {
    final response = await apiClient.getList(
      'api/community/posts',
      authenticated: true,
    );
    try {
      return response.map(CommunityPost.fromJson).toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<CommunityPost> createPost(String content) async {
    final response = await apiClient.post(
      'api/community/posts',
      body: {'content': content.trim()},
      authenticated: true,
    );
    try {
      return CommunityPost.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }
}
