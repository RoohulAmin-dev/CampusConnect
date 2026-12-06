using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class StudentProfile
{
    public long UserID { get; set; }

    public string? DegreeProgram { get; set; }

    public byte? Semester { get; set; }

    public string? Bio { get; set; }

    public short? GraduationYear { get; set; }

    public DateTime CreatedAt { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public virtual User User { get; set; } = null!;
}
