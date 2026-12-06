using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class AuditLog
{
    public long AuditLogID { get; set; }

    public long? UserID { get; set; }

    public string Action { get; set; } = null!;

    public string EntityName { get; set; } = null!;

    public long? EntityID { get; set; }

    public string? OldValues { get; set; }

    public string? NewValues { get; set; }

    public string? IPAddress { get; set; }

    public DateTime CreatedAt { get; set; }

    public virtual User? User { get; set; }
}
