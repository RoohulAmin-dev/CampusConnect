using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class MarketplaceListing
{
    public long ListingID { get; set; }

    public long SellerUserID { get; set; }

    public int CategoryID { get; set; }

    public string Title { get; set; } = null!;

    public string? Description { get; set; }

    public decimal Price { get; set; }

    public string ItemCondition { get; set; } = null!;

    public string ListingStatus { get; set; } = null!;

    public string? ContactPhone { get; set; }

    public DateTime CreatedAt { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public bool IsDeleted { get; set; }

    public virtual MarketplaceCategory Category { get; set; } = null!;

    public virtual ICollection<ListingImage> ListingImages { get; set; } = new List<ListingImage>();

    public virtual User SellerUser { get; set; } = null!;
}
