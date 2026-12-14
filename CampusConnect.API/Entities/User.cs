using System;
using System.Collections.Generic;

namespace CampusConnect.API.Entities;

public partial class User
{
    public long UserID { get; set; }

    public long UniversityID { get; set; }

    public long? DepartmentID { get; set; }

    public string RegistrationNo { get; set; } = null!;

    public string FullName { get; set; } = null!;

    public string Email { get; set; } = null!;

    public string PasswordHash { get; set; } = null!;

    public string? PhoneNumber { get; set; }

    public string? ProfileImageUrl { get; set; }

    public string AccountStatus { get; set; } = null!;

    public bool IsActive { get; set; }

    public DateTime CreatedAt { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public virtual ICollection<AuditLog> AuditLogs { get; set; } = new List<AuditLog>();

    public virtual ICollection<ComplaintHistory> ComplaintHistories { get; set; } = new List<ComplaintHistory>();

    public virtual ICollection<ComplaintResponse> ComplaintResponses { get; set; } = new List<ComplaintResponse>();

    public virtual ICollection<Complaint> ComplaintUserNavigations { get; set; } = new List<Complaint>();

    public virtual ICollection<Complaint> ComplaintUsers { get; set; } = new List<Complaint>();

    public virtual ICollection<ContentReport> ContentReportReportedByUsers { get; set; } = new List<ContentReport>();

    public virtual ICollection<Conversation> ConversationParticipant1Users { get; set; } = new List<Conversation>();

    public virtual ICollection<Conversation> ConversationParticipant2Users { get; set; } = new List<Conversation>();

    public virtual ICollection<ConversationParticipant> ConversationParticipants { get; set; } = new List<ConversationParticipant>();

    public virtual ICollection<ContentReport> ContentReportReviewedByUsers { get; set; } = new List<ContentReport>();

    public virtual Department Department { get; set; } = null!;

    public virtual ICollection<MarketplaceListing> MarketplaceListings { get; set; } = new List<MarketplaceListing>();

    public virtual ICollection<Notification> Notifications { get; set; } = new List<Notification>();

    public virtual ICollection<PostComment> PostComments { get; set; } = new List<PostComment>();

    public virtual ICollection<PostLike> PostLikes { get; set; } = new List<PostLike>();

    public virtual ICollection<Post> Posts { get; set; } = new List<Post>();

    public virtual ICollection<ProjectApplication> ProjectApplicationApplicantUsers { get; set; } = new List<ProjectApplication>();

    public virtual ICollection<ProjectApplication> ProjectApplicationReviewedByUsers { get; set; } = new List<ProjectApplication>();

    public virtual ICollection<ProjectMember> ProjectMembers { get; set; } = new List<ProjectMember>();

    public virtual ICollection<Project> Projects { get; set; } = new List<Project>();

    public virtual ICollection<Message> SentMessages { get; set; } = new List<Message>();

    public virtual StudentProfile? StudentProfile { get; set; }

    public virtual ICollection<StudentSkill> StudentSkills { get; set; } = new List<StudentSkill>();

    public virtual University University { get; set; } = null!;

    public virtual ICollection<UserRole> UserRoleAssignedByNavigations { get; set; } = new List<UserRole>();

    public virtual ICollection<UserRole> UserRoleUsers { get; set; } = new List<UserRole>();
}
