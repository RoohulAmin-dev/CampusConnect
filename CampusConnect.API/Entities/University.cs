using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class University
{
    public long UniversityID { get; set; }

    public string UniversityName { get; set; } = null!;

    public string UniversityCode { get; set; } = null!;

    public string? Address { get; set; }

    public string? City { get; set; }

    public bool IsActive { get; set; }

    public DateTime CreatedAt { get; set; }

    public virtual ICollection<Conversation> Conversations { get; set; } = new List<Conversation>();

    public virtual ICollection<Department> Departments { get; set; } = new List<Department>();

    public virtual ICollection<User> Users { get; set; } = new List<User>();
}
