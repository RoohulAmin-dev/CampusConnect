namespace CampusConnect.API.DTOs.Projects;

public sealed record ProjectTeamMemberDto(
    long UserID,
    string FullName,
    string? DepartmentName,
    DateTime? JoinedAt,
    bool IsProjectCreator);
