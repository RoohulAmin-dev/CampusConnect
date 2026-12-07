using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Marketplace;

public sealed class CreateMarketplaceListingRequest
{
    [Range(1, int.MaxValue)]
    public int CategoryID { get; init; }

    [Required]
    [StringLength(150, MinimumLength = 1)]
    public string Title { get; init; } = string.Empty;

    [StringLength(2000)]
    public string? Description { get; init; }

    [Range(typeof(decimal), "0.01", "9999999999.99")]
    public decimal Price { get; init; }

    [Required]
    [StringLength(10)]
    public string ItemCondition { get; init; } = string.Empty;
}
