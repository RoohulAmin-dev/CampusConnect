namespace CampusConnect.API.DTOs.Community;

public sealed record CommunityPostResponse(
    long PostID,
    string? Title,
    string Content,
    string AuthorName,
    DateTime CreatedAt);
