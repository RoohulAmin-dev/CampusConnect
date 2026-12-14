namespace CampusConnect.API.DTOs.Messages;

public sealed record MessageDto(
    long MessageID,
    long ConversationID,
    long SenderUserID,
    string Content,
    DateTime CreatedAt);
