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
            cancellationToken);

        if (post is null)
        {
            return Unauthorized();
        }

        return StatusCode(StatusCodes.Status201Created, post);
    }

    [HttpGet("posts")]
    [ProducesResponseType(typeof(IReadOnlyList<CommunityPostResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<ActionResult<IReadOnlyList<CommunityPostResponse>>> GetPosts(
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var posts = await _communityService.GetPostsAsync(userId, cancellationToken);
        return Ok(posts);
    }

    private bool TryGetUserId(out long userId)
    {
        return long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out userId);
    }
}