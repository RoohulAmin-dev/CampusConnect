using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Messages;

public sealed class StartConversationRequest
{
    [Range(1, long.MaxValue)]
    public long OtherUserID { get; init; }
}
