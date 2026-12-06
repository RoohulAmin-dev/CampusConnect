using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class PostLike
{
    public long PostLikeID { get; set; }

    public long PostID { get; set; }

    public long UserID { get; set; }

    public DateTime CreatedAt { get; set; }

    public virtual Post Post { get; set; } = null!;

    public virtual User User { get; set; } = null!;
}
