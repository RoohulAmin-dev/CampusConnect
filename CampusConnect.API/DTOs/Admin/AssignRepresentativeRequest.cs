namespace CampusConnect.API.DTOs.Admin;

public sealed class AssignRepresentativeRequest
{
    public long UserID { get; init; }
    public long DepartmentID { get; init; }
}