using System.Security.Claims;
using CampusConnect.API.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CampusConnect.API.Controllers;

[ApiController]
[Route("api/complaints")]
[Authorize(Roles = "Student,DepartmentRepresentative")]
public sealed class ComplaintEvidenceController : ControllerBase
{
    private readonly ComplaintService _complaintService;

    public ComplaintEvidenceController(ComplaintService complaintService)
    {
        _complaintService = complaintService;
    }

    [HttpGet("{id:long}/evidence-images/{attachmentId:long}")]
    [Produces("image/jpeg", "image/png", "image/webp")]
    [ProducesResponseType(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetEvidenceImage(
        long id,
        long attachmentId,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var image = await _complaintService.GetEvidenceImageContentAsync(
            userId,
            id,
            attachmentId,
            cancellationToken);

        if (image is null)
        {
            return NotFound();
        }

        return File(image.Content, image.ContentType);
    }

    private bool TryGetUserId(out long userId)
    {
        return long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out userId);
    }
}
