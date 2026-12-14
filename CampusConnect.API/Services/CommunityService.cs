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

public enum CommunityPostImageUploadError
{
    PostNotFound,
    FileTooLarge,
    InvalidImage
}

public sealed record CommunityPostImageUploadResult(
    CommunityPostResponse? Post,
    CommunityPostImageUploadError? Error);

public sealed record CommunityPostImageContent(
    byte[] Content,
    string ContentType);

public sealed class CommunityService
{
    private const string ImageStorageKeyPrefix = "community-images/";

    private readonly CampusConnectDbContext _dbContext;
    private readonly UserService _userService;
    private readonly ILogger<CommunityService> _logger;
    private readonly string _imageStoragePath;

    public CommunityService(
        CampusConnectDbContext dbContext,
        UserService userService,
        IWebHostEnvironment hostEnvironment,
        ILogger<CommunityService> logger)
    {
        _dbContext = dbContext;
        _userService = userService;
        _logger = logger;
        _imageStoragePath = Path.GetFullPath(Path.Combine(
            hostEnvironment.ContentRootPath,
            "App_Data",
            "CommunityImages"));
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
            post.Category,
            AuthorUserID: userId);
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

        var storedResponses = await posts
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
                post.PostLikes.Any(like => like.UserID == userId),
                post.UserID,
                post.ImageUrl))
            .ToListAsync(cancellationToken);

        return storedResponses
            .Select(response => response with
            {
                ImageUrl = response.ImageUrl is null
                    ? null
                    : BuildPostImageUrl(response.PostID)
            })
            .ToList();
    }

    public async Task<CommunityPostImageUploadResult> UploadPostImageAsync(
        long userId,
        long postId,
        IFormFile file,
        CancellationToken cancellationToken)
    {
        var post = await _dbContext.Posts
            .FirstOrDefaultAsync(
                candidate => candidate.PostID == postId
                    && candidate.UserID == userId
                    && candidate.PostType == "Community"
                    && !candidate.IsDeleted
                    && !candidate.IsHidden,
                cancellationToken);

        if (post is null)
        {
            return new(null, CommunityPostImageUploadError.PostNotFound);
        }

        var validationError = await _userService.ValidateProfileImageAsync(
            file,
            cancellationToken);

        if (validationError == ProfileImageUploadError.FileTooLarge)
        {
            return new(null, CommunityPostImageUploadError.FileTooLarge);
        }

        if (validationError is not null)
        {
            return new(null, CommunityPostImageUploadError.InvalidImage);
        }

        await using var input = file.OpenReadStream();
        using var buffer = new MemoryStream(
            (int)Math.Min(file.Length, UserService.MaximumImageSizeBytes));
        await input.CopyToAsync(buffer, cancellationToken);
        var imageBytes = buffer.ToArray();

        var extension = DetectImageExtension(imageBytes);
        if (extension is null)
        {
            return new(null, CommunityPostImageUploadError.InvalidImage);
        }

        var fileName = $"{Guid.NewGuid():N}.{extension}";
        var filePath = Path.Combine(_imageStoragePath, fileName);
        var storageKey = ImageStorageKeyPrefix + fileName;
        Directory.CreateDirectory(_imageStoragePath);

        var previousStorageKey = post.ImageUrl;
        var fileCreated = false;
        var imageSaved = false;
        try
        {
            await using (var output = new FileStream(
                filePath,
                FileMode.CreateNew,
                FileAccess.Write,
                FileShare.None,
                81920,
                FileOptions.Asynchronous | FileOptions.SequentialScan))
            {
                fileCreated = true;
                await output.WriteAsync(imageBytes.AsMemory(), cancellationToken);
            }

            post.ImageUrl = storageKey;
            await _dbContext.SaveChangesAsync(cancellationToken);
            imageSaved = true;
        }
        finally
        {
            if (fileCreated && !imageSaved)
            {
                TryDeleteImageFile(filePath);
            }
        }

        if (previousStorageKey is not null
            && previousStorageKey != storageKey
            && TryResolveImagePath(previousStorageKey, out var previousPath, out _))
        {
            TryDeleteImageFile(previousPath);
        }

        var authorName = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == userId)
            .Select(user => user.FullName)
            .SingleOrDefaultAsync(cancellationToken) ?? string.Empty;

        var likeCount = await _dbContext.PostLikes
            .CountAsync(like => like.PostID == postId, cancellationToken);
        var commentCount = await _dbContext.PostComments
            .CountAsync(
                comment => comment.PostID == postId && !comment.IsDeleted,
                cancellationToken);
        var isLikedByCurrentUser = await _dbContext.PostLikes
            .AnyAsync(
                like => like.PostID == postId && like.UserID == userId,
                cancellationToken);

        return new(
            new CommunityPostResponse(
                post.PostID,
                post.Title,
                post.Content,
                authorName,
                post.CreatedAt,
                post.Category,
                likeCount,
                commentCount,
                isLikedByCurrentUser,
                post.UserID,
                BuildPostImageUrl(post.PostID)),
            null);
    }

    public async Task<CommunityPostImageContent?> GetPostImageContentAsync(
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
            return null;
        }

        var storageKey = await _dbContext.Posts
            .AsNoTracking()
            .Where(post => post.PostID == postId
                && post.PostType == "Community"
                && !post.IsDeleted
                && !post.IsHidden
                && post.User.UniversityID == universityId.Value
                && post.ImageUrl != null
                && post.ImageUrl.StartsWith(ImageStorageKeyPrefix))
            .Select(post => post.ImageUrl)
            .SingleOrDefaultAsync(cancellationToken);

        if (storageKey is null)
        {
            return null;
        }

        if (!TryResolveImagePath(storageKey, out var filePath, out var contentType))
        {
            _logger.LogWarning(
                "Community post image for post {PostID} has an unsupported storage key.",
                postId);
            return null;
        }

        var content = await File.ReadAllBytesAsync(filePath, cancellationToken);
        return new CommunityPostImageContent(content, contentType);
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

    private static string BuildPostImageUrl(long postId)
    {
        return $"/api/community/posts/{postId}/image";
    }

    private static string? DetectImageExtension(ReadOnlySpan<byte> content)
    {
        ReadOnlySpan<byte> pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
        if (content.Length >= pngSignature.Length
            && content[..pngSignature.Length].SequenceEqual(pngSignature))
        {
            return "png";
        }

        if (content.Length >= 3
            && content[0] == 0xFF
            && content[1] == 0xD8
            && content[2] == 0xFF)
        {
            return "jpg";
        }

        if (content.Length >= 12
            && content[..4].SequenceEqual("RIFF"u8)
            && content.Slice(8, 4).SequenceEqual("WEBP"u8))
        {
            return "webp";
        }

        return null;
    }

    private bool TryResolveImagePath(
        string storageKey,
        out string filePath,
        out string contentType)
    {
        filePath = string.Empty;
        contentType = string.Empty;

        if (!storageKey.StartsWith(ImageStorageKeyPrefix, StringComparison.Ordinal))
        {
            return false;
        }

        var fileName = storageKey[ImageStorageKeyPrefix.Length..];
        if (fileName.Contains('/') || fileName.Contains('\\'))
        {
            return false;
        }

        var extension = Path.GetExtension(fileName);
        var contentTypeForExtension = extension switch
        {
            ".jpg" => "image/jpeg",
            ".png" => "image/png",
            ".webp" => "image/webp",
            _ => null
        };

        if (contentTypeForExtension is null
            || !Guid.TryParseExact(Path.GetFileNameWithoutExtension(fileName), "N", out _))
        {
            return false;
        }

        var rootPath = Path.GetFullPath(_imageStoragePath);
        var candidatePath = Path.GetFullPath(Path.Combine(rootPath, fileName));
        var rootPrefix = rootPath.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar)
            + Path.DirectorySeparatorChar;
        var comparison = OperatingSystem.IsWindows()
            ? StringComparison.OrdinalIgnoreCase
            : StringComparison.Ordinal;

        if (!candidatePath.StartsWith(rootPrefix, comparison))
        {
            return false;
        }

        filePath = candidatePath;
        contentType = contentTypeForExtension;
        return true;
    }

    private void TryDeleteImageFile(string filePath)
    {
        try
        {
            File.Delete(filePath);
        }
        catch (IOException exception)
        {
            _logger.LogError(exception, "Failed to clean up an unreferenced community post image file.");
        }
        catch (UnauthorizedAccessException exception)
        {
            _logger.LogError(exception, "Failed to clean up an unreferenced community post image file.");
        }
    }
}