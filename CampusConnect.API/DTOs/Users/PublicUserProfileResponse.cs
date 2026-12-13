namespace CampusConnect.API.DTOs.Users;

public sealed record PublicUserProfileResponse(
    long UserID,
    string FullName,
    string? ProfileImageUrl,
    string? DepartmentName,
    string UniversityName,
    string? DegreeProgram,
    byte? Semester,
    short? GraduationYear,
    string? Bio,
    IReadOnlyList<string> Skills);
