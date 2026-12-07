using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Marketplace;

public sealed class UpdateMarketplaceListingStatusRequest
{
    [Required]
    [StringLength(10)]
    public string ListingStatus { get; init; } = string.Empty;
}
