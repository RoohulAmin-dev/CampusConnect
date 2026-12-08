namespace CampusConnect.API.DTOs.Community;

public sealed record CommunityCommentResponse(
    long CommentID,
    string AuthorName,
    string CommentText,
    DateTime CreatedAt,
    DateTime? UpdatedAt);
