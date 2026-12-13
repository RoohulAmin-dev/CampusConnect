using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Users;

public sealed class UpdateUserProfileRequest
{
    [StringLength(1000)]
    public string? Bio { get; init; }

    [StringLength(120)]
    public string? DegreeProgram { get; init; }

    [Range(1, 12)]
    public byte? Semester { get; init; }

    [Range(2000, 2100)]
    public short? GraduationYear { get; init; }

    public IReadOnlyList<int>? SkillIDs { get; init; }
}
