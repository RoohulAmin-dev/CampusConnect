namespace CampusConnect.API.DTOs.Projects;

public sealed record ProjectResponseDto(
    long ProjectID,
    string Title,
    string Description,
    string ProjectType,
    byte TeamCapacity,
    string ProjectStatus,
    string CreatorName,
    IReadOnlyList<ProjectSkillDto> RequiredSkills,
    DateTime CreatedAt,
    DateTime? UpdatedAt);
