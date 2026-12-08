using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Community;

public sealed class CreatePostReportRequest
{
    [Required]
    [StringLength(500)]
    public string Reason { get; init; } = string.Empty;
}
