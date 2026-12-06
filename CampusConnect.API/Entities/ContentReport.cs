using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class ContentReport
{
    public long ReportID { get; set; }

    public long PostID { get; set; }

    public long ReportedByUserID { get; set; }

    public string Reason { get; set; } = null!;

    public string ReportStatus { get; set; } = null!;

    public long? ReviewedByUserID { get; set; }

    public DateTime? ReviewedAt { get; set; }

    public DateTime CreatedAt { get; set; }

    public virtual Post Post { get; set; } = null!;

    public virtual User ReportedByUser { get; set; } = null!;

    public virtual User? ReviewedByUser { get; set; }
}
