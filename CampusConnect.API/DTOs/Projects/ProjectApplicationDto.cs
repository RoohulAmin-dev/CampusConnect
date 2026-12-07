namespace CampusConnect.API.DTOs.Projects;

public sealed record ProjectApplicationDto(
    long ApplicationID,
    long ProjectID,
    string ProjectTitle,
    string ProjectCreatorName,
    string? ApplicationMessage,
    string ApplicationStatus,
    DateTime AppliedAt);
