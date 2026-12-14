namespace CampusConnect.API.DTOs.Marketplace;

public sealed record MarketplaceListingDto(
    long ListingID,
    int CategoryID,
    string Title,
    string? Description,
    decimal Price,
    string ItemCondition,
    string CategoryName,
    string SellerName,
    DateTime CreatedAt,
    DateTime? UpdatedAt,
    long SellerUserID = 0);
