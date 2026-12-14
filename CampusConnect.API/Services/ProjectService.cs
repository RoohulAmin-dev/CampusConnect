using System.Data;
using CampusConnect.API.Data;
using CampusConnect.API.DTOs.Projects;
using CampusConnect.API.Entities;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace CampusConnect.API.Services;

public sealed class ProjectService
{
    private const string StudentRoleName = "Student";
    private const string ApprovedStatus = "Approved";
    private const string OpenStatus = "Open";
    private const string InProgressStatus = "InProgress";
    private const string PendingApplicationStatus = "Pending";
    private const string AcceptedApplicationStatus = "Accepted";
    private const string RejectedApplicationStatus = "Rejected";
    private const string MemberRole = "Member";
    private const string DuplicateApplicationIndexName = "UQ_ProjectApplications_Project_Applicant";
    private const string DuplicateProjectMemberIndexName = "UQ_ProjectMembers_Project_User";
    private const int MaximumRequiredSkills = 50;

    private static readonly HashSet<string> AllowedProjectTypes = new(StringComparer.Ordinal)
    {
        "Academic",
        "Personal",
        "Research",
        "Startup"
    };

    private readonly CampusConnectDbContext _dbContext;
    private readonly NotificationService _notificationService;

    public ProjectService(
        CampusConnectDbContext dbContext,
        NotificationService notificationService)
    {
        _dbContext = dbContext;
        _notificationService = notificationService;
    }

    public async Task<IReadOnlyList<ProjectSkillDto>> GetSkillsAsync(
        CancellationToken cancellationToken)
    {
        return await _dbContext.Skills
            .AsNoTracking()
            .Where(skill => skill.IsActive)
            .OrderBy(skill => skill.SkillName)
            .ThenBy(skill => skill.SkillID)
            .Select(skill => new ProjectSkillDto(skill.SkillID, skill.SkillName))
            .ToListAsync(cancellationToken);
    }

    public async Task<ProjectCreationResult> CreateProjectAsync(
        long userId,
        CreateProjectRequest request,
        CancellationToken cancellationToken)
    {
        var title = request.Title?.Trim();
        var description = request.Description?.Trim();
        var projectType = request.ProjectType?.Trim();
        var requiredSkillIds = request.RequiredSkillIDs;

        if (string.IsNullOrWhiteSpace(title)
            || title.Length > 180
            || string.IsNullOrWhiteSpace(description)
            || description.Length > 3000
            || projectType is null
            || !AllowedProjectTypes.Contains(projectType)
            || request.TeamCapacity is < 1 or > 30
            || requiredSkillIds is null
            || requiredSkillIds.Count > MaximumRequiredSkills
            || requiredSkillIds.Any(skillId => skillId <= 0)
            || requiredSkillIds.Distinct().Count() != requiredSkillIds.Count)
        {
            return new(null, ProjectCreationError.InvalidInput);
        }

        var creator = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == userId)
            .Select(user => new
            {
                user.FullName,
                user.UniversityID,
                user.AccountStatus,
                user.IsActive,
                UniversityIsActive = user.University.IsActive,
                HasStudentRole = user.UserRoleUsers.Any(userRole =>
                    userRole.Role.RoleName == StudentRoleName)
            })
            .SingleOrDefaultAsync(cancellationToken);

        if (creator is null
            || !creator.IsActive
            || !creator.UniversityIsActive
            || !string.Equals(creator.AccountStatus, ApprovedStatus, StringComparison.OrdinalIgnoreCase)
            || !creator.HasStudentRole)
        {
            return new(null, ProjectCreationError.CreatorUnavailable);
        }

        var skills = await _dbContext.Skills
            .AsNoTracking()
            .Where(skill => requiredSkillIds.Contains(skill.SkillID) && skill.IsActive)
            .OrderBy(skill => skill.SkillName)
            .ThenBy(skill => skill.SkillID)
            .Select(skill => new ProjectSkillDto(skill.SkillID, skill.SkillName))
            .ToListAsync(cancellationToken);

        if (skills.Count != requiredSkillIds.Count)
        {
            return new(null, ProjectCreationError.UnavailableSkills);
        }

        var project = new Project
        {
            OwnerUserID = userId,
            Title = title,
            Description = description,
            ProjectType = projectType,
            TeamCapacity = (byte)request.TeamCapacity,
            ProjectStatus = OpenStatus
        };

        await using var transaction = await _dbContext.Database.BeginTransactionAsync(cancellationToken);
        _dbContext.Projects.Add(project);
        foreach (var skill in skills)
        {
            _dbContext.ProjectRequiredSkills.Add(new ProjectRequiredSkill
            {
                Project = project,
                SkillID = skill.SkillID
            });
        }

        await _dbContext.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);

        return new(
            ToProjectResponse(project, creator.FullName, skills),
            null);
    }

    public async Task<IReadOnlyList<ProjectResponseDto>?> GetProjectsAsync(
        long userId,
        string? search,
        int? skillId,
        CancellationToken cancellationToken)
    {
        var universityId = await GetUserUniversityIdAsync(userId, cancellationToken);
        if (universityId is null)
        {
            return null;
        }

        var query = _dbContext.Projects
            .AsNoTracking()
            .Where(project =>
                project.OwnerUser.UniversityID == universityId.Value
                && (project.ProjectStatus == OpenStatus || project.ProjectStatus == "InProgress"));

        if (!string.IsNullOrWhiteSpace(search))
        {
            var searchTerm = search.Trim();
            query = query.Where(project =>
                project.Title.Contains(searchTerm)
                || project.Description.Contains(searchTerm));
        }

        if (skillId.HasValue)
        {
            query = query.Where(project =>
                project.ProjectRequiredSkills.Any(requiredSkill => requiredSkill.SkillID == skillId.Value));
        }

        var projects = await query
            .Include(project => project.OwnerUser)
            .Include(project => project.ProjectRequiredSkills)
                .ThenInclude(requiredSkill => requiredSkill.Skill)
            .OrderByDescending(project => project.CreatedAt)
            .ThenByDescending(project => project.ProjectID)
            .ToListAsync(cancellationToken);

        return projects
            .Select(project => ToProjectResponse(
                project,
                project.OwnerUser.FullName,
                project.ProjectRequiredSkills
                    .OrderBy(requiredSkill => requiredSkill.Skill.SkillName)
                    .ThenBy(requiredSkill => requiredSkill.SkillID)
                    .Select(requiredSkill => new ProjectSkillDto(
                        requiredSkill.SkillID,
                        requiredSkill.Skill.SkillName))
                    .ToArray()))
            .ToArray();
    }

    public async Task<ProjectResponseDto?> GetProjectByIdAsync(
        long userId,
        long projectId,
        CancellationToken cancellationToken)
    {
        var universityId = await GetUserUniversityIdAsync(userId, cancellationToken);
        if (universityId is null)
        {
            return null;
        }

        var project = await _dbContext.Projects
            .AsNoTracking()
            .Where(project =>
                project.ProjectID == projectId
                && project.OwnerUser.UniversityID == universityId.Value)
            .Include(project => project.OwnerUser)
            .Include(project => project.ProjectRequiredSkills)
                .ThenInclude(requiredSkill => requiredSkill.Skill)
            .SingleOrDefaultAsync(cancellationToken);

        if (project is null)
        {
            return null;
        }

        return ToProjectResponse(
            project,
            project.OwnerUser.FullName,
            project.ProjectRequiredSkills
                .OrderBy(requiredSkill => requiredSkill.Skill.SkillName)
                .ThenBy(requiredSkill => requiredSkill.SkillID)
                .Select(requiredSkill => new ProjectSkillDto(
                    requiredSkill.SkillID,
                    requiredSkill.Skill.SkillName))
                .ToArray());
    }

    public async Task<ProjectApplicationSubmissionResult> SubmitApplicationAsync(
        long userId,
        long projectId,
        SubmitProjectApplicationRequest request,
        CancellationToken cancellationToken)
    {
        var applicant = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == userId)
            .Select(user => new
            {
                user.FullName,
                user.UniversityID,
                user.AccountStatus,
                user.IsActive,
                HasStudentRole = user.UserRoleUsers.Any(userRole =>
                    userRole.Role.RoleName == StudentRoleName)
            })
            .SingleOrDefaultAsync(cancellationToken);

        if (applicant is null
            || !applicant.IsActive
            || !string.Equals(applicant.AccountStatus, ApprovedStatus, StringComparison.OrdinalIgnoreCase)
            || !applicant.HasStudentRole)
        {
            return new(null, ProjectApplicationSubmissionError.StudentUnavailable);
        }

        var project = await _dbContext.Projects
            .AsNoTracking()
            .Where(item =>
                item.ProjectID == projectId
                && item.OwnerUser.UniversityID == applicant.UniversityID)
            .Select(item => new
            {
                item.ProjectID,
                item.OwnerUserID,
                item.Title,
                CreatorName = item.OwnerUser.FullName,
                item.ProjectStatus
            })
            .SingleOrDefaultAsync(cancellationToken);

        if (project is null)
        {
            return new(null, ProjectApplicationSubmissionError.ProjectNotFound);
        }

        if (project.OwnerUserID == userId)
        {
            return new(null, ProjectApplicationSubmissionError.OwnProject);
        }

        if (project.ProjectStatus != OpenStatus && project.ProjectStatus != InProgressStatus)
        {
            return new(null, ProjectApplicationSubmissionError.ProjectUnavailable);
        }

        var alreadyApplied = await _dbContext.ProjectApplications
            .AsNoTracking()
            .AnyAsync(application =>
                application.ProjectID == projectId
                && application.ApplicantUserID == userId,
                cancellationToken);

        if (alreadyApplied)
        {
            return new(null, ProjectApplicationSubmissionError.DuplicateApplication);
        }

        var application = new ProjectApplication
        {
            ProjectID = project.ProjectID,
            ApplicantUserID = userId,
            ApplicationMessage = string.IsNullOrWhiteSpace(request.ApplicationMessage)
                ? null
                : request.ApplicationMessage.Trim(),
            ApplicationStatus = PendingApplicationStatus
        };

        _dbContext.ProjectApplications.Add(application);
        try
        {
            await _dbContext.SaveChangesAsync(cancellationToken);
        }
        catch (DbUpdateException exception) when (IsDuplicateProjectApplication(exception))
        {
            return new(null, ProjectApplicationSubmissionError.DuplicateApplication);
        }

        await _notificationService.CreateNotificationAsync(
            project.OwnerUserID,
            NotificationTypes.ProjectApplication,
            "New project application",
            $"{applicant.FullName.Trim()} applied to your project '{project.Title}'.",
            project.ProjectID,
            cancellationToken);

        return new(
            new ProjectApplicationDto(
                application.ApplicationID,
                application.ProjectID,
                project.Title,
                project.CreatorName,
                application.ApplicationMessage,
                application.ApplicationStatus,
                application.AppliedAt),
            null);
    }

    public async Task<IReadOnlyList<ProjectApplicationDto>> GetMyApplicationsAsync(
        long userId,
        CancellationToken cancellationToken)
    {
        return await _dbContext.ProjectApplications
            .AsNoTracking()
            .Where(application => application.ApplicantUserID == userId)
            .OrderByDescending(application => application.AppliedAt)
            .ThenByDescending(application => application.ApplicationID)
            .Select(application => new ProjectApplicationDto(
                application.ApplicationID,
                application.ProjectID,
                application.Project.Title,
                application.Project.OwnerUser.FullName,
                application.ApplicationMessage,
                application.ApplicationStatus,
                application.AppliedAt))
            .ToListAsync(cancellationToken);
    }

    public async Task<ProjectApplicationsForProjectResult> GetProjectApplicationsAsync(
        long userId,
        long projectId,
        CancellationToken cancellationToken)
    {
        var universityId = await GetUserUniversityIdAsync(userId, cancellationToken);
        if (universityId is null)
        {
            return new(null, ProjectApplicationsForProjectError.NotFound);
        }

        var projectOwnerId = await _dbContext.Projects
            .AsNoTracking()
            .Where(project =>
                project.ProjectID == projectId
                && project.OwnerUser.UniversityID == universityId.Value)
            .Select(project => (long?)project.OwnerUserID)
            .SingleOrDefaultAsync(cancellationToken);

        if (projectOwnerId is null)
        {
            return new(null, ProjectApplicationsForProjectError.NotFound);
        }

        if (projectOwnerId.Value != userId)
        {
            return new(null, ProjectApplicationsForProjectError.NotCreator);
        }

        var applications = await _dbContext.ProjectApplications
            .AsNoTracking()
            .Where(application => application.ProjectID == projectId)
            .OrderByDescending(application => application.AppliedAt)
            .ThenByDescending(application => application.ApplicationID)
            .Select(application => new ProjectApplicantDto(
                application.ApplicationID,
                application.ApplicantUser.FullName,
                application.ApplicantUser.DepartmentID.HasValue
                    ? application.ApplicantUser.Department.DepartmentName
                    : null,
                application.ApplicationMessage,
                application.ApplicationStatus,
                application.AppliedAt))
            .ToListAsync(cancellationToken);

        return new(applications, null);
    }

    public async Task<ProjectApplicationDecisionResult> AcceptApplicationAsync(
        long userId,
        long projectId,
        long applicationId,
        CancellationToken cancellationToken)
    {
        return await DecideApplicationAsync(
            userId,
            projectId,
            applicationId,
            accept: true,
            cancellationToken);
    }

    public async Task<ProjectApplicationDecisionResult> RejectApplicationAsync(
        long userId,
        long projectId,
        long applicationId,
        CancellationToken cancellationToken)
    {
        return await DecideApplicationAsync(
            userId,
            projectId,
            applicationId,
            accept: false,
            cancellationToken);
    }

    public async Task<IReadOnlyList<ProjectTeamMemberDto>?> GetProjectMembersAsync(
        long userId,
        long projectId,
        CancellationToken cancellationToken)
    {
        var universityId = await GetUserUniversityIdAsync(userId, cancellationToken);
        if (universityId is null)
        {
            return null;
        }

        var project = await _dbContext.Projects
            .AsNoTracking()
            .Where(item =>
                item.ProjectID == projectId
                && item.OwnerUser.UniversityID == universityId.Value)
            .Select(item => new
            {
                item.OwnerUserID,
                CreatorName = item.OwnerUser.FullName,
                CreatorDepartmentName = item.OwnerUser.DepartmentID.HasValue
                    ? item.OwnerUser.Department.DepartmentName
                    : null
            })
            .SingleOrDefaultAsync(cancellationToken);

        if (project is null)
        {
            return null;
        }

        var members = await _dbContext.ProjectMembers
            .AsNoTracking()
            .Where(member => member.ProjectID == projectId)
            .OrderBy(member => member.JoinedAt)
            .ThenBy(member => member.UserID)
            .Select(member => new ProjectTeamMemberDto(
                member.UserID,
                member.User.FullName,
                member.User.DepartmentID.HasValue
                    ? member.User.Department.DepartmentName
                    : null,
                member.JoinedAt,
                member.UserID == project.OwnerUserID))
            .ToListAsync(cancellationToken);

        if (members.All(member => member.UserID != project.OwnerUserID))
        {
            members.Insert(
                0,
                new ProjectTeamMemberDto(
                    project.OwnerUserID,
                    project.CreatorName,
                    project.CreatorDepartmentName,
                    null,
                    true));
        }

        return members;
    }

    public async Task<IReadOnlyList<MyProjectTeamDto>> GetMyTeamsAsync(
        long userId,
        CancellationToken cancellationToken)
    {
        var projects = await _dbContext.Projects
            .AsNoTracking()
            .Where(project =>
                project.OwnerUserID == userId
                || project.ProjectMembers.Any(member => member.UserID == userId))
            .Select(project => new
            {
                project.ProjectID,
                ProjectTitle = project.Title,
                ProjectDescription = project.Description,
                ProjectCreator = project.OwnerUser.FullName,
                project.ProjectStatus,
                project.TeamCapacity,
                project.CreatedAt,
                JoinedAt = project.ProjectMembers
                    .Where(member => member.UserID == userId)
                    .Select(member => (DateTime?)member.JoinedAt)
                    .FirstOrDefault(),
                CurrentMemberCount = project.ProjectMembers.Count()
                    + (project.ProjectMembers.Any(member => member.UserID == project.OwnerUserID) ? 0 : 1)
            })
            .OrderByDescending(project => project.JoinedAt ?? project.CreatedAt)
            .ThenByDescending(project => project.ProjectID)
            .ToListAsync(cancellationToken);

        return projects
            .Select(project => new MyProjectTeamDto(
                project.ProjectID,
                project.ProjectTitle,
                project.ProjectDescription,
                project.ProjectCreator,
                project.ProjectStatus,
                project.TeamCapacity,
                project.CurrentMemberCount,
                project.JoinedAt))
            .ToArray();
    }

    private async Task<ProjectApplicationDecisionResult> DecideApplicationAsync(
        long userId,
        long projectId,
        long applicationId,
        bool accept,
        CancellationToken cancellationToken)
    {
        var universityId = await GetUserUniversityIdAsync(userId, cancellationToken);
        if (universityId is null)
        {
            return new(null, ProjectApplicationDecisionError.ProjectNotFound);
        }

        await using var transaction = await _dbContext.Database.BeginTransactionAsync(
            IsolationLevel.Serializable,
            cancellationToken);

        var project = await _dbContext.Projects
            .FromSqlInterpolated(
                $"SELECT * FROM [dbo].[Projects] WITH (UPDLOCK, HOLDLOCK) WHERE [ProjectID] = {projectId}")
            .AsNoTracking()
            .SingleOrDefaultAsync(cancellationToken);

        if (project is null)
        {
            return new(null, ProjectApplicationDecisionError.ProjectNotFound);
        }

        var projectOwnerUniversityId = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == project.OwnerUserID)
            .Select(user => (long?)user.UniversityID)
            .SingleOrDefaultAsync(cancellationToken);

        if (projectOwnerUniversityId != universityId.Value)
        {
            return new(null, ProjectApplicationDecisionError.ProjectNotFound);
        }

        if (project.OwnerUserID != userId)
        {
            return new(null, ProjectApplicationDecisionError.NotCreator);
        }

        if (accept
            && project.ProjectStatus != OpenStatus
            && project.ProjectStatus != InProgressStatus)
        {
            return new(null, ProjectApplicationDecisionError.ProjectUnavailable);
        }

        var application = await _dbContext.ProjectApplications
            .SingleOrDefaultAsync(
                item => item.ApplicationID == applicationId && item.ProjectID == projectId,
                cancellationToken);

        if (application is null)
        {
            return new(null, ProjectApplicationDecisionError.ApplicationNotFound);
        }

        if (application.ApplicationStatus != PendingApplicationStatus)
        {
            return new(null, ProjectApplicationDecisionError.InvalidApplicationState);
        }

        if (accept && application.ApplicantUserID == project.OwnerUserID)
        {
            return new(null, ProjectApplicationDecisionError.InvalidApplicationState);
        }

        var applicant = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == application.ApplicantUserID)
            .Select(user => new
            {
                user.FullName,
                DepartmentName = user.DepartmentID.HasValue
                    ? user.Department.DepartmentName
                    : null
            })
            .SingleOrDefaultAsync(cancellationToken);

        if (applicant is null)
        {
            return new(null, ProjectApplicationDecisionError.ApplicationNotFound);
        }

        ProjectMember? membership = null;
        var existingMemberUserIds = new List<long>();
        if (accept)
        {
            existingMemberUserIds = await _dbContext.ProjectMembers
                .AsNoTracking()
                .Where(member => member.ProjectID == projectId)
                .Select(member => member.UserID)
                .ToListAsync(cancellationToken);

            if (existingMemberUserIds.Contains(application.ApplicantUserID))
            {
                return new(null, ProjectApplicationDecisionError.AlreadyMember);
            }

            var effectiveMemberCount = existingMemberUserIds.Count
                + (existingMemberUserIds.Contains(project.OwnerUserID) ? 0 : 1);
            if (effectiveMemberCount >= project.TeamCapacity)
            {
                return new(null, ProjectApplicationDecisionError.TeamCapacityFull);
            }

            application.ApplicationStatus = AcceptedApplicationStatus;
            membership = new ProjectMember
            {
                ProjectID = projectId,
                UserID = application.ApplicantUserID,
                MembershipRole = MemberRole
            };
            _dbContext.ProjectMembers.Add(membership);
        }
        else
        {
            application.ApplicationStatus = RejectedApplicationStatus;
        }

        try
        {
            await _dbContext.SaveChangesAsync(cancellationToken);
        }
        catch (DbUpdateException exception) when (IsDuplicateProjectMember(exception))
        {
            return new(null, ProjectApplicationDecisionError.AlreadyMember);
        }

        await transaction.CommitAsync(cancellationToken);

        await _notificationService.CreateNotificationAsync(
            application.ApplicantUserID,
            NotificationTypes.ProjectApplication,
            accept ? "Application accepted" : "Application rejected",
            accept
                ? $"Your application to '{project.Title}' was accepted."
                : $"Your application to '{project.Title}' was rejected.",
            project.ProjectID,
            cancellationToken);

        if (accept)
        {
            var existingMemberIds = existingMemberUserIds
                .Where(memberId =>
                    memberId != application.ApplicantUserID
                    && memberId != project.OwnerUserID)
                .Distinct()
                .ToList();

            foreach (var memberId in existingMemberIds)
            {
                await _notificationService.CreateNotificationAsync(
                    memberId,
                    NotificationTypes.ProjectUpdate,
                    "New team member",
                    $"{applicant.FullName.Trim()} joined '{project.Title}'.",
                    project.ProjectID,
                    cancellationToken);
            }
        }

        return new(
            new ProjectApplicationDecisionDto(
                application.ApplicationID,
                application.ProjectID,
                project.Title,
                applicant.FullName,
                application.ApplicationMessage,
                application.ApplicationStatus,
                application.AppliedAt,
                membership is null
                    ? null
                    : new ProjectTeamMemberDto(
                        membership.UserID,
                        applicant.FullName,
                        applicant.DepartmentName,
                        membership.JoinedAt,
                        false)),
            null);
    }

    private async Task<long?> GetUserUniversityIdAsync(
        long userId,
        CancellationToken cancellationToken)
    {
        return await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == userId)
            .Select(user => (long?)user.UniversityID)
            .SingleOrDefaultAsync(cancellationToken);
    }

    private static ProjectResponseDto ToProjectResponse(
        Project project,
        string creatorName,
        IReadOnlyList<ProjectSkillDto> requiredSkills)
    {
        return new ProjectResponseDto(
            project.ProjectID,
            project.Title,
            project.Description,
            project.ProjectType,
            project.TeamCapacity,
            project.ProjectStatus,
            creatorName,
            requiredSkills,
            project.CreatedAt,
            project.UpdatedAt);
    }

    private static bool IsDuplicateProjectApplication(DbUpdateException exception)
    {
        for (var innerException = exception.InnerException;
             innerException is not null;
             innerException = innerException.InnerException)
        {
            if (innerException is SqlException { Number: 2601 or 2627 } sqlException
                && sqlException.Message.Contains(
                    DuplicateApplicationIndexName,
                    StringComparison.OrdinalIgnoreCase))
            {
                return true;
            }
        }

        return false;
    }

    private static bool IsDuplicateProjectMember(DbUpdateException exception)
    {
        for (var innerException = exception.InnerException;
             innerException is not null;
             innerException = innerException.InnerException)
        {
            if (innerException is SqlException { Number: 2601 or 2627 } sqlException
                && sqlException.Message.Contains(
                    DuplicateProjectMemberIndexName,
                    StringComparison.OrdinalIgnoreCase))
            {
                return true;
            }
        }

        return false;
    }
}

public enum ProjectCreationError
{
    CreatorUnavailable,
    InvalidInput,
    UnavailableSkills
}

public sealed record ProjectCreationResult(
    ProjectResponseDto? Project,
    ProjectCreationError? Error);

public enum ProjectApplicationSubmissionError
{
    StudentUnavailable,
    ProjectNotFound,
    ProjectUnavailable,
    OwnProject,
    DuplicateApplication
}

public sealed record ProjectApplicationSubmissionResult(
    ProjectApplicationDto? Application,
    ProjectApplicationSubmissionError? Error);

public enum ProjectApplicationsForProjectError
{
    NotFound,
    NotCreator
}

public sealed record ProjectApplicationsForProjectResult(
    IReadOnlyList<ProjectApplicantDto>? Applications,
    ProjectApplicationsForProjectError? Error);

public enum ProjectApplicationDecisionError
{
    ProjectNotFound,
    NotCreator,
    ApplicationNotFound,
    InvalidApplicationState,
    ProjectUnavailable,
    TeamCapacityFull,
    AlreadyMember
}

public sealed record ProjectApplicationDecisionResult(
    ProjectApplicationDecisionDto? Decision,
    ProjectApplicationDecisionError? Error);