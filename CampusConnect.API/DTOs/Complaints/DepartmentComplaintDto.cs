namespace CampusConnect.API.DTOs.Complaints;

public sealed record DepartmentComplaintDto(
    long ComplaintID,
    string StudentName,
    string Title,
    string Description,
    string Category,
    string Priority,
    string Status,
    DateTime CreatedAt,
    IReadOnlyList<ComplaintAttachmentDto> Attachments);
