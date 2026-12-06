using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class PostAttachment
{
    public long AttachmentID { get; set; }

    public long PostID { get; set; }

    public string FileUrl { get; set; } = null!;

    public string? FileType { get; set; }

    public DateTime CreatedAt { get; set; }

    public virtual Post Post { get; set; } = null!;
}
