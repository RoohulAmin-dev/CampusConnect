using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Messages;

public sealed class SendMessageRequest
{
    [Required]
    [StringLength(2000, MinimumLength = 1)]
    public string Content { get; init; } = null!;
}
