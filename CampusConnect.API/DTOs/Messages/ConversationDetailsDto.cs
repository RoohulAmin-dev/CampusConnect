namespace CampusConnect.API.DTOs.Messages;

public sealed record ConversationDetailsDto(
    long ConversationID,
    long OtherUserID,
    string OtherFullName,
    string? OtherProfileImageUrl,
    DateTime LastActivityAt,
    int UnreadCount,
    IReadOnlyList<MessageDto> Messages);
