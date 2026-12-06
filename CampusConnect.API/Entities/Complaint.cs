using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class Complaint
{
    public long ComplaintID { get; set; }

    public long UserID { get; set; }

    public long DepartmentID { get; set; }

    public long? AssignedToUserID { get; set; }

    public string Title { get; set; } = null!;

    public string Description { get; set; } = null!;

    public string Category { get; set; } = null!;

    public string Priority { get; set; } = null!;

    public string Status { get; set; } = null!;

    public DateTime CreatedAt { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public DateTime? ResolvedAt { get; set; }

    public DateTime? ClosedAt { get; set; }

    public virtual ICollection<ComplaintAttachment> ComplaintAttachments { get; set; } = new List<ComplaintAttachment>();

    public virtual ICollection<ComplaintHistory> ComplaintHistories { get; set; } = new List<ComplaintHistory>();

    public virtual ICollection<ComplaintResponse> ComplaintResponses { get; set; } = new List<ComplaintResponse>();

    public virtual Department Department { get; set; } = null!;

    public virtual User User { get; set; } = null!;

    public virtual User? UserNavigation { get; set; }
}
