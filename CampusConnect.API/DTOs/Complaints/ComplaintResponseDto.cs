namespace CampusConnect.API.DTOs.Complaints;

public sealed record ComplaintResponseDto(
    long ComplaintID,
    long DepartmentID,
    string DepartmentName,
    string Title,
    string Description,
    string Category,
    string Priority,
    string Status,
    DateTime CreatedAt);
