using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Complaints;

public sealed class UploadComplaintEvidenceRequest
{
    [Required]
    public IFormFile? File { get; init; }
}
