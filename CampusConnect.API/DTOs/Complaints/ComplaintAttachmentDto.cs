namespace CampusConnect.API.DTOs.Complaints;

public sealed record ComplaintAttachmentDto(
    long AttachmentID,
    string ImageUrl,
    string? FileType,
    DateTime CreatedAt);
