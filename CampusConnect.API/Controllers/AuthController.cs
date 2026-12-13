using CampusConnect.API.DTOs.Auth;
using CampusConnect.API.Services;
using Microsoft.AspNetCore.Mvc;

namespace CampusConnect.API.Controllers;

[ApiController]
[Route("api/auth")]
public sealed class AuthController : ControllerBase
{
    private readonly AuthService _authService;

    public AuthController(AuthService authService)
    {
        _authService = authService;
    }

    [HttpPost("register")]
    [ProducesResponseType(typeof(RegistrationResponse), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status409Conflict)]
    public async Task<IActionResult> Register(
        RegisterRequest request,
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
                message = "Registration number must be in format XXXX-NUN-XXXX (e.g., 242-NUN-0092)."
            }),
            RegistrationStatus.Duplicate => Conflict(new
            {
                message = "The email or registration number is already registered at this university."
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