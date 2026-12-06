using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class ProjectMember
{
    public long ProjectMemberID { get; set; }

    public long ProjectID { get; set; }

    public long UserID { get; set; }

    public DateTime JoinedAt { get; set; }

    public string MembershipRole { get; set; } = null!;

    public virtual Project Project { get; set; } = null!;

    public virtual User User { get; set; } = null!;
}
