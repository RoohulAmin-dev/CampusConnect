using System.Security.Claims;
using CampusConnect.API.DTOs.Users;
using CampusConnect.API.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CampusConnect.API.Controllers;

[ApiController]
[Route("api/users")]
[Authorize]
public sealed class UsersController : ControllerBase
{
    private const int MaximumMultipartBodySize = UserService.MaximumImageSizeBytes + 64 * 1024;

    private readonly UserService _userService;

    public UsersController(UserService userService)
    {
        _userService = userService;
    }

    [HttpGet("me")]
    [ProducesResponseType(typeof(UserProfileResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<UserProfileResponse>> GetCurrentUser(
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var user = await _userService.GetCurrentUserAsync(userId, cancellationToken);
        if (user is null)
        {
            return NotFound();
        }

        return Ok(user);
    }

    [HttpPut("me/profile")]
    [ProducesResponseType(typeof(PublicUserProfileResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<PublicUserProfileResponse>> UpdateProfile(
        UpdateUserProfileRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _userService.UpdateProfileAsync(userId, request, cancellationToken);

        if (result.Error == ProfileUpdateError.UserNotFound)
        {
            return NotFound();
        }

        if (result.Error == ProfileUpdateError.InvalidSkills)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid skills.",
                Detail = "One or more selected skills are unavailable."
            });
        }

        if (result.Profile is null)
        {
            return Problem();
        }

        return Ok(result.Profile);
    }

    [HttpPost("me/profile-image")]
    [Consumes("multipart/form-data")]
    [RequestSizeLimit(MaximumMultipartBodySize)]
    [RequestFormLimits(MultipartBodyLengthLimit = MaximumMultipartBodySize)]
    [ProducesResponseType(typeof(UserProfileResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status413PayloadTooLarge)]
    public async Task<ActionResult<UserProfileResponse>> UploadProfileImage(
        [FromForm] UploadProfileImageRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        if (request.File is null)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Image file is required."
            });
        }

        var result = await _userService.UploadProfileImageAsync(
            userId,
            request.File,
            cancellationToken);

        if (result.Error == ProfileImageUploadError.UserNotFound)
        {
            return NotFound();
        }

        if (result.Error == ProfileImageUploadError.FileTooLarge)
        {
            return StatusCode(StatusCodes.Status413PayloadTooLarge, new ProblemDetails
            {
                Title = "Image file is too large.",
                Detail = $"Image files must not exceed {UserService.MaximumImageSizeBytes / (1024 * 1024)} MB."
            });
        }

        if (result.Error == ProfileImageUploadError.InvalidImage)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Unsupported or invalid image.",
                Detail = "Upload a valid JPEG, PNG, or WebP image."
            });
        }

        if (result.Profile is null)
        {
            return Problem();
        }

        return Ok(result.Profile);
    }

    [HttpGet("{userId:long}/profile-image")]
    [ProducesResponseType(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [Produces("image/jpeg", "image/png", "image/webp")]
    public async Task<IActionResult> GetProfileImage(
        long userId,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var requesterUserId))
        {
            return Unauthorized();
        }

        var image = await _userService.GetProfileImageContentAsync(
            requesterUserId,
            userId,
            cancellationToken);

        if (image is null)
        {
            return NotFound();
        }

        return File(image.Content, image.ContentType);
    }

    [HttpGet("{userId:long}/public-profile")]
    [ProducesResponseType(typeof(PublicUserProfileResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<PublicUserProfileResponse>> GetPublicProfile(
        long userId,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var requesterUserId))
        {
            return Unauthorized();
        }

        var profile = await _userService.GetPublicProfileAsync(
            requesterUserId,
            userId,
            cancellationToken);

        if (profile is null)
        {
            return NotFound();
        }

        return Ok(profile);
    }

    private bool TryGetUserId(out long userId)
    {
        return long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out userId);
    }
}