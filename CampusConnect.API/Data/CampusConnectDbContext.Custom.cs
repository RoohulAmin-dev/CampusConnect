using CampusConnect.API.Entities;
using Microsoft.EntityFrameworkCore;

namespace CampusConnect.API.Data;

public partial class CampusConnectDbContext
{
    partial void OnModelCreatingPartial(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Post>()
            .Property(post => post.Category)
            .HasMaxLength(20);

        // The database keeps its composite constraint; EF maps this navigation by UserID so DepartmentID stays nullable.
        modelBuilder.Entity<Complaint>()
            .HasOne(complaint => complaint.UserNavigation)
            .WithMany(user => user.ComplaintUserNavigations)
            .HasForeignKey(complaint => complaint.AssignedToUserID)
            .HasPrincipalKey(user => user.UserID)
            .OnDelete(DeleteBehavior.ClientSetNull)
            .HasConstraintName(null);

        var userEntity = modelBuilder.Entity<User>().Metadata;
        var userIdProperty = userEntity.FindProperty(nameof(User.UserID))!;
        var departmentIdProperty = userEntity.FindProperty(nameof(User.DepartmentID))!;
        var nullableAlternateKey = userEntity.FindKey(new[] { userIdProperty, departmentIdProperty });

        if (nullableAlternateKey is not null && nullableAlternateKey != userEntity.FindPrimaryKey())
        {
            userEntity.RemoveKey(nullableAlternateKey);
        }

        modelBuilder.Entity<User>()
            .Property(user => user.DepartmentID)
            .IsRequired(false);

        modelBuilder.Entity<User>()
            .HasOne(user => user.Department)
            .WithMany(department => department.Users)
            .HasForeignKey(user => new { user.DepartmentID, user.UniversityID })
            .IsRequired(false)
            .OnDelete(DeleteBehavior.ClientSetNull)
            .HasConstraintName("FK_Users_Department_University");
    }
}
