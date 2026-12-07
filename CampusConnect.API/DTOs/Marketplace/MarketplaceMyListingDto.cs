namespace CampusConnect.API.DTOs.Marketplace;

public sealed record MarketplaceMyListingDto(
    long ListingID,
    string Title,
    decimal Price,
    string ItemCondition,
    string CategoryName,
    string ListingStatus,
    DateTime CreatedAt,
    string? PrimaryImageUrl);
