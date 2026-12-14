using System.Security.Claims;
using CampusConnect.API.DTOs.Community;
using CampusConnect.API.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CampusConnect.API.Controllers;

[ApiController]
[Route("api/community")]
[Authorize]
public sealed class CommunityController : ControllerBase
{
    private const int MaximumMultipartBodySize = UserService.MaximumImageSizeBytes + 64 * 1024;

    private readonly CommunityService _communityService;

    public CommunityController(CommunityService communityService)
    {
        _communityService = communityService;
    }

    [HttpPost("posts")]
    [Authorize(Roles = "Student")]
    [ProducesResponseType(typeof(CommunityPostResponse), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<ActionResult<CommunityPostResponse>> CreatePost(
        CreatePostRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var post = await _communityService.CreatePostAsync(
            userId,
            request.Content,
            request.Category,
            cancellationToken);

        if (post is null)
        {
            return Unauthorized();
        }

        return StatusCode(StatusCodes.Status201Created, post);
    }

    [HttpPost("posts/{postId:long}/image")]
    [Authorize(Roles = "Student")]
    [Consumes("multipart/form-data")]
    [RequestSizeLimit(MaximumMultipartBodySize)]
    [ProducesResponseType(typeof(CommunityPostResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status413PayloadTooLarge)]
    public async Task<ActionResult<CommunityPostResponse>> UploadPostImage(
        long postId,
        [FromForm] UploadCommunityPostImageRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        if (request.File is null || request.File.Length == 0)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Image file is required.",
                Detail = "Attach a JPEG, PNG, or WebP image file."
            });
        }

        var result = await _communityService.UploadPostImageAsync(
            userId,
            postId,
            request.File,
            cancellationToken);

        if (result.Error == CommunityPostImageUploadError.PostNotFound)
        {
            return NotFound(new ProblemDetails
            {
                Title = "Post not found.",
                Detail = "The requested post does not exist."
            });
        }

        if (result.Error == CommunityPostImageUploadError.FileTooLarge)
        {
            return StatusCode(
                StatusCodes.Status413PayloadTooLarge,
                new ProblemDetails
                {
                    Title = "Image file is too large.",
                    Detail = $"Image files must not exceed {UserService.MaximumImageSizeBytes / (1024 * 1024)} MB."
                });
        }

        if (result.Error == CommunityPostImageUploadError.InvalidImage)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Unsupported or invalid image.",
                Detail = "Upload a valid JPEG, PNG, or WebP image."
            });
        }

        if (result.Post is null)
        {
            return NotFound(new ProblemDetails
            {
                Title = "Post not found.",
                Detail = "The requested post does not exist."
            });
        }

        return Ok(result.Post);
    }

    [HttpGet("posts/{postId:long}/image")]
    [Produces("image/jpeg", "image/png", "image/webp")]
    [ProducesResponseType(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetPostImage(
        long postId,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var image = await _communityService.GetPostImageContentAsync(
            userId,
            postId,
            cancellationToken);

        if (image is null)
        {
            return NotFound();
        }

        return File(image.Content, image.ContentType);
    }

    [HttpGet("posts")]
    [ProducesResponseType(typeof(IReadOnlyList<CommunityPostResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<ActionResult<IReadOnlyList<CommunityPostResponse>>> GetPosts(
        [FromQuery] string? category,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        if (category is not null && !CommunityPostCategories.IsSupported(category))
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Unsupported community post category.",
                Detail = "Choose Announcements, StudyGroups, or CampusLife."
            });
        }

        var posts = await _communityService.GetPostsAsync(
            userId,
            category,
            cancellationToken);
        return Ok(posts);
    }

    [HttpPut("posts/{postId:long}/likes")]
    [Authorize(Roles = "Student")]
    [ProducesResponseType(typeof(CommunityPostEngagementResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public Task<ActionResult<CommunityPostEngagementResponse>> LikePost(
        long postId,
        CancellationToken cancellationToken) =>
        SetPostLike(postId, isLiked: true, cancellationToken);

    [HttpDelete("posts/{postId:long}/likes")]
    [Authorize(Roles = "Student")]
    [ProducesResponseType(typeof(CommunityPostEngagementResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public Task<ActionResult<CommunityPostEngagementResponse>> UnlikePost(
        long postId,
        CancellationToken cancellationToken) =>
        SetPostLike(postId, isLiked: false, cancellationToken);

    [HttpGet("posts/{postId:long}/comments")]
    [ProducesResponseType(typeof(IReadOnlyList<CommunityCommentResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<IReadOnlyList<CommunityCommentResponse>>> GetComments(
        long postId,
        CancellationToken cancellationToken,
        [FromQuery] int skip = 0,
        [FromQuery] int take = 50)
    {
        if (postId <= 0 || skip < 0 || take is < 1 or > 100)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid comment page.",
                Detail = "Post ID must be positive, skip cannot be negative, and take must be between 1 and 100."
            });
        }

        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var comments = await _communityService.GetCommentsAsync(
            userId,
            postId,
            skip,
            take,
            cancellationToken);
        return comments is null ? NotFound() : Ok(comments);
    }

    [HttpPost("posts/{postId:long}/comments")]
    [Authorize(Roles = "Student")]
    [ProducesResponseType(typeof(CommunityCommentResponse), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<CommunityCommentResponse>> CreateComment(
        long postId,
        CreateCommentRequest request,
        CancellationToken cancellationToken)
    {
        if (postId <= 0 || string.IsNullOrWhiteSpace(request.CommentText))
        {
            return BadRequest(new ProblemDetails
            {
                Title = "A non-empty comment is required."
            });
        }

        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var comment = await _communityService.CreateCommentAsync(
            userId,
            postId,
            request.CommentText,
            cancellationToken);
        if (comment is null)
        {
            return NotFound();
        }

        return StatusCode(
            StatusCodes.Status201Created,
            comment);
    }

    [HttpPost("posts/{postId:long}/reports")]
    [Authorize(Roles = "Student")]
    [ProducesResponseType(StatusCodes.Status202Accepted)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status409Conflict)]
    public async Task<IActionResult> ReportPost(
        long postId,
        CreatePostReportRequest request,
        CancellationToken cancellationToken)
    {
        if (postId <= 0 || string.IsNullOrWhiteSpace(request.Reason))
        {
            return BadRequest(new ProblemDetails
            {
                Title = "A reason is required to report a post."
            });
        }

        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var status = await _communityService.ReportPostAsync(
            userId,
            postId,
            request.Reason,
            cancellationToken);
        return status switch
        {
            CommunityPostReportStatus.PostNotFound => NotFound(),
            CommunityPostReportStatus.AlreadyReported => Conflict(new ProblemDetails
            {
                Title = "You have already reported this post."
            }),
            _ => Accepted(new { message = "Your report has been submitted for review." })
        };
    }

    private async Task<ActionResult<CommunityPostEngagementResponse>> SetPostLike(
        long postId,
        bool isLiked,
        CancellationToken cancellationToken)
    {
        if (postId <= 0)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid post ID."
            });
        }

        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var engagement = await _communityService.SetPostLikeAsync(
            userId,
            postId,
            isLiked,
            cancellationToken);
        return engagement is null ? NotFound() : Ok(engagement);
    }

    private bool TryGetUserId(out long userId)
    {
        return long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out userId);
    }
}