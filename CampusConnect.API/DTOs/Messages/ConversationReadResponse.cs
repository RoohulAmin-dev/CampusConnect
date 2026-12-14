namespace CampusConnect.API.DTOs.Messages;

public sealed record ConversationReadResponse(
    long ConversationID,
    int UnreadCount);
