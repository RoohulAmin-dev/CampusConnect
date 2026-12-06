using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class ListingImage
{
    public long ImageID { get; set; }

    public long ListingID { get; set; }

    public string ImageUrl { get; set; } = null!;

    public short DisplayOrder { get; set; }

    public DateTime CreatedAt { get; set; }

    public virtual MarketplaceListing Listing { get; set; } = null!;
}
