using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class UserRole
{
    public long UserRoleID { get; set; }

    public long UserID { get; set; }

    public int RoleID { get; set; }

    public DateTime AssignedAt { get; set; }

    public long? AssignedBy { get; set; }

    public virtual User? AssignedByNavigation { get; set; }

    public virtual Role Role { get; set; } = null!;

    public virtual User User { get; set; } = null!;
}
