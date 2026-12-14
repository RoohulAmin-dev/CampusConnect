namespace CampusConnect.API.DTOs.Complaints;

public sealed record ComplaintDetailsDto(
    long ComplaintID,
    string Title,
    string Description,
    string Category,
    string Status,
    string Priority,
    string DepartmentName,
    DateTime CreatedAt,
    DateTime? UpdatedAt,
    IReadOnlyList<ComplaintStatusHistoryDto> StatusHistory,
    IReadOnlyList<OfficialComplaintResponseDto> OfficialResponses,
    IReadOnlyList<ComplaintAttachmentDto> Attachments);
