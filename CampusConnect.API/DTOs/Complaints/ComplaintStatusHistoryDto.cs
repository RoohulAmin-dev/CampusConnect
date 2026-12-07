namespace CampusConnect.API.DTOs.Complaints;

public sealed record ComplaintStatusHistoryDto(
    long HistoryID,
    string? PreviousStatus,
    string Status,
    string? Remarks,
    DateTime ChangedAt,
    string ChangedByName);
