class CommunityPostCategory {
  const CommunityPostCategory._();

  static const announcements = 'Announcements';
  static const studyGroups = 'StudyGroups';
  static const campusLife = 'CampusLife';

  static const values = [announcements, studyGroups, campusLife];

  static String labelFor(String category) => switch (category) {
    'Announcements' => 'Announcements',
    'StudyGroups' => 'Study Groups',
    'CampusLife' => 'Campus Life',
    _ => category,
  };
}

class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.content,
    required this.authorName,
    required this.createdAt,
    this.title,
    this.category,
    this.likeCount = 0,
    this.commentCount = 0,
    this.isLikedByCurrentUser = false,
    this.authorUserId = 0,
    this.imageUrl,
  });

  final int id;
  final String? title;
  final String content;
  final String authorName;
  final DateTime createdAt;
  final String? category;
  final int likeCount;
  final int commentCount;
  final bool isLikedByCurrentUser;
  final int authorUserId;
  final String? imageUrl;

  CommunityPost copyWith({
    int? likeCount,
    int? commentCount,
    bool? isLikedByCurrentUser,
    String? imageUrl,
  }) {
    return CommunityPost(
      id: id,
      title: title,
      content: content,
      authorName: authorName,
      createdAt: createdAt,
      category: category,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      isLikedByCurrentUser: isLikedByCurrentUser ?? this.isLikedByCurrentUser,
      authorUserId: authorUserId,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  factory CommunityPost.fromJson(Map<String, dynamic> json) {
    final id = json['postID'];
    final title = json['title'];
    final content = json['content'];
    final authorName = json['authorName'];
    final createdAtValue = json['createdAt'];
    final category = json['category'];
    final likeCount = json['likeCount'] ?? 0;
    final commentCount = json['commentCount'] ?? 0;
    final isLikedByCurrentUser = json['isLikedByCurrentUser'] ?? false;
    final authorUserId = json['authorUserID'] ?? 0;
    final imageUrl = json['imageUrl'];
    if (id is! num ||
        (title != null && title is! String) ||
        content is! String ||
        authorName is! String ||
        createdAtValue is! String ||
        (category != null && category is! String) ||
        likeCount is! num ||
        commentCount is! num ||
        isLikedByCurrentUser is! bool ||
        authorUserId is! num ||
        (imageUrl != null && imageUrl is! String)) {
      throw const FormatException(
        'The server returned an invalid community post.',
      );
    }

    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'The server returned an invalid community post date.',
      );
    }

    return CommunityPost(
      id: id.toInt(),
      title: title as String?,
      content: content,
      authorName: authorName,
      createdAt: createdAt,
      category: category as String?,
      likeCount: likeCount.toInt(),
      commentCount: commentCount.toInt(),
      isLikedByCurrentUser: isLikedByCurrentUser,
      authorUserId: authorUserId.toInt(),
      imageUrl: imageUrl as String?,
    );
  }
}

class CommunityPostEngagement {
  const CommunityPostEngagement({
    required this.likeCount,
    required this.commentCount,
    required this.isLikedByCurrentUser,
  });

  final int likeCount;
  final int commentCount;
  final bool isLikedByCurrentUser;

  factory CommunityPostEngagement.fromJson(Map<String, dynamic> json) {
    final likeCount = json['likeCount'];
    final commentCount = json['commentCount'];
    final isLikedByCurrentUser = json['isLikedByCurrentUser'];
    if (likeCount is! num ||
        commentCount is! num ||
        isLikedByCurrentUser is! bool) {
      throw const FormatException(
        'The server returned invalid community post engagement.',
      );
    }

    return CommunityPostEngagement(
      likeCount: likeCount.toInt(),
      commentCount: commentCount.toInt(),
      isLikedByCurrentUser: isLikedByCurrentUser,
    );
  }
}
