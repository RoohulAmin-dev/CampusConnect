using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class ProjectRequiredSkill
{
    public long ProjectRequiredSkillID { get; set; }

    public long ProjectID { get; set; }

    public int SkillID { get; set; }

    public virtual Project Project { get; set; } = null!;

    public virtual Skill Skill { get; set; } = null!;
}
