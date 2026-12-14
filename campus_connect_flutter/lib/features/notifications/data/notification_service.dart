import '../../../core/network/api_client.dart';
import '../models/app_notification.dart';

class NotificationService {
  const NotificationService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<AppNotification>> getNotifications({
    int skip = 0,
    int take = 50,
  }) async {
    final response = await _apiClient.getList(
      'api/notifications',
      queryParameters: {'skip': '$skip', 'take': '$take'},
      authenticated: true,
    );
    try {
      return response.map(AppNotification.fromJson).toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<int> getUnreadCount() async {
    final response = await _apiClient.get(
      'api/notifications/unread-count',
      authenticated: true,
    );
    final count = response['count'];
    if (count is! num) {
      throw const ApiException(
        message: 'The server returned an invalid notification count.',
      );
    }
    return count.toInt();
  }

  Future<AppNotification> markAsRead(int notificationId) async {
    final response = await _apiClient.put(
      'api/notifications/$notificationId/read',
      authenticated: true,
    );
    try {
      return AppNotification.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<int> markAllAsRead() async {
    final response = await _apiClient.put(
      'api/notifications/read-all',
      authenticated: true,
    );
    final updatedCount = response['updatedCount'];
    if (updatedCount is! num) {
      throw const ApiException(
        message: 'The server returned an invalid notification count.',
      );
    }
    return updatedCount.toInt();
  }
}
