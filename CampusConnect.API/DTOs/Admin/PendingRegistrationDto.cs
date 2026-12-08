namespace CampusConnect.API.DTOs.Admin;

public sealed record PendingRegistrationDto(
    long UserID,
    string FullName,
    string Email,
    string RegistrationNo,
    string UniversityCode,
    string? DepartmentName,
    DateTime CreatedAt);
