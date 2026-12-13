namespace CampusConnect.API.DTOs.Admin;

public sealed record AssignRepresentativeResponse(
    long UserID,
    string RoleName,
    long DepartmentID,
    string DepartmentName,
    DateTime UpdatedAt);