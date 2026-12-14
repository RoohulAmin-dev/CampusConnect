class AppNotification {
  const AppNotification({
    required this.notificationId,
    required this.title,
    required this.message,
    required this.notificationType,
    required this.isRead,
    required this.createdAt,
    this.referenceId,
  });

  final int notificationId;
  final String title;
  final String message;
  final String notificationType;
  final int? referenceId;
  final bool isRead;
  final DateTime createdAt;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      notificationId: notificationId,
      title: title,
      message: message,
      notificationType: notificationType,
      referenceId: referenceId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final notificationId = json['notificationID'];
    final title = json['title'];
    final message = json['message'];
    final notificationType = json['notificationType'];
    final referenceId = json['referenceID'];
    final isRead = json['isRead'];
    final createdAtValue = json['createdAt'];
    if (notificationId is! num ||
        title is! String ||
        message is! String ||
        notificationType is! String ||
        (referenceId != null && referenceId is! num) ||
        isRead is! bool ||
        createdAtValue is! String) {
      throw const FormatException(
        'The server returned an invalid notification.',
      );
    }

    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'The server returned an invalid notification date.',
      );
    }

    return AppNotification(
      notificationId: notificationId.toInt(),
      title: title,
      message: message,
      notificationType: notificationType,
      referenceId: (referenceId as num?)?.toInt(),
      isRead: isRead,
      createdAt: createdAt,
    );
  }
}
