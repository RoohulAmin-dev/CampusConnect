namespace CampusConnect.API.DTOs.Messages;

public sealed record ConversationSummaryDto(
    long ConversationID,
    long OtherUserID,
    string OtherFullName,
    string? OtherProfileImageUrl,
    string? LastMessagePreview,
    DateTime LastActivityAt,
    int UnreadCount);
