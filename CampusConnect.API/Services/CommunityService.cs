using CampusConnect.API.Data;
using CampusConnect.API.DTOs.Community;
using CampusConnect.API.Entities;
using Microsoft.EntityFrameworkCore;

namespace CampusConnect.API.Services;

public sealed class CommunityService
{
    private readonly CampusConnectDbContext _dbContext;

    public CommunityService(CampusConnectDbContext dbContext)
    {
        _dbContext = dbContext;
    }

    public async Task<CommunityPostResponse?> CreatePostAsync(
        long userId,
        string content,
        CancellationToken cancellationToken)
    {
        var authorName = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == userId)
            .Select(user => user.FullName)
            .SingleOrDefaultAsync(cancellationToken);

        if (authorName is null)
        {
            return null;
        }

        var post = new Post
        {
            UserID = userId,
            PostType = "Community",
            Content = content.Trim(),
            IsDeleted = false,
            IsHidden = false
        };

        _dbContext.Posts.Add(post);
        await _dbContext.SaveChangesAsync(cancellationToken);

        return new CommunityPostResponse(
            post.PostID,
            post.Title,
            post.Content,
            authorName,
            post.CreatedAt);
    }

    public async Task<IReadOnlyList<CommunityPostResponse>> GetPostsAsync(
        long userId,
        CancellationToken cancellationToken)
    {
        var universityId = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == userId)
            .Select(user => (long?)user.UniversityID)
            .SingleOrDefaultAsync(cancellationToken);

        if (universityId is null)
        {
            return Array.Empty<CommunityPostResponse>();
        }

        return await _dbContext.Posts
            .AsNoTracking()
            .Where(post =>
                post.User.UniversityID == universityId.Value
                && post.PostType == "Community"
                && !post.IsDeleted
                && !post.IsHidden)
            .OrderByDescending(post => post.CreatedAt)
            .ThenByDescending(post => post.PostID)
            .Select(post => new CommunityPostResponse(
                post.PostID,
                post.Title,
                post.Content,
                post.User.FullName,
                post.CreatedAt))
            .ToListAsync(cancellationToken);
    }
}