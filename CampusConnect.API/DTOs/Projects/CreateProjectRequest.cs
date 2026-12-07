using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Projects;

public sealed class CreateProjectRequest
{
    [Required]
    [StringLength(180, MinimumLength = 1)]
    public string Title { get; init; } = string.Empty;

    [Required]
    [StringLength(3000, MinimumLength = 1)]
    public string Description { get; init; } = string.Empty;

    [Required]
    [StringLength(15, MinimumLength = 1)]
    public string ProjectType { get; init; } = string.Empty;

    [Range(1, 30)]
    public int TeamCapacity { get; init; }

    public List<int> RequiredSkillIDs { get; init; } = [];
}
