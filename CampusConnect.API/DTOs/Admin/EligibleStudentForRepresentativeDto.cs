namespace CampusConnect.API.DTOs.Admin;

public sealed record EligibleStudentForRepresentativeDto(
    long UserID,
    string FullName,
    string Email,
    long? DepartmentID,
    string? DepartmentName);