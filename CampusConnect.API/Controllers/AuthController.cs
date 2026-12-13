using CampusConnect.API.DTOs.Auth;
using CampusConnect.API.Services;
using Microsoft.AspNetCore.Mvc;

namespace CampusConnect.API.Controllers;

[ApiController]
[Route("api/auth")]
public sealed class AuthController : ControllerBase
{
    private const int MaximumMultipartBodySize = UserService.MaximumImageSizeBytes + 64 * 1024;

    private readonly AuthService _authService;

    public AuthController(AuthService authService)
    {
        _authService = authService;
    }

    [HttpPost("register")]
    [Consumes("multipart/form-data")]
    [RequestSizeLimit(MaximumMultipartBodySize)]
    [RequestFormLimits(MultipartBodyLengthLimit = MaximumMultipartBodySize)]
    [ProducesResponseType(typeof(RegistrationResponse), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status409Conflict)]
    [ProducesResponseType(StatusCodes.Status413PayloadTooLarge)]
    public async Task<IActionResult> Register(
        [FromForm] RegisterRequest request,
        CancellationToken cancellationToken)
    {
        var result = await _authService.RegisterAsync(request, cancellationToken);

        return result.Status switch
        {
            RegistrationStatus.Created => StatusCode(StatusCodes.Status201Created, result.Response),
            RegistrationStatus.UniversityUnavailable => NotFound(new
            {
                message = "The university code is invalid or the university is inactive."
            }),
            RegistrationStatus.DepartmentUnavailable => NotFound(new
            {
                message = "The selected department is invalid, inactive, or does not belong to the selected university."
            }),
            RegistrationStatus.InvalidRegistrationNumber => BadRequest(new
            {
                message = "Registration number must be in format XXX-NUN-XXXX (e.g., 242-NUN-0092)."
            }),
            RegistrationStatus.Duplicate => Conflict(new
            {
                message = "The email or registration number is already registered at this university."
            }),
            RegistrationStatus.InvalidProfileImage => BadRequest(new
            {
                message = "Profile picture must be a valid JPEG, PNG, or WebP image."
            }),
            RegistrationStatus.ProfileImageTooLarge => StatusCode(StatusCodes.Status413PayloadTooLarge, new
            {
                message = "Profile picture must be 5 MB or smaller."
            }),
            RegistrationStatus.StudentRoleUnavailable => Problem(
                title: "Student role is not configured.",
                statusCode: StatusCodes.Status500InternalServerError),
            _ => Problem(statusCode: StatusCodes.Status500InternalServerError)
        };
    }

    [HttpPost("login")]
    [ProducesResponseType(typeof(LoginResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> Login(
        LoginRequest request,
        CancellationToken cancellationToken)
    {
        var result = await _authService.LoginAsync(request, cancellationToken);
        if (result.Response is not null)
        {
            return Ok(result.Response);
        }

        return result.Failure switch
        {
            LoginFailure.PendingApproval => Unauthorized(new
            {
                message = "Your registration is awaiting administrator approval."
            }),
            LoginFailure.Rejected => Unauthorized(new
            {
                message = "Your registration was rejected. Please contact your university administrator."
            }),
            _ => Unauthorized(new
            {
                message = "Invalid university code, email, or password."
            })
        };
    }
}