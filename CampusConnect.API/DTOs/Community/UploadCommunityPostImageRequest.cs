using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Community;

public sealed class UploadCommunityPostImageRequest
{
    [Required]
    public IFormFile? File { get; init; }
}
