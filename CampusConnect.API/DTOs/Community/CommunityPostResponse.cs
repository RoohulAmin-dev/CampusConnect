namespace CampusConnect.API.DTOs.Community;

public sealed record CommunityPostResponse(
    long PostID,
    string? Title,
    string Content,
    string AuthorName,
    DateTime CreatedAt,
    string? Category = null,
    int LikeCount = 0,
    int CommentCount = 0,
    bool IsLikedByCurrentUser = false,
    long AuthorUserID = 0,
    string? ImageUrl = null);
