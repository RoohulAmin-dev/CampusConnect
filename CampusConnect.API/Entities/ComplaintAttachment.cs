using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class ComplaintAttachment
{
    public long AttachmentID { get; set; }

    public long ComplaintID { get; set; }

    public string FileUrl { get; set; } = null!;

    public string? FileType { get; set; }

    public DateTime CreatedAt { get; set; }

    public virtual Complaint Complaint { get; set; } = null!;
}
