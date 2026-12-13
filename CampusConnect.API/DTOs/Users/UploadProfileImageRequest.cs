using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Users;

public sealed class UploadProfileImageRequest
{
    [Required]
    public IFormFile? File { get; init; }
}
