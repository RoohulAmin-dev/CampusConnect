namespace CampusConnect.API.DTOs.Departments;

public sealed record DepartmentDto(
    long DepartmentID,
    string DepartmentName,
    string DepartmentCode);
