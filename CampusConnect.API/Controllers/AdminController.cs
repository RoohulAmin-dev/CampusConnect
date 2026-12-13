using System.Security.Claims;
using CampusConnect.API.DTOs.Admin;
using CampusConnect.API.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CampusConnect.API.Controllers;

[ApiController]
[Route("api/admin")]
[Authorize(Roles = "Administrator")]
public sealed class AdminController : ControllerBase
{
    private readonly AdministratorApprovalService _approvalService;

    public AdminController(AdministratorApprovalService approvalService)
    {
        _approvalService = approvalService;
    }

    [HttpGet("students/eligible-for-representative")]
    [ProducesResponseType(typeof(IReadOnlyList<EligibleStudentForRepresentativeDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<ActionResult<IReadOnlyList<EligibleStudentForRepresentativeDto>>> GetEligibleStudentsForRepresentative(
        CancellationToken cancellationToken)
    {
        var result = await _approvalService.GetEligibleStudentsForRepresentativeAsync(cancellationToken);
        return Ok(result.Students);
    }

    [HttpGet("registrations/pending")]
    [ProducesResponseType(typeof(IReadOnlyList<PendingRegistrationDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<ActionResult<IReadOnlyList<PendingRegistrationDto>>> GetPendingRegistrations(
        CancellationToken cancellationToken)
    {
        var registrations = await _approvalService.GetPendingRegistrationsAsync(
            cancellationToken);
        return Ok(registrations);
    }

    [HttpPatch("registrations/{id:long}/approve")]
    [ProducesResponseType(typeof(RegistrationDecisionDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status409Conflict)]
    public Task<ActionResult<RegistrationDecisionDto>> Approve(
        long id,
        CancellationToken cancellationToken) =>
        Decide(id, approve: true, cancellationToken);

    [HttpPatch("registrations/{id:long}/reject")]
    [ProducesResponseType(typeof(RegistrationDecisionDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status409Conflict)]
    public Task<ActionResult<RegistrationDecisionDto>> Reject(
        long id,
        CancellationToken cancellationToken) =>
        Decide(id, approve: false, cancellationToken);

    [HttpPost("representatives")]
    [ProducesResponseType(typeof(AssignRepresentativeResponse), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status409Conflict)]
    public async Task<ActionResult<AssignRepresentativeResponse>> AssignRepresentative(
        AssignRepresentativeRequest request,
        CancellationToken cancellationToken)
    {
        if (!long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var administratorId))
        {
            return Unauthorized();
        }

        var result = await _approvalService.AssignRepresentativeAsync(
            request.UserID,
            request.DepartmentID,
            administratorId,
            HttpContext.Connection.RemoteIpAddress?.ToString(),
            cancellationToken);

        return result.Error switch
        {
            AssignRepresentativeError.UserNotFound => NotFound(new ProblemDetails
            {
                Title = "User not found."
            }),
            AssignRepresentativeError.DepartmentNotFound => NotFound(new ProblemDetails
            {
                Title = "Department not found."
            }),
            AssignRepresentativeError.DepartmentInactive => BadRequest(new ProblemDetails
            {
                Title = "Department is inactive."
            }),
            AssignRepresentativeError.UniversityMismatch => BadRequest(new ProblemDetails
            {
                Title = "Department does not belong to the user's university."
            }),
            AssignRepresentativeError.UserNotApproved => BadRequest(new ProblemDetails
            {
                Title = "User is not approved or active."
            }),
            AssignRepresentativeError.AlreadyRepresentative => Conflict(new ProblemDetails
            {
                Title = "User is already a department representative."
            }),
            AssignRepresentativeError.ConflictingRole => BadRequest(new ProblemDetails
            {
                Title = "User does not have the Student role or DepartmentRepresentative role is missing."
            }),
            _ => result.Response is null ? Problem() : StatusCode(StatusCodes.Status201Created, result.Response)
        };
    }

    private async Task<ActionResult<RegistrationDecisionDto>> Decide(
        long id,
        bool approve,
        CancellationToken cancellationToken)
    {
        if (id <= 0)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid registration ID."
            });
        }

        if (!long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var administratorId))
        {
            return Unauthorized();
        }

        var result = approve
            ? await _approvalService.ApproveAsync(
                id,
                administratorId,
                HttpContext.Connection.RemoteIpAddress?.ToString(),
                cancellationToken)
            : await _approvalService.RejectAsync(
                id,
                administratorId,
                HttpContext.Connection.RemoteIpAddress?.ToString(),
                cancellationToken);

        if (result.Error == RegistrationDecisionError.NotFound)
        {
            return NotFound(new ProblemDetails
            {
                Title = "Registration not found."
            });
        }

        if (result.Error == RegistrationDecisionError.NotPending)
        {
            return Conflict(new ProblemDetails
            {
                Title = "Registration is no longer pending.",
                Detail = "Only pending student registrations can be approved or rejected."
            });
        }

        return result.Decision is null ? Problem() : Ok(result.Decision);
    }
}
