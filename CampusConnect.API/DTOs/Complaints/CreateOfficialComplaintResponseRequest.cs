using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Complaints;

public sealed class CreateOfficialComplaintResponseRequest
{
    [Required]
    [StringLength(2000)]
    public string ResponseText { get; init; } = string.Empty;
}
