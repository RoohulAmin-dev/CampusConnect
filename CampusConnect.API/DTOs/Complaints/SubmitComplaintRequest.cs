using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Complaints;

public sealed class SubmitComplaintRequest
{
    [Range(1, long.MaxValue)]
    public long DepartmentID { get; init; }

    [Required]
    [StringLength(200)]
    public string Title { get; init; } = string.Empty;

    [Required]
    [StringLength(3000)]
    public string Description { get; init; } = string.Empty;

    [Required]
    [StringLength(30)]
    public string Category { get; init; } = string.Empty;
}
