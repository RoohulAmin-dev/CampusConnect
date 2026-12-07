using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Community;

public sealed class CreatePostRequest
{
    [Required]
    [StringLength(3000)]
    public string Content { get; init; } = string.Empty;
}
