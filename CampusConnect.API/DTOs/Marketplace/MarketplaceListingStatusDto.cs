namespace CampusConnect.API.DTOs.Marketplace;

public sealed record MarketplaceListingStatusDto(
    long ListingID,
    string ListingStatus,
    DateTime? UpdatedAt);
