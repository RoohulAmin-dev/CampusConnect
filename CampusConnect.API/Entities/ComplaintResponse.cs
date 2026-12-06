using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class ComplaintResponse
{
    public long ResponseID { get; set; }

    public long ComplaintID { get; set; }

    public long UserID { get; set; }

    public string ResponseText { get; set; } = null!;

    public DateTime CreatedAt { get; set; }

    public virtual Complaint Complaint { get; set; } = null!;

    public virtual User User { get; set; } = null!;
}
