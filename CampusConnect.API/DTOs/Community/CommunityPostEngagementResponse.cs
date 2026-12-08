namespace CampusConnect.API.DTOs.Community;

public sealed record CommunityPostEngagementResponse(
    long PostID,
    int LikeCount,
    int CommentCount,
    bool IsLikedByCurrentUser);
