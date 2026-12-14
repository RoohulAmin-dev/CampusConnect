using System.Security.Claims;
using CampusConnect.API.DTOs.Complaints;
using CampusConnect.API.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CampusConnect.API.Controllers;

[ApiController]
[Route("api/complaints")]
[Authorize(Roles = "Student")]
public sealed class ComplaintsController : ControllerBase
{
    private const int MaximumMultipartBodySize = UserService.MaximumImageSizeBytes + 64 * 1024;

    private readonly ComplaintService _complaintService;

    public ComplaintsController(ComplaintService complaintService)
    {
        _complaintService = complaintService;
    }

    [HttpPost]
    [ProducesResponseType(typeof(ComplaintResponseDto), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<ActionResult<ComplaintResponseDto>> SubmitComplaint(
        SubmitComplaintRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _complaintService.SubmitComplaintAsync(
            userId,
            request,
            cancellationToken);

        if (result.Error == ComplaintSubmissionError.StudentNotFound)
        {
            return Unauthorized();
        }

        if (result.Error == ComplaintSubmissionError.DepartmentUnavailable)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid department",
                Detail = "DepartmentID must identify an active department at your university."
            });
        }

        if (result.Error == ComplaintSubmissionError.InvalidCategory)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid category",
                Detail = ComplaintService.GetInvalidCategoryMessage()
            });
        }

        if (result.Complaint is null)
        {
            return Problem();
        }

        return StatusCode(StatusCodes.Status201Created, result.Complaint);
    }

    [HttpGet("my")]
    [ProducesResponseType(typeof(IReadOnlyList<ComplaintResponseDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<ActionResult<IReadOnlyList<ComplaintResponseDto>>> GetMyComplaints(
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var complaints = await _complaintService.GetMyComplaintsAsync(
            userId,
            cancellationToken);
        return Ok(complaints);
    }

    [HttpGet("{id:long}")]
    [ProducesResponseType(typeof(ComplaintDetailsDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<ComplaintDetailsDto>> GetComplaintDetails(
        long id,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var universityCode = User.FindFirstValue("university_code");
        if (string.IsNullOrWhiteSpace(universityCode))
        {
            return Unauthorized();
        }

        var complaint = await _complaintService.GetStudentComplaintDetailsAsync(
            id,
            userId,
            universityCode,
            cancellationToken);

        if (complaint is null)
        {
            return NotFound();
        }

        return Ok(complaint);
    }

    [HttpPost("{id:long}/evidence-image")]
    [Consumes("multipart/form-data")]
    [RequestSizeLimit(MaximumMultipartBodySize)]
    [RequestFormLimits(MultipartBodyLengthLimit = MaximumMultipartBodySize)]
    [ProducesResponseType(typeof(ComplaintAttachmentDto), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status413PayloadTooLarge)]
    public async Task<ActionResult<ComplaintAttachmentDto>> UploadEvidenceImage(
        long id,
        [FromForm] UploadComplaintEvidenceRequest request,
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
                Title = "Evidence image is required.",
                Detail = "Attach a JPEG, PNG, or WebP image file."
            });
        }

        var result = await _complaintService.UploadEvidenceImageAsync(
            userId,
            id,
            request.File,
            cancellationToken);

        if (result.Error == ComplaintEvidenceUploadError.ComplaintNotFound)
        {
            return NotFound(new ProblemDetails
            {
                Title = "Complaint not found.",
                Detail = "The requested complaint does not exist."
            });
        }

        if (result.Error == ComplaintEvidenceUploadError.FileTooLarge)
        {
            return StatusCode(StatusCodes.Status413PayloadTooLarge, new ProblemDetails
            {
                Title = "Evidence image is too large.",
                Detail = $"Evidence images must not exceed {UserService.MaximumImageSizeBytes / (1024 * 1024)} MB."
            });
        }

        if (result.Error == ComplaintEvidenceUploadError.InvalidImage)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Unsupported or invalid image.",
                Detail = "Upload a valid JPEG, PNG, or WebP image."
            });
        }

        if (result.Attachment is null)
        {
            return Problem();
        }

        return StatusCode(StatusCodes.Status201Created, result.Attachment);
    }

    private bool TryGetUserId(out long userId)
    {
        return long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out userId);
    }
}