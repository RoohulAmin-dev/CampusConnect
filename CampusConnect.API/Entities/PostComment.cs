using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class PostComment
{
    public long CommentID { get; set; }

    public long PostID { get; set; }

    public long UserID { get; set; }

    public string CommentText { get; set; } = null!;

    public DateTime CreatedAt { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public bool IsDeleted { get; set; }

    public virtual Post Post { get; set; } = null!;

    public virtual User User { get; set; } = null!;
}
