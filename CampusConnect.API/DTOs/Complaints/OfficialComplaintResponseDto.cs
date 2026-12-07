namespace CampusConnect.API.DTOs.Complaints;

public sealed record OfficialComplaintResponseDto(
    long ResponseID,
    long ComplaintID,
    string ResponseText,
    string RepresentativeName,
    DateTime CreatedAt);
