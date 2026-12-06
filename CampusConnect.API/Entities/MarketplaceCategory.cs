using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class MarketplaceCategory
{
    public int CategoryID { get; set; }

    public string CategoryName { get; set; } = null!;

    public bool IsActive { get; set; }

    public virtual ICollection<MarketplaceListing> MarketplaceListings { get; set; } = new List<MarketplaceListing>();
}
