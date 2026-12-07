namespace CampusConnect.API.DTOs.Projects;

public sealed record MyProjectTeamDto(
    long ProjectID,
    string ProjectTitle,
    string ProjectDescription,
    string ProjectCreator,
    string ProjectStatus,
    byte TeamCapacity,
    int CurrentMemberCount,
    DateTime? JoinedAt);
