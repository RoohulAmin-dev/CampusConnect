import 'chat_message.dart';

class ConversationSummary {
  const ConversationSummary({
    required this.conversationId,
    required this.otherUserId,
    required this.otherFullName,
    required this.lastActivityAt,
    required this.unreadCount,
    this.otherProfileImageUrl,
    this.lastMessagePreview,
  });

  final int conversationId;
  final int otherUserId;
  final String otherFullName;
  final String? otherProfileImageUrl;
  final String? lastMessagePreview;
  final DateTime lastActivityAt;
  final int unreadCount;

  factory ConversationSummary.fromJson(Map<String, dynamic> json) {
    final conversationId = json['conversationID'];
    final otherUserId = json['otherUserID'];
    final otherFullName = json['otherFullName'];
    final otherProfileImageUrl = json['otherProfileImageUrl'];
    final lastMessagePreview = json['lastMessagePreview'];
    final lastActivityAtValue = json['lastActivityAt'];
    final unreadCount = json['unreadCount'];
    if (conversationId is! num ||
        otherUserId is! num ||
        otherFullName is! String ||
        (otherProfileImageUrl != null && otherProfileImageUrl is! String) ||
        (lastMessagePreview != null && lastMessagePreview is! String) ||
        lastActivityAtValue is! String ||
        unreadCount is! num) {
      throw const FormatException(
        'The server returned an invalid conversation.',
      );
    }

    final lastActivityAt = DateTime.tryParse(lastActivityAtValue);
    if (lastActivityAt == null) {
      throw const FormatException(
        'The server returned an invalid conversation date.',
      );
    }

    return ConversationSummary(
      conversationId: conversationId.toInt(),
      otherUserId: otherUserId.toInt(),
      otherFullName: otherFullName,
      otherProfileImageUrl: otherProfileImageUrl as String?,
      lastMessagePreview: lastMessagePreview as String?,
      lastActivityAt: lastActivityAt,
      unreadCount: unreadCount.toInt(),
    );
  }
}

class ConversationDetails {
  const ConversationDetails({
    required this.conversationId,
    required this.otherUserId,
    required this.otherFullName,
    required this.lastActivityAt,
    required this.unreadCount,
    required this.messages,
    this.otherProfileImageUrl,
  });

  final int conversationId;
  final int otherUserId;
  final String otherFullName;
  final String? otherProfileImageUrl;
  final DateTime lastActivityAt;
  final int unreadCount;
  final List<ChatMessage> messages;

  factory ConversationDetails.fromJson(Map<String, dynamic> json) {
    final conversationId = json['conversationID'];
    final otherUserId = json['otherUserID'];
    final otherFullName = json['otherFullName'];
    final otherProfileImageUrl = json['otherProfileImageUrl'];
    final lastActivityAtValue = json['lastActivityAt'];
    final unreadCount = json['unreadCount'];
    final messagesValue = json['messages'];
    if (conversationId is! num ||
        otherUserId is! num ||
        otherFullName is! String ||
        (otherProfileImageUrl != null && otherProfileImageUrl is! String) ||
        lastActivityAtValue is! String ||
        unreadCount is! num ||
        messagesValue is! List) {
      throw const FormatException(
        'The server returned an invalid conversation.',
      );
    }

    final lastActivityAt = DateTime.tryParse(lastActivityAtValue);
    if (lastActivityAt == null) {
      throw const FormatException(
        'The server returned an invalid conversation date.',
      );
    }

    return ConversationDetails(
      conversationId: conversationId.toInt(),
      otherUserId: otherUserId.toInt(),
      otherFullName: otherFullName,
      otherProfileImageUrl: otherProfileImageUrl as String?,
      lastActivityAt: lastActivityAt,
      unreadCount: unreadCount.toInt(),
      messages: messagesValue
          .map((value) => ChatMessage.fromJson(value as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}
