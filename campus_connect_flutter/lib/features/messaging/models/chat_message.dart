class ChatMessage {
  const ChatMessage({
    required this.messageId,
    required this.conversationId,
    required this.senderUserId,
    required this.content,
    required this.createdAt,
  });

  final int messageId;
  final int conversationId;
  final int senderUserId;
  final String content;
  final DateTime createdAt;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final messageId = json['messageID'];
    final conversationId = json['conversationID'];
    final senderUserId = json['senderUserID'];
    final content = json['content'];
    final createdAtValue = json['createdAt'];
    if (messageId is! num ||
        conversationId is! num ||
        senderUserId is! num ||
        content is! String ||
        createdAtValue is! String) {
      throw const FormatException('The server returned an invalid message.');
    }

    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'The server returned an invalid message date.',
      );
    }

    return ChatMessage(
      messageId: messageId.toInt(),
      conversationId: conversationId.toInt(),
      senderUserId: senderUserId.toInt(),
      content: content,
      createdAt: createdAt,
    );
  }
}
