namespace CampusConnect.API.DTOs.Users;

public sealed record UserProfileResponse(
    long UserID,
    string FullName,
    string Email,
    string RegistrationNo,
    string UniversityCode,
    long? DepartmentID,
    string? ProfileImageUrl,
    IReadOnlyList<string> Roles);
