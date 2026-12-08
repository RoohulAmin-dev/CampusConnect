using System.Data;
using CampusConnect.API.Data;
using CampusConnect.API.DTOs.Community;
using CampusConnect.API.Entities;
using Microsoft.EntityFrameworkCore;

namespace CampusConnect.API.Services;

public enum CommunityPostReportStatus
{
    PostNotFound,
    AlreadyReported,
    Reported
}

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
        string category,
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
            Category = category,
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
            post.CreatedAt,
            post.Category);
    }

    public async Task<IReadOnlyList<CommunityPostResponse>> GetPostsAsync(
        long userId,
        string? category,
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

        var posts = _dbContext.Posts
            .AsNoTracking()
            .Where(post =>
                post.User.UniversityID == universityId.Value
                && post.PostType == "Community"
                && !post.IsDeleted
                && !post.IsHidden);
        if (category is not null)
        {
            posts = posts.Where(post => post.Category == category);
        }

        return await posts
            .OrderByDescending(post => post.CreatedAt)
            .ThenByDescending(post => post.PostID)
            .Select(post => new CommunityPostResponse(
                post.PostID,
                post.Title,
                post.Content,
                post.User.FullName,
                post.CreatedAt,
                post.Category,
                post.PostLikes.Count,
                post.PostComments.Count(comment => !comment.IsDeleted),
                post.PostLikes.Any(like => like.UserID == userId)))
            .ToListAsync(cancellationToken);
    }

    public async Task<CommunityPostEngagementResponse?> SetPostLikeAsync(
        long userId,
        long postId,
        bool isLiked,
        CancellationToken cancellationToken)
    {
        await using var transaction = await _dbContext.Database.BeginTransactionAsync(
            IsolationLevel.Serializable,
            cancellationToken);

        if (!await IsPostVisibleAsync(userId, postId, cancellationToken))
        {
            return null;
        }

        var existingLike = await _dbContext.PostLikes
            .SingleOrDefaultAsync(
                like => like.PostID == postId && like.UserID == userId,
                cancellationToken);
        if (isLiked && existingLike is null)
        {
            _dbContext.PostLikes.Add(new PostLike
            {
                PostID = postId,
                UserID = userId
            });
            await _dbContext.SaveChangesAsync(cancellationToken);
        }
        else if (!isLiked && existingLike is not null)
        {
            _dbContext.PostLikes.Remove(existingLike);
            await _dbContext.SaveChangesAsync(cancellationToken);
        }

        var likeCount = await _dbContext.PostLikes
            .CountAsync(like => like.PostID == postId, cancellationToken);
        var commentCount = await _dbContext.PostComments
            .CountAsync(
                comment => comment.PostID == postId && !comment.IsDeleted,
                cancellationToken);
        await transaction.CommitAsync(cancellationToken);

        return new CommunityPostEngagementResponse(
            postId,
            likeCount,
            commentCount,
            isLiked);
    }

    public async Task<IReadOnlyList<CommunityCommentResponse>?> GetCommentsAsync(
        long userId,
        long postId,
        int skip,
        int take,
        CancellationToken cancellationToken)
    {
        if (!await IsPostVisibleAsync(userId, postId, cancellationToken))
        {
            return null;
        }

        return await _dbContext.PostComments
            .AsNoTracking()
            .Where(comment => comment.PostID == postId && !comment.IsDeleted)
            .OrderBy(comment => comment.CreatedAt)
            .ThenBy(comment => comment.CommentID)
            .Skip(skip)
            .Take(take)
            .Select(comment => new CommunityCommentResponse(
                comment.CommentID,
                comment.User.FullName,
                comment.CommentText,
                comment.CreatedAt,
                comment.UpdatedAt))
            .ToListAsync(cancellationToken);
    }

    public async Task<CommunityCommentResponse?> CreateCommentAsync(
        long userId,
        long postId,
        string commentText,
        CancellationToken cancellationToken)
    {
        if (!await IsPostVisibleAsync(userId, postId, cancellationToken))
        {
            return null;
        }

        var authorName = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == userId)
            .Select(user => user.FullName)
            .SingleOrDefaultAsync(cancellationToken);
        if (authorName is null)
        {
            return null;
        }

        var comment = new PostComment
        {
            PostID = postId,
            UserID = userId,
            CommentText = commentText.Trim(),
            IsDeleted = false
        };
        _dbContext.PostComments.Add(comment);
        await _dbContext.SaveChangesAsync(cancellationToken);

        return new CommunityCommentResponse(
            comment.CommentID,
            authorName,
            comment.CommentText,
            comment.CreatedAt,
            comment.UpdatedAt);
    }

    public async Task<CommunityPostReportStatus> ReportPostAsync(
        long userId,
        long postId,
        string reason,
        CancellationToken cancellationToken)
    {
        await using var transaction = await _dbContext.Database.BeginTransactionAsync(
            IsolationLevel.Serializable,
            cancellationToken);

        if (!await IsPostVisibleAsync(userId, postId, cancellationToken))
        {
            return CommunityPostReportStatus.PostNotFound;
        }

        var existingReport = await _dbContext.ContentReports
            .AnyAsync(
                report => report.PostID == postId
                    && report.ReportedByUserID == userId,
                cancellationToken);
        if (existingReport)
        {
            return CommunityPostReportStatus.AlreadyReported;
        }

        _dbContext.ContentReports.Add(new ContentReport
        {
            PostID = postId,
            ReportedByUserID = userId,
            Reason = reason.Trim(),
            ReportStatus = "Pending"
        });
        await _dbContext.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return CommunityPostReportStatus.Reported;
    }

    private async Task<bool> IsPostVisibleAsync(
        long userId,
        long postId,
        CancellationToken cancellationToken)
    {
        var universityId = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == userId)
            .Select(user => (long?)user.UniversityID)
            .SingleOrDefaultAsync(cancellationToken);
        if (universityId is null)
        {
            return false;
        }

        return await _dbContext.Posts
            .AsNoTracking()
            .AnyAsync(
                post => post.PostID == postId
                    && post.PostType == "Community"
                    && !post.IsDeleted
                    && !post.IsHidden
                    && post.User.UniversityID == universityId.Value,
                cancellationToken);
    }
}