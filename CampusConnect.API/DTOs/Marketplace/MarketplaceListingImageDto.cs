namespace CampusConnect.API.DTOs.Marketplace;

public sealed record MarketplaceListingImageDto(
    long ImageID,
    string ImageUrl,
    short DisplayOrder,
    DateTime CreatedAt);
