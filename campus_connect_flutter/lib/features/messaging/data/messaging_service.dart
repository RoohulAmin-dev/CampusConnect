import '../../../core/network/api_client.dart';
import '../models/chat_message.dart';
import '../models/conversation.dart';

class MessagingService {
  const MessagingService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<ConversationSummary>> getConversations() async {
    final response = await _apiClient.getList(
      'api/messages/conversations',
      authenticated: true,
    );
    try {
      return response.map(ConversationSummary.fromJson).toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<ConversationDetails> startConversation(int otherUserId) async {
    final response = await _apiClient.post(
      'api/messages/conversations',
      body: {'otherUserID': otherUserId},
      authenticated: true,
    );
    try {
      return ConversationDetails.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<ConversationDetails> getConversation(
    int conversationId, {
    int skip = 0,
    int take = 50,
  }) async {
    final response = await _apiClient.get(
      'api/messages/conversations/$conversationId',
      queryParameters: {'skip': '$skip', 'take': '$take'},
      authenticated: true,
    );
    try {
      return ConversationDetails.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<ChatMessage> sendMessage(int conversationId, String content) async {
    final response = await _apiClient.post(
      'api/messages/conversations/$conversationId/messages',
      body: {'content': content},
      authenticated: true,
    );
    try {
      return ChatMessage.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<int> markConversationRead(int conversationId) async {
    final response = await _apiClient.put(
      'api/messages/conversations/$conversationId/read',
      authenticated: true,
    );
    final unreadCount = response['unreadCount'];
    if (unreadCount is! num) {
      throw const ApiException(
        message: 'The server returned an invalid unread count.',
      );
    }
    return unreadCount.toInt();
  }
}
