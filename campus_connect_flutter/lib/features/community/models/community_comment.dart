class CommunityComment {
  const CommunityComment({
    required this.id,
    required this.authorName,
    required this.commentText,
    required this.createdAt,
  });

  final int id;
  final String authorName;
  final String commentText;
  final DateTime createdAt;

  factory CommunityComment.fromJson(Map<String, dynamic> json) {
    final id = json['commentID'];
    final authorName = json['authorName'];
    final commentText = json['commentText'];
    final createdAtValue = json['createdAt'];
    if (id is! num ||
        authorName is! String ||
        commentText is! String ||
        createdAtValue is! String) {
      throw const FormatException(
        'The server returned an invalid community comment.',
      );
    }

    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'The server returned an invalid community comment date.',
      );
    }

    return CommunityComment(
      id: id.toInt(),
      authorName: authorName,
      commentText: commentText,
      createdAt: createdAt,
    );
  }
}
