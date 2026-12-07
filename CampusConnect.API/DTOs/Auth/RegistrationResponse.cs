namespace CampusConnect.API.DTOs.Auth;

public sealed record RegistrationResponse(
    long UserID,
    string UniversityCode,
    string RegistrationNo,
    string Email,
    string AccountStatus,
    string Message);
