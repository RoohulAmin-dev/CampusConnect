namespace CampusConnect.API.DTOs.Notifications;

public sealed record NotificationDto(
    long NotificationID,
    string Title,
    string Message,
    string NotificationType,
    long? ReferenceID,
    bool IsRead,
    DateTime CreatedAt);
