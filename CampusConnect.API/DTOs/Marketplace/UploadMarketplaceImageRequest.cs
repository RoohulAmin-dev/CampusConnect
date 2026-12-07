using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Marketplace;

public sealed class UploadMarketplaceImageRequest
{
    [Required]
    public IFormFile? File { get; init; }
}
