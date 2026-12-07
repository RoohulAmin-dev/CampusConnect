namespace CampusConnect.API.DTOs.Projects;

public sealed record ProjectApplicantDto(
    long ApplicationID,
    string ApplicantName,
    string? DepartmentName,
    string? ApplicationMessage,
    string ApplicationStatus,
    DateTime AppliedAt);
