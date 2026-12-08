namespace CampusConnect.API.DTOs.Admin;

public sealed record RegistrationDecisionDto(
    long UserID,
    string AccountStatus,
    bool IsActive,
    DateTime UpdatedAt);
