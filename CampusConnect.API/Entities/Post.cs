using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class Post
{
    public long PostID { get; set; }

    public long UserID { get; set; }

    public string PostType { get; set; } = null!;

    public string? Title { get; set; }

    public string Content { get; set; } = null!;

    public string? Category { get; set; }

    public string? ImageUrl { get; set; }

    public DateTime CreatedAt { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public bool IsDeleted { get; set; }

    public bool IsHidden { get; set; }

    public virtual ICollection<ContentReport> ContentReports { get; set; } = new List<ContentReport>();

    public virtual ICollection<PostAttachment> PostAttachments { get; set; } = new List<PostAttachment>();

    public virtual ICollection<PostComment> PostComments { get; set; } = new List<PostComment>();

    public virtual ICollection<PostLike> PostLikes { get; set; } = new List<PostLike>();

    public virtual User User { get; set; } = null!;
}
