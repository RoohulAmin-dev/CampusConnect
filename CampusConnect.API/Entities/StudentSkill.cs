using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class StudentSkill
{
    public long StudentSkillID { get; set; }

    public long UserID { get; set; }

    public int SkillID { get; set; }

    public string ProficiencyLevel { get; set; } = null!;

    public DateTime CreatedAt { get; set; }

    public virtual Skill Skill { get; set; } = null!;

    public virtual User User { get; set; } = null!;
}
