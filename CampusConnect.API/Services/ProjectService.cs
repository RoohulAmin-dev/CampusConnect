using CampusConnect.API.Data;
using CampusConnect.API.DTOs.Projects;
using CampusConnect.API.Entities;
using Microsoft.EntityFrameworkCore;

namespace CampusConnect.API.Services;

public sealed class ProjectService
{
    private const string StudentRoleName = "Student";
    private const string ApprovedStatus = "Approved";
    private const string OpenStatus = "Open";
    private const int MaximumRequiredSkills = 50;

    private static readonly HashSet<string> AllowedProjectTypes = new(StringComparer.Ordinal)
    {
        "Academic",
        "Personal",
        "Research",
        "Startup"
    };

    private readonly CampusConnectDbContext _dbContext;

    public ProjectService(CampusConnectDbContext dbContext)
    {
        _dbContext = dbContext;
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