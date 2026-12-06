using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class ProjectApplication
{
    public long ApplicationID { get; set; }

    public long ProjectID { get; set; }

    public long ApplicantUserID { get; set; }

    public string? ApplicationMessage { get; set; }

    public string ApplicationStatus { get; set; } = null!;

    public DateTime AppliedAt { get; set; }

    public DateTime? ReviewedAt { get; set; }

    public long? ReviewedByUserID { get; set; }

    public virtual User ApplicantUser { get; set; } = null!;

    public virtual Project Project { get; set; } = null!;

    public virtual User? ReviewedByUser { get; set; }
}
