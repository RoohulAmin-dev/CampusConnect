using System;
using System.Collections.Generic;
using CampusConnect.API.Entities;
using Microsoft.EntityFrameworkCore;

namespace CampusConnect.API.Data;

public partial class CampusConnectDbContext : DbContext
{
    public CampusConnectDbContext(DbContextOptions<CampusConnectDbContext> options)
        : base(options)
    {
    }

    public virtual DbSet<AuditLog> AuditLogs { get; set; }

    public virtual DbSet<Complaint> Complaints { get; set; }

    public virtual DbSet<ComplaintAttachment> ComplaintAttachments { get; set; }

    public virtual DbSet<ComplaintHistory> ComplaintHistories { get; set; }

    public virtual DbSet<ComplaintResponse> ComplaintResponses { get; set; }

    public virtual DbSet<ContentReport> ContentReports { get; set; }

    public virtual DbSet<ConversationParticipant> ConversationParticipants { get; set; }

    public virtual DbSet<Conversation> Conversations { get; set; }

    public virtual DbSet<Department> Departments { get; set; }

    public virtual DbSet<ListingImage> ListingImages { get; set; }

    public virtual DbSet<MarketplaceCategory> MarketplaceCategories { get; set; }

    public virtual DbSet<MarketplaceListing> MarketplaceListings { get; set; }

    public virtual DbSet<Message> Messages { get; set; }

    public virtual DbSet<Notification> Notifications { get; set; }

    public virtual DbSet<Post> Posts { get; set; }

    public virtual DbSet<PostAttachment> PostAttachments { get; set; }

    public virtual DbSet<PostComment> PostComments { get; set; }

    public virtual DbSet<PostLike> PostLikes { get; set; }

    public virtual DbSet<Project> Projects { get; set; }

    public virtual DbSet<ProjectApplication> ProjectApplications { get; set; }

    public virtual DbSet<ProjectMember> ProjectMembers { get; set; }

    public virtual DbSet<ProjectRequiredSkill> ProjectRequiredSkills { get; set; }

    public virtual DbSet<Role> Roles { get; set; }

    public virtual DbSet<Skill> Skills { get; set; }

    public virtual DbSet<StudentProfile> StudentProfiles { get; set; }

    public virtual DbSet<StudentSkill> StudentSkills { get; set; }

    public virtual DbSet<University> Universities { get; set; }

    public virtual DbSet<User> Users { get; set; }

    public virtual DbSet<UserRole> UserRoles { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<AuditLog>(entity =>
        {
            entity.HasIndex(e => new { e.EntityName, e.EntityID, e.CreatedAt }, "IX_AuditLogs_Entity").IsDescending(false, false, true);

            entity.Property(e => e.Action).HasMaxLength(100);
            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_AuditLogs_CreatedAt");
            entity.Property(e => e.EntityName).HasMaxLength(100);
            entity.Property(e => e.IPAddress).HasMaxLength(45);

            entity.HasOne(d => d.User).WithMany(p => p.AuditLogs)
                .HasForeignKey(d => d.UserID)
                .HasConstraintName("FK_AuditLogs_Users");
        });

        modelBuilder.Entity<Complaint>(entity =>
        {
            entity.HasIndex(e => new { e.DepartmentID, e.Status, e.CreatedAt }, "IX_Complaints_Department_Status").IsDescending(false, false, true);

            entity.HasIndex(e => new { e.UserID, e.CreatedAt }, "IX_Complaints_User_CreatedAt").IsDescending(false, true);

            entity.Property(e => e.Category).HasMaxLength(30);
            entity.Property(e => e.ClosedAt).HasPrecision(0);
            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_Complaints_CreatedAt");
            entity.Property(e => e.Description).HasMaxLength(3000);
            entity.Property(e => e.Priority)
                .HasMaxLength(10)
                .HasDefaultValue("Normal", "DF_Complaints_Priority");
            entity.Property(e => e.ResolvedAt).HasPrecision(0);
            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .HasDefaultValue("Submitted", "DF_Complaints_Status");
            entity.Property(e => e.Title).HasMaxLength(200);
            entity.Property(e => e.UpdatedAt).HasPrecision(0);

            entity.HasOne(d => d.Department).WithMany(p => p.Complaints)
                .HasForeignKey(d => d.DepartmentID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Complaints_Departments");

            entity.HasOne(d => d.User).WithMany(p => p.ComplaintUsers)
                .HasForeignKey(d => d.UserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Complaints_Users");

            entity.HasOne(d => d.UserNavigation).WithMany(p => p.ComplaintUserNavigations)
                .HasPrincipalKey(p => new { p.UserID, p.DepartmentID })
                .HasForeignKey(d => new { d.AssignedToUserID, d.DepartmentID })
                .HasConstraintName("FK_Complaints_Assignee_Department");
        });

        modelBuilder.Entity<ComplaintAttachment>(entity =>
        {
            entity.HasKey(e => e.AttachmentID);

            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_ComplaintAttachments_CreatedAt");
            entity.Property(e => e.FileType).HasMaxLength(50);
            entity.Property(e => e.FileUrl).HasMaxLength(1000);

            entity.HasOne(d => d.Complaint).WithMany(p => p.ComplaintAttachments)
                .HasForeignKey(d => d.ComplaintID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ComplaintAttachments_Complaints");
        });

        modelBuilder.Entity<ComplaintHistory>(entity =>
        {
            entity.HasKey(e => e.HistoryID);

            entity.ToTable("ComplaintHistory");

            entity.HasIndex(e => new { e.ComplaintID, e.ChangedAt }, "IX_ComplaintHistory_Complaint_ChangedAt");

            entity.Property(e => e.ChangedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_ComplaintHistory_ChangedAt");
            entity.Property(e => e.NewStatus).HasMaxLength(20);
            entity.Property(e => e.PreviousStatus).HasMaxLength(20);
            entity.Property(e => e.Remarks).HasMaxLength(1000);

            entity.HasOne(d => d.ChangedByUser).WithMany(p => p.ComplaintHistories)
                .HasForeignKey(d => d.ChangedByUserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ComplaintHistory_Users");

            entity.HasOne(d => d.Complaint).WithMany(p => p.ComplaintHistories)
                .HasForeignKey(d => d.ComplaintID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ComplaintHistory_Complaints");
        });

        modelBuilder.Entity<ComplaintResponse>(entity =>
        {
            entity.HasKey(e => e.ResponseID);

            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_ComplaintResponses_CreatedAt");
            entity.Property(e => e.ResponseText).HasMaxLength(2000);

            entity.HasOne(d => d.Complaint).WithMany(p => p.ComplaintResponses)
                .HasForeignKey(d => d.ComplaintID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ComplaintResponses_Complaints");

            entity.HasOne(d => d.User).WithMany(p => p.ComplaintResponses)
                .HasForeignKey(d => d.UserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ComplaintResponses_Users");
        });

        modelBuilder.Entity<ContentReport>(entity =>
        {
            entity.HasKey(e => e.ReportID);

            entity.HasIndex(e => new { e.PostID, e.ReportedByUserID }, "UQ_ContentReports_Post_Reporter").IsUnique();

            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_ContentReports_CreatedAt");
            entity.Property(e => e.Reason).HasMaxLength(500);
            entity.Property(e => e.ReportStatus)
                .HasMaxLength(20)
                .HasDefaultValue("Pending", "DF_ContentReports_Status");
            entity.Property(e => e.ReviewedAt).HasPrecision(0);

            entity.HasOne(d => d.Post).WithMany(p => p.ContentReports)
                .HasForeignKey(d => d.PostID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ContentReports_Posts");

            entity.HasOne(d => d.ReportedByUser).WithMany(p => p.ContentReportReportedByUsers)
                .HasForeignKey(d => d.ReportedByUserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ContentReports_Reporter");

            entity.HasOne(d => d.ReviewedByUser).WithMany(p => p.ContentReportReviewedByUsers)
                .HasForeignKey(d => d.ReviewedByUserID)
                .HasConstraintName("FK_ContentReports_Reviewer");
        });

        modelBuilder.Entity<ConversationParticipant>(entity =>
        {
            entity.HasKey(e => e.ConversationParticipantID);

            entity.HasIndex(e => new { e.ConversationID, e.UserID }, "UQ_ConversationParticipants_Conversation_User").IsUnique();

            entity.HasIndex(e => new { e.UserID, e.ConversationID }, "IX_ConversationParticipants_User_Conversation");

            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_ConversationParticipants_CreatedAt");
            entity.Property(e => e.LastReadMessageID).HasDefaultValue(0L, "DF_ConversationParticipants_LastReadMessageID");

            entity.HasOne(d => d.Conversation).WithMany(p => p.Participants)
                .HasForeignKey(d => d.ConversationID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ConversationParticipants_Conversations");

            entity.HasOne(d => d.User).WithMany(p => p.ConversationParticipants)
                .HasForeignKey(d => d.UserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ConversationParticipants_Users");
        });

        modelBuilder.Entity<Conversation>(entity =>
        {
            entity.HasKey(e => e.ConversationID);

            entity.HasIndex(e => new { e.Participant1UserID, e.Participant2UserID }, "UQ_Conversations_Participants").IsUnique();

            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_Conversations_CreatedAt");
            entity.Property(e => e.LastActivityAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_Conversations_LastActivityAt");

            entity.HasOne(d => d.Participant1User).WithMany(p => p.ConversationParticipant1Users)
                .HasPrincipalKey(p => new { p.UserID, p.UniversityID })
                .HasForeignKey(d => new { d.Participant1UserID, d.UniversityID })
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Conversations_Participant1_Users");

            entity.HasOne(d => d.Participant2User).WithMany(p => p.ConversationParticipant2Users)
                .HasPrincipalKey(p => new { p.UserID, p.UniversityID })
                .HasForeignKey(d => new { d.Participant2UserID, d.UniversityID })
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Conversations_Participant2_Users");

            entity.HasOne(d => d.University).WithMany(p => p.Conversations)
                .HasForeignKey(d => d.UniversityID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Conversations_Universities");
        });

        modelBuilder.Entity<Department>(entity =>
        {
            entity.HasIndex(e => new { e.DepartmentID, e.UniversityID }, "UQ_Departments_ID_University").IsUnique();

            entity.HasIndex(e => new { e.UniversityID, e.DepartmentCode }, "UQ_Departments_University_Code").IsUnique();

            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_Departments_CreatedAt");
            entity.Property(e => e.DepartmentCode).HasMaxLength(30);
            entity.Property(e => e.DepartmentName).HasMaxLength(120);
            entity.Property(e => e.IsActive).HasDefaultValue(true, "DF_Departments_IsActive");

            entity.HasOne(d => d.University).WithMany(p => p.Departments)
                .HasForeignKey(d => d.UniversityID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Departments_Universities");
        });

        modelBuilder.Entity<ListingImage>(entity =>
        {
            entity.HasKey(e => e.ImageID);

            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_ListingImages_CreatedAt");
            entity.Property(e => e.ImageUrl).HasMaxLength(1000);

            entity.HasOne(d => d.Listing).WithMany(p => p.ListingImages)
                .HasForeignKey(d => d.ListingID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ListingImages_Listings");
        });

        modelBuilder.Entity<MarketplaceCategory>(entity =>
        {
            entity.HasKey(e => e.CategoryID);

            entity.HasIndex(e => e.CategoryName, "UQ_MarketplaceCategories_CategoryName").IsUnique();

            entity.Property(e => e.CategoryName).HasMaxLength(80);
            entity.Property(e => e.IsActive).HasDefaultValue(true, "DF_MarketplaceCategories_IsActive");
        });

        modelBuilder.Entity<MarketplaceListing>(entity =>
        {
            entity.HasKey(e => e.ListingID);

            entity.HasIndex(e => new { e.CategoryID, e.ListingStatus, e.CreatedAt }, "IX_MarketplaceListings_Category_Status").IsDescending(false, false, true);

            entity.Property(e => e.ContactPhone).HasMaxLength(25);
            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_MarketplaceListings_CreatedAt");
            entity.Property(e => e.Description).HasMaxLength(2000);
            entity.Property(e => e.ItemCondition).HasMaxLength(10);
            entity.Property(e => e.ListingStatus)
                .HasMaxLength(10)
                .HasDefaultValue("Available", "DF_MarketplaceListings_Status");
            entity.Property(e => e.Price).HasColumnType("decimal(12, 2)");
            entity.Property(e => e.Title).HasMaxLength(150);
            entity.Property(e => e.UpdatedAt).HasPrecision(0);

            entity.HasOne(d => d.Category).WithMany(p => p.MarketplaceListings)
                .HasForeignKey(d => d.CategoryID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_MarketplaceListings_Categories");

            entity.HasOne(d => d.SellerUser).WithMany(p => p.MarketplaceListings)
                .HasForeignKey(d => d.SellerUserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_MarketplaceListings_Users");
        });

        modelBuilder.Entity<Message>(entity =>
        {
            entity.HasKey(e => e.MessageID);

            entity.HasIndex(e => new { e.ConversationID, e.MessageID }, "IX_Messages_Conversation_MessageID");

            entity.Property(e => e.Content).HasMaxLength(2000);
            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_Messages_CreatedAt");

            entity.HasOne(d => d.Conversation).WithMany(p => p.Messages)
                .HasForeignKey(d => d.ConversationID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Messages_Conversations");

            entity.HasOne(d => d.SenderUser).WithMany(p => p.SentMessages)
                .HasForeignKey(d => d.SenderUserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Messages_Users");
        });

        modelBuilder.Entity<Notification>(entity =>
        {
            entity.HasIndex(e => new { e.UserID, e.IsRead, e.CreatedAt }, "IX_Notifications_User_Read_CreatedAt").IsDescending(false, false, true);

            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_Notifications_CreatedAt");
            entity.Property(e => e.Message).HasMaxLength(1000);
            entity.Property(e => e.NotificationType).HasMaxLength(40);
            entity.Property(e => e.Title).HasMaxLength(150);

            entity.HasOne(d => d.User).WithMany(p => p.Notifications)
                .HasForeignKey(d => d.UserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Notifications_Users");
        });

        modelBuilder.Entity<Post>(entity =>
        {
            entity.HasIndex(e => e.CreatedAt, "IX_Posts_CreatedAt").IsDescending();

            entity.Property(e => e.Content).HasMaxLength(3000);
            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_Posts_CreatedAt");
            entity.Property(e => e.PostType)
                .HasMaxLength(20)
                .HasDefaultValue("Community", "DF_Posts_PostType");
            entity.Property(e => e.Title).HasMaxLength(200);
            entity.Property(e => e.ImageUrl).HasMaxLength(500);
            entity.Property(e => e.UpdatedAt).HasPrecision(0);

            entity.HasOne(d => d.User).WithMany(p => p.Posts)
                .HasForeignKey(d => d.UserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Posts_Users");
        });

        modelBuilder.Entity<PostAttachment>(entity =>
        {
            entity.HasKey(e => e.AttachmentID);

            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_PostAttachments_CreatedAt");
            entity.Property(e => e.FileType).HasMaxLength(50);
            entity.Property(e => e.FileUrl).HasMaxLength(1000);

            entity.HasOne(d => d.Post).WithMany(p => p.PostAttachments)
                .HasForeignKey(d => d.PostID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_PostAttachments_Posts");
        });

        modelBuilder.Entity<PostComment>(entity =>
        {
            entity.HasKey(e => e.CommentID);

            entity.HasIndex(e => new { e.PostID, e.CreatedAt }, "IX_PostComments_Post_CreatedAt");

            entity.Property(e => e.CommentText).HasMaxLength(1000);
            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_PostComments_CreatedAt");
            entity.Property(e => e.UpdatedAt).HasPrecision(0);

            entity.HasOne(d => d.Post).WithMany(p => p.PostComments)
                .HasForeignKey(d => d.PostID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_PostComments_Posts");

            entity.HasOne(d => d.User).WithMany(p => p.PostComments)
                .HasForeignKey(d => d.UserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_PostComments_Users");
        });

        modelBuilder.Entity<PostLike>(entity =>
        {
            entity.HasIndex(e => e.PostID, "IX_PostLikes_PostID");

            entity.HasIndex(e => new { e.PostID, e.UserID }, "UQ_PostLikes_Post_User").IsUnique();

            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_PostLikes_CreatedAt");

            entity.HasOne(d => d.Post).WithMany(p => p.PostLikes)
                .HasForeignKey(d => d.PostID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_PostLikes_Posts");

            entity.HasOne(d => d.User).WithMany(p => p.PostLikes)
                .HasForeignKey(d => d.UserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_PostLikes_Users");
        });

        modelBuilder.Entity<Project>(entity =>
        {
            entity.HasIndex(e => new { e.ProjectStatus, e.CreatedAt }, "IX_Projects_Status_CreatedAt").IsDescending(false, true);

            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_Projects_CreatedAt");
            entity.Property(e => e.Description).HasMaxLength(3000);
            entity.Property(e => e.ProjectStatus)
                .HasMaxLength(15)
                .HasDefaultValue("Open", "DF_Projects_Status");
            entity.Property(e => e.ProjectType).HasMaxLength(15);
            entity.Property(e => e.Title).HasMaxLength(180);
            entity.Property(e => e.UpdatedAt).HasPrecision(0);

            entity.HasOne(d => d.OwnerUser).WithMany(p => p.Projects)
                .HasForeignKey(d => d.OwnerUserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Projects_Owner");
        });

        modelBuilder.Entity<ProjectApplication>(entity =>
        {
            entity.HasKey(e => e.ApplicationID);

            entity.HasIndex(e => new { e.ProjectID, e.ApplicationStatus }, "IX_ProjectApplications_Project_Status");

            entity.HasIndex(e => new { e.ProjectID, e.ApplicantUserID }, "UQ_ProjectApplications_Project_Applicant").IsUnique();

            entity.Property(e => e.ApplicationMessage).HasMaxLength(1000);
            entity.Property(e => e.ApplicationStatus)
                .HasMaxLength(12)
                .HasDefaultValue("Pending", "DF_ProjectApplications_Status");
            entity.Property(e => e.AppliedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_ProjectApplications_AppliedAt");
            entity.Property(e => e.ReviewedAt).HasPrecision(0);

            entity.HasOne(d => d.ApplicantUser).WithMany(p => p.ProjectApplicationApplicantUsers)
                .HasForeignKey(d => d.ApplicantUserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ProjectApplications_Applicant");

            entity.HasOne(d => d.Project).WithMany(p => p.ProjectApplications)
                .HasForeignKey(d => d.ProjectID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ProjectApplications_Projects");

            entity.HasOne(d => d.ReviewedByUser).WithMany(p => p.ProjectApplicationReviewedByUsers)
                .HasForeignKey(d => d.ReviewedByUserID)
                .HasConstraintName("FK_ProjectApplications_Reviewer");
        });

        modelBuilder.Entity<ProjectMember>(entity =>
        {
            entity.HasIndex(e => e.ProjectID, "IX_ProjectMembers_ProjectID");

            entity.HasIndex(e => new { e.ProjectID, e.UserID }, "UQ_ProjectMembers_Project_User").IsUnique();

            entity.Property(e => e.JoinedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_ProjectMembers_JoinedAt");
            entity.Property(e => e.MembershipRole)
                .HasMaxLength(10)
                .HasDefaultValue("Member", "DF_ProjectMembers_Role");

            entity.HasOne(d => d.Project).WithMany(p => p.ProjectMembers)
                .HasForeignKey(d => d.ProjectID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ProjectMembers_Projects");

            entity.HasOne(d => d.User).WithMany(p => p.ProjectMembers)
                .HasForeignKey(d => d.UserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ProjectMembers_Users");
        });

        modelBuilder.Entity<ProjectRequiredSkill>(entity =>
        {
            entity.HasIndex(e => new { e.ProjectID, e.SkillID }, "UQ_ProjectRequiredSkills_Project_Skill").IsUnique();

            entity.HasOne(d => d.Project).WithMany(p => p.ProjectRequiredSkills)
                .HasForeignKey(d => d.ProjectID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ProjectRequiredSkills_Projects");

            entity.HasOne(d => d.Skill).WithMany(p => p.ProjectRequiredSkills)
                .HasForeignKey(d => d.SkillID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_ProjectRequiredSkills_Skills");
        });

        modelBuilder.Entity<Role>(entity =>
        {
            entity.HasIndex(e => e.RoleName, "UQ_Roles_RoleName").IsUnique();

            entity.Property(e => e.Description).HasMaxLength(250);
            entity.Property(e => e.RoleName).HasMaxLength(50);
        });

        modelBuilder.Entity<Skill>(entity =>
        {
            entity.HasIndex(e => e.SkillName, "UQ_Skills_SkillName").IsUnique();

            entity.Property(e => e.IsActive).HasDefaultValue(true, "DF_Skills_IsActive");
            entity.Property(e => e.SkillName).HasMaxLength(80);
        });

        modelBuilder.Entity<StudentProfile>(entity =>
        {
            entity.HasKey(e => e.UserID);

            entity.Property(e => e.UserID).ValueGeneratedNever();
            entity.Property(e => e.Bio).HasMaxLength(1000);
            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_StudentProfiles_CreatedAt");
            entity.Property(e => e.DegreeProgram).HasMaxLength(120);
            entity.Property(e => e.UpdatedAt).HasPrecision(0);

            entity.HasOne(d => d.User).WithOne(p => p.StudentProfile)
                .HasForeignKey<StudentProfile>(d => d.UserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_StudentProfiles_Users");
        });

        modelBuilder.Entity<StudentSkill>(entity =>
        {
            entity.HasIndex(e => new { e.UserID, e.SkillID }, "UQ_StudentSkills_User_Skill").IsUnique();

            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_StudentSkills_CreatedAt");
            entity.Property(e => e.ProficiencyLevel).HasMaxLength(15);

            entity.HasOne(d => d.Skill).WithMany(p => p.StudentSkills)
                .HasForeignKey(d => d.SkillID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_StudentSkills_Skills");

            entity.HasOne(d => d.User).WithMany(p => p.StudentSkills)
                .HasForeignKey(d => d.UserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_StudentSkills_Users");
        });

        modelBuilder.Entity<University>(entity =>
        {
            entity.HasIndex(e => e.UniversityCode, "UQ_Universities_UniversityCode").IsUnique();

            entity.Property(e => e.Address).HasMaxLength(250);
            entity.Property(e => e.City).HasMaxLength(100);
            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_Universities_CreatedAt");
            entity.Property(e => e.IsActive).HasDefaultValue(true, "DF_Universities_IsActive");
            entity.Property(e => e.UniversityCode).HasMaxLength(30);
            entity.Property(e => e.UniversityName).HasMaxLength(150);
        });

        modelBuilder.Entity<User>(entity =>
        {
            entity.HasIndex(e => new { e.UniversityID, e.DepartmentID }, "IX_Users_University_Department");

            entity.HasIndex(e => new { e.UserID, e.DepartmentID }, "UQ_Users_ID_Department").IsUnique();

            entity.HasIndex(e => new { e.UserID, e.UniversityID }, "UQ_Users_ID_University").IsUnique();

            entity.HasIndex(e => new { e.UniversityID, e.Email }, "UQ_Users_University_Email").IsUnique();

            entity.HasIndex(e => new { e.UniversityID, e.RegistrationNo }, "UQ_Users_University_RegistrationNo").IsUnique();

            entity.Property(e => e.AccountStatus)
                .HasMaxLength(20)
                .HasDefaultValue("Pending", "DF_Users_AccountStatus");
            entity.Property(e => e.CreatedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_Users_CreatedAt");
            entity.Property(e => e.DepartmentID).IsRequired();
            entity.Property(e => e.Email).HasMaxLength(150);
            entity.Property(e => e.FullName).HasMaxLength(120);
            entity.Property(e => e.IsActive).HasDefaultValue(true, "DF_Users_IsActive");
            entity.Property(e => e.PasswordHash).HasMaxLength(255);
            entity.Property(e => e.PhoneNumber).HasMaxLength(25);
            entity.Property(e => e.ProfileImageUrl).HasMaxLength(500);
            entity.Property(e => e.RegistrationNo).HasMaxLength(40);
            entity.Property(e => e.UpdatedAt).HasPrecision(0);

            entity.HasOne(d => d.University).WithMany(p => p.Users)
                .HasForeignKey(d => d.UniversityID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Users_Universities");

            entity.HasOne(d => d.Department).WithMany(p => p.Users)
                .HasPrincipalKey(p => new { p.DepartmentID, p.UniversityID })
                .HasForeignKey(d => new { d.DepartmentID, d.UniversityID })
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_Users_Department_University");
        });

        modelBuilder.Entity<UserRole>(entity =>
        {
            entity.HasIndex(e => new { e.UserID, e.RoleID }, "UQ_UserRoles_User_Role").IsUnique();

            entity.Property(e => e.AssignedAt)
                .HasPrecision(0)
                .HasDefaultValueSql("(sysutcdatetime())", "DF_UserRoles_AssignedAt");

            entity.HasOne(d => d.AssignedByNavigation).WithMany(p => p.UserRoleAssignedByNavigations)
                .HasForeignKey(d => d.AssignedBy)
                .HasConstraintName("FK_UserRoles_AssignedBy");

            entity.HasOne(d => d.Role).WithMany(p => p.UserRoles)
                .HasForeignKey(d => d.RoleID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_UserRoles_Roles");

            entity.HasOne(d => d.User).WithMany(p => p.UserRoleUsers)
                .HasForeignKey(d => d.UserID)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_UserRoles_Users");
        });

        OnModelCreatingPartial(modelBuilder);
    }

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder);
}
