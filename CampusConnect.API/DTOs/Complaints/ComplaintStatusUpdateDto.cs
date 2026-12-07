namespace CampusConnect.API.DTOs.Complaints;

public sealed record ComplaintStatusUpdateDto(
    long ComplaintID,
    string PreviousStatus,
    string Status,
    long? AssignedToUserID,
    DateTime UpdatedAt);
