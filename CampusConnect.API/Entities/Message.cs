using System;

namespace CampusConnect.API.Entities;

public partial class Message
{
    public long MessageID { get; set; }

    public long ConversationID { get; set; }

    public long SenderUserID { get; set; }

    public string Content { get; set; } = null!;

    public DateTime CreatedAt { get; set; }

    public virtual Conversation Conversation { get; set; } = null!;

    public virtual User SenderUser { get; set; } = null!;
}
