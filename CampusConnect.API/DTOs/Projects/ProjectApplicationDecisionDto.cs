namespace CampusConnect.API.DTOs.Projects;

public sealed record ProjectApplicationDecisionDto(
    long ApplicationID,
    long ProjectID,
    string ProjectTitle,
    string ApplicantName,
    string? ApplicationMessage,
    string ApplicationStatus,
    DateTime AppliedAt,
    ProjectTeamMemberDto? Membership);
