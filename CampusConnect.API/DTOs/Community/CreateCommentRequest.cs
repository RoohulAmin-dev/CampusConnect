using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Community;

public sealed class CreateCommentRequest
{
    [Required]
    [StringLength(1000)]
    public string CommentText { get; init; } = string.Empty;
}
