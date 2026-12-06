using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class Skill
{
    public int SkillID { get; set; }

    public string SkillName { get; set; } = null!;

    public bool IsActive { get; set; }

    public virtual ICollection<ProjectRequiredSkill> ProjectRequiredSkills { get; set; } = new List<ProjectRequiredSkill>();

    public virtual ICollection<StudentSkill> StudentSkills { get; set; } = new List<StudentSkill>();
}
