class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.content,
    required this.authorName,
    required this.createdAt,
    this.title,
  });

  final int id;
  final String? title;
  final String content;
  final String authorName;
  final DateTime createdAt;

  factory CommunityPost.fromJson(Map<String, dynamic> json) {
    final id = json['postID'];
    final title = json['title'];
    final content = json['content'];
    final authorName = json['authorName'];
    final createdAtValue = json['createdAt'];
    if (id is! num ||
        (title != null && title is! String) ||
        content is! String ||
        authorName is! String ||
        createdAtValue is! String) {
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
    );
  }
}
