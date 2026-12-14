using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class Conversation
{
    public long ConversationID { get; set; }

    public long Participant1UserID { get; set; }

    public long Participant2UserID { get; set; }

    public long UniversityID { get; set; }

    public DateTime CreatedAt { get; set; }

    public DateTime LastActivityAt { get; set; }

    public virtual User Participant1User { get; set; } = null!;

    public virtual User Participant2User { get; set; } = null!;

    public virtual University University { get; set; } = null!;

    public virtual ICollection<ConversationParticipant> Participants { get; set; } = new List<ConversationParticipant>();

    public virtual ICollection<Message> Messages { get; set; } = new List<Message>();
}
