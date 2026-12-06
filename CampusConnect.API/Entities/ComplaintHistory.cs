using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class ComplaintHistory
{
    public long HistoryID { get; set; }

    public long ComplaintID { get; set; }

    public long ChangedByUserID { get; set; }

    public string? PreviousStatus { get; set; }

    public string NewStatus { get; set; } = null!;

    public string? Remarks { get; set; }

    public DateTime ChangedAt { get; set; }

    public virtual User ChangedByUser { get; set; } = null!;

    public virtual Complaint Complaint { get; set; } = null!;
}
