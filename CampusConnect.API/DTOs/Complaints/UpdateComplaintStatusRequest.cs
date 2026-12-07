using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Complaints;

public sealed class UpdateComplaintStatusRequest
{
    [Required]
    [StringLength(20)]
    public string Status { get; init; } = string.Empty;

    [StringLength(1000)]
    public string? Remarks { get; init; }
}
