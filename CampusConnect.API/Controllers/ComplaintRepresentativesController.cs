using System.Security.Claims;
using CampusConnect.API.DTOs.Complaints;
using CampusConnect.API.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CampusConnect.API.Controllers;

[ApiController]
[Route("api/complaints")]
[Authorize(Roles = "DepartmentRepresentative")]
public sealed class ComplaintRepresentativesController : ControllerBase
{
    private readonly ComplaintService _complaintService;

    public ComplaintRepresentativesController(ComplaintService complaintService)
    {
        _complaintService = complaintService;
    }

    [HttpGet("department")]
    [ProducesResponseType(typeof(IReadOnlyList<DepartmentComplaintDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<ActionResult<IReadOnlyList<DepartmentComplaintDto>>> GetDepartmentComplaints(
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _complaintService.GetDepartmentComplaintsAsync(userId, cancellationToken);
        var errorResult = ToErrorResult(result.Error);
        if (errorResult is not null)
        {
            return errorResult;
        }

        return result.Value is null ? Problem() : Ok(result.Value);
    }

    [HttpPatch("{id:long}/status")]
    [ProducesResponseType(typeof(ComplaintStatusUpdateDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<ComplaintStatusUpdateDto>> UpdateComplaintStatus(
        long id,
        UpdateComplaintStatusRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _complaintService.UpdateComplaintStatusAsync(
            id,
            userId,
            request,
            cancellationToken);
        var errorResult = ToErrorResult(result.Error);
        if (errorResult is not null)
        {
            return errorResult;
        }

        return result.Value is null ? Problem() : Ok(result.Value);
    }

    [HttpPost("{id:long}/responses")]
    [ProducesResponseType(typeof(OfficialComplaintResponseDto), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<OfficialComplaintResponseDto>> AddOfficialResponse(
        long id,
        CreateOfficialComplaintResponseRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _complaintService.CreateOfficialResponseAsync(
            id,
            userId,
            request,
            cancellationToken);
        var errorResult = ToErrorResult(result.Error);
        if (errorResult is not null)
        {
            return errorResult;
        }

        return result.Value is null
            ? Problem()
            : StatusCode(StatusCodes.Status201Created, result.Value);
    }

    private ActionResult? ToErrorResult(ComplaintWorkflowError? error)
    {
        return error switch
        {
            ComplaintWorkflowError.Forbidden => Forbid(),
            ComplaintWorkflowError.ComplaintNotFound => NotFound(),
            ComplaintWorkflowError.InvalidStatus => BadRequest(new ProblemDetails
            {
                Title = "Invalid complaint status",
                Detail = ComplaintService.GetInvalidStatusMessage()
            }),
            ComplaintWorkflowError.StatusUnchanged => BadRequest(new ProblemDetails
            {
                Title = "Status has not changed",
                Detail = "Choose a status different from the complaint's current status."
            }),
            ComplaintWorkflowError.InvalidResponse => BadRequest(new ProblemDetails
            {
                Title = "Invalid response",
                Detail = "ResponseText must contain non-whitespace text and be at most 2000 characters."
            }),
            _ => null
        };
    }

    private bool TryGetUserId(out long userId)
    {
        return long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out userId);
    }
}
