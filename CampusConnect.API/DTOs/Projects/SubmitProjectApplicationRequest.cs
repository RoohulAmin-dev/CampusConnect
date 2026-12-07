using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Projects;

public sealed class SubmitProjectApplicationRequest
{
    [StringLength(1000)]
    public string? ApplicationMessage { get; init; }
}
