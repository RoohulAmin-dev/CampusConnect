using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class Project
{
    public long ProjectID { get; set; }

    public long OwnerUserID { get; set; }

    public string Title { get; set; } = null!;

    public string Description { get; set; } = null!;

    public string ProjectType { get; set; } = null!;

    public byte TeamCapacity { get; set; }

    public string ProjectStatus { get; set; } = null!;

    public DateTime CreatedAt { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public virtual User OwnerUser { get; set; } = null!;

    public virtual ICollection<ProjectApplication> ProjectApplications { get; set; } = new List<ProjectApplication>();

    public virtual ICollection<ProjectMember> ProjectMembers { get; set; } = new List<ProjectMember>();

    public virtual ICollection<ProjectRequiredSkill> ProjectRequiredSkills { get; set; } = new List<ProjectRequiredSkill>();
}
