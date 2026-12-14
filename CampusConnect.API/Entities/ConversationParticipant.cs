using System;

namespace CampusConnect.API.Entities;

public partial class ConversationParticipant
{
    public long ConversationParticipantID { get; set; }

    public long ConversationID { get; set; }

    public long UserID { get; set; }

    public long LastReadMessageID { get; set; }

    public DateTime CreatedAt { get; set; }

    public virtual Conversation Conversation { get; set; } = null!;

    public virtual User User { get; set; } = null!;
}
