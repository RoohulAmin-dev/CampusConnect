using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class Department
{
    public long DepartmentID { get; set; }

    public long UniversityID { get; set; }

    public string DepartmentName { get; set; } = null!;

    public string DepartmentCode { get; set; } = null!;

    public bool IsActive { get; set; }

    public DateTime CreatedAt { get; set; }

    public virtual ICollection<Complaint> Complaints { get; set; } = new List<Complaint>();

    public virtual University University { get; set; } = null!;

    public virtual ICollection<User> Users { get; set; } = new List<User>();
}
