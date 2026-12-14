import 'dart:typed_data';

import '../../../core/network/api_client.dart';
import '../models/community_comment.dart';
import '../models/community_post.dart';

class CommunityService {
  const CommunityService({required this.apiClient});

  final ApiClient apiClient;

  Future<List<CommunityPost>> getPosts({String? category}) async {
    final path = category == null
        ? 'api/community/posts'
        : 'api/community/posts?category=${Uri.encodeQueryComponent(category)}';
    final response = await apiClient.getList(path, authenticated: true);
    try {
      return response.map(CommunityPost.fromJson).toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<CommunityPost> createPost(
    String content, {
    String category = CommunityPostCategory.campusLife,
  }) async {
    final response = await apiClient.post(
      'api/community/posts',
      body: {'content': content.trim(), 'category': category},
      authenticated: true,
    );
    try {
      return CommunityPost.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<CommunityPost> uploadPostImage(
    int postId, {
    required Uint8List bytes,
    required String fileName,
  }) async {
    final response = await apiClient.postMultipart(
      'api/community/posts/$postId/image',
      fieldName: 'File',
      bytes: bytes,
      fileName: fileName,
      authenticated: true,
    );
    try {
      return CommunityPost.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<Uint8List> getPostImageBytes(String imageUrl) {
    final uri = Uri.tryParse(imageUrl);
    if (uri == null ||
        uri.hasScheme ||
        uri.hasAuthority ||
        !uri.path.startsWith('/api/community/')) {
      throw const ApiException(
        message: 'The server returned an invalid community post image URL.',
      );
    }
    return apiClient.getBytes(imageUrl, authenticated: true);
  }

  Future<CommunityPostEngagement> setLiked(
    int postId, {
    required bool isLiked,
  }) async {
    final path = 'api/community/posts/$postId/likes';
    final response = isLiked
        ? await apiClient.put(path, authenticated: true)
        : await apiClient.delete(path, authenticated: true);
    try {
      return CommunityPostEngagement.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<List<CommunityComment>> getComments(
    int postId, {
    int skip = 0,
    int take = 50,
  }) async {
    final response = await apiClient.getList(
      'api/community/posts/$postId/comments?skip=$skip&take=$take',
      authenticated: true,
    );
    try {
      return response.map(CommunityComment.fromJson).toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<CommunityComment> createComment(int postId, String commentText) async {
    final response = await apiClient.post(
      'api/community/posts/$postId/comments',
      body: {'commentText': commentText.trim()},
      authenticated: true,
    );
    try {
      return CommunityComment.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<void> reportPost(int postId, String reason) async {
    await apiClient.post(
      'api/community/posts/$postId/reports',
      body: {'reason': reason.trim()},
      authenticated: true,
    );
  }
}
