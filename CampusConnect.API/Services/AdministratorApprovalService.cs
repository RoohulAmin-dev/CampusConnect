using System.Text.Json;
using CampusConnect.API.Data;
using CampusConnect.API.DTOs.Admin;
using CampusConnect.API.Entities;
using Microsoft.EntityFrameworkCore;

namespace CampusConnect.API.Services;

public enum RegistrationDecisionError
{
    NotFound,
    NotPending
}

public sealed record RegistrationDecisionResult(
    RegistrationDecisionDto? Decision,
    RegistrationDecisionError? Error,
    string? CurrentStatus = null);

public enum AssignRepresentativeError
{
    UserNotFound,
    DepartmentNotFound,
    UserNotApproved,
    DepartmentInactive,
    UniversityMismatch,
    AlreadyRepresentative,
    ConflictingRole
}

public sealed record AssignRepresentativeResult(
    AssignRepresentativeResponse? Response,
    AssignRepresentativeError? Error);

public sealed record EligibleStudentsForRepresentativeResult(
    IReadOnlyList<EligibleStudentForRepresentativeDto> Students);

public sealed class AdministratorApprovalService
{
    private const string PendingStatus = "Pending";
    private const string AdministratorRoleName = "Administrator";
    private const string StudentRoleName = "Student";

    private readonly CampusConnectDbContext _dbContext;
    private readonly NotificationService _notificationService;

    public AdministratorApprovalService(
        CampusConnectDbContext dbContext,
        NotificationService notificationService)
    {
        _dbContext = dbContext;
        _notificationService = notificationService;
    }

    public async Task<IReadOnlyList<PendingRegistrationDto>> GetPendingRegistrationsAsync(
        CancellationToken cancellationToken)
    {
        return await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.AccountStatus == PendingStatus
                && user.UserRoleUsers.Any(userRole =>
                    userRole.Role.RoleName == StudentRoleName))
            .OrderBy(user => user.CreatedAt)
            .Select(user => new PendingRegistrationDto(
                user.UserID,
                user.FullName,
                user.Email,
                user.RegistrationNo,
                user.University.UniversityCode,
                user.Department == null ? null : user.Department.DepartmentName,
                user.CreatedAt))
            .ToListAsync(cancellationToken);
    }

    public Task<RegistrationDecisionResult> ApproveAsync(
        long userId,
        long administratorId,
        string? ipAddress,
        CancellationToken cancellationToken) =>
        DecideAsync(
            userId,
            administratorId,
            ipAddress,
            "Approved",
            isActive: true,
            "ApproveRegistration",
            cancellationToken);

    public Task<RegistrationDecisionResult> RejectAsync(
        long userId,
        long administratorId,
        string? ipAddress,
        CancellationToken cancellationToken) =>
        DecideAsync(
            userId,
            administratorId,
            ipAddress,
            "Rejected",
            isActive: false,
            "RejectRegistration",
            cancellationToken);

    private async Task<RegistrationDecisionResult> DecideAsync(
        long targetUserId,
        long administratorId,
        string? ipAddress,
        string newStatus,
        bool isActive,
        string auditAction,
        CancellationToken cancellationToken)
    {
        await using var transaction = await _dbContext.Database.BeginTransactionAsync(
            cancellationToken);
        var updatedAt = DateTime.UtcNow;
        var affectedRows = await _dbContext.Users
            .Where(user => user.UserID == targetUserId
                && user.AccountStatus == PendingStatus
                && user.UserRoleUsers.Any(userRole =>
                    userRole.Role.RoleName == StudentRoleName))
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(user => user.AccountStatus, newStatus)
                    .SetProperty(user => user.IsActive, isActive)
                    .SetProperty(user => user.UpdatedAt, updatedAt),
                cancellationToken);

        if (affectedRows == 0)
        {
            await transaction.RollbackAsync(cancellationToken);
            var currentStatus = await _dbContext.Users
                .AsNoTracking()
                .Where(user => user.UserID == targetUserId)
                .Select(user => user.AccountStatus)
                .SingleOrDefaultAsync(cancellationToken);
            return currentStatus is null
                ? new RegistrationDecisionResult(
                    null,
                    RegistrationDecisionError.NotFound)
                : new RegistrationDecisionResult(
                    null,
                    RegistrationDecisionError.NotPending,
                    currentStatus);
        }

        _dbContext.AuditLogs.Add(new AuditLog
        {
            UserID = administratorId,
            Action = auditAction,
            EntityName = "User",
            EntityID = targetUserId,
            OldValues = JsonSerializer.Serialize(new { AccountStatus = PendingStatus }),
            NewValues = JsonSerializer.Serialize(new
            {
                AccountStatus = newStatus,
                IsActive = isActive
            }),
            IPAddress = ipAddress
        });
        await _dbContext.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);

        var approved = newStatus == "Approved";
        await _notificationService.CreateNotificationAsync(
            targetUserId,
            NotificationTypes.General,
            approved ? "Account approved" : "Account rejected",
            approved
                ? "Your CampusConnect account has been approved. You can now sign in."
                : "Your CampusConnect account registration was not approved. Please contact your university administrator.",
            null,
            cancellationToken);

        return new RegistrationDecisionResult(
            new RegistrationDecisionDto(targetUserId, newStatus, isActive, updatedAt),
            null);
    }

    public async Task<AssignRepresentativeResult> AssignRepresentativeAsync(
        long targetUserId,
        long departmentId,
        long administratorId,
        string? ipAddress,
        CancellationToken cancellationToken)
    {
        const string DepartmentRepresentativeRoleName = "DepartmentRepresentative";
        const string StudentRoleName = "Student";
        const string ApprovedStatus = "Approved";

        await using var transaction = await _dbContext.Database.BeginTransactionAsync(cancellationToken);

        var targetUser = await _dbContext.Users
            .Include(u => u.University)
            .Include(u => u.UserRoleUsers)
                .ThenInclude(ur => ur.Role)
            .SingleOrDefaultAsync(u => u.UserID == targetUserId, cancellationToken);

        if (targetUser is null)
        {
            await transaction.RollbackAsync(cancellationToken);
            return new AssignRepresentativeResult(null, AssignRepresentativeError.UserNotFound);
        }

        if (targetUser.AccountStatus != ApprovedStatus || !targetUser.IsActive)
        {
            await transaction.RollbackAsync(cancellationToken);
            return new AssignRepresentativeResult(null, AssignRepresentativeError.UserNotApproved);
        }

        var hasStudentRole = targetUser.UserRoleUsers.Any(ur => ur.Role.RoleName == StudentRoleName);
        if (!hasStudentRole)
        {
            await transaction.RollbackAsync(cancellationToken);
            return new AssignRepresentativeResult(null, AssignRepresentativeError.ConflictingRole);
        }

        var isAlreadyRepresentative = targetUser.UserRoleUsers.Any(ur => ur.Role.RoleName == DepartmentRepresentativeRoleName);
        if (isAlreadyRepresentative)
        {
            await transaction.RollbackAsync(cancellationToken);
            return new AssignRepresentativeResult(null, AssignRepresentativeError.AlreadyRepresentative);
        }

        var department = await _dbContext.Departments
            .AsNoTracking()
            .SingleOrDefaultAsync(d => d.DepartmentID == departmentId, cancellationToken);

        if (department is null)
        {
            await transaction.RollbackAsync(cancellationToken);
            return new AssignRepresentativeResult(null, AssignRepresentativeError.DepartmentNotFound);
        }

        if (!department.IsActive)
        {
            await transaction.RollbackAsync(cancellationToken);
            return new AssignRepresentativeResult(null, AssignRepresentativeError.DepartmentInactive);
        }

        if (department.UniversityID != targetUser.UniversityID)
        {
            await transaction.RollbackAsync(cancellationToken);
            return new AssignRepresentativeResult(null, AssignRepresentativeError.UniversityMismatch);
        }

        var representativeRole = await _dbContext.Roles
            .SingleOrDefaultAsync(r => r.RoleName == DepartmentRepresentativeRoleName, cancellationToken);

        if (representativeRole is null)
        {
            await transaction.RollbackAsync(cancellationToken);
            return new AssignRepresentativeResult(null, AssignRepresentativeError.ConflictingRole);
        }

        var updatedAt = DateTime.UtcNow;

        targetUser.DepartmentID = department.DepartmentID;
        targetUser.UpdatedAt = updatedAt;

        _dbContext.UserRoles.Add(new UserRole
        {
            UserID = targetUser.UserID,
            RoleID = representativeRole.RoleID,
            AssignedAt = updatedAt,
            AssignedBy = administratorId
        });

        _dbContext.AuditLogs.Add(new AuditLog
        {
            UserID = administratorId,
            Action = "AssignDepartmentRepresentative",
            EntityName = "User",
            EntityID = targetUser.UserID,
            OldValues = JsonSerializer.Serialize(new { DepartmentID = (long?)null, DepartmentRepresentativeRole = false }),
            NewValues = JsonSerializer.Serialize(new { DepartmentID = department.DepartmentID, DepartmentRepresentativeRole = true }),
            IPAddress = ipAddress
        });

        await _dbContext.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);

        return new AssignRepresentativeResult(
            new AssignRepresentativeResponse(
                targetUser.UserID,
                DepartmentRepresentativeRoleName,
                department.DepartmentID,
                department.DepartmentName,
                updatedAt),
            null);
    }

    public async Task<EligibleStudentsForRepresentativeResult> GetEligibleStudentsForRepresentativeAsync(
        CancellationToken cancellationToken)
    {
        const string StudentRoleName = "Student";
        const string DepartmentRepresentativeRoleName = "DepartmentRepresentative";
        const string ApprovedStatus = "Approved";

        var students = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.AccountStatus == ApprovedStatus
                && user.IsActive
                && user.UserRoleUsers.Any(userRole => userRole.Role.RoleName == StudentRoleName)
                && !user.UserRoleUsers.Any(userRole => userRole.Role.RoleName == DepartmentRepresentativeRoleName))
            .Include(user => user.Department)
            .OrderBy(user => user.FullName)
            .Select(user => new EligibleStudentForRepresentativeDto(
                user.UserID,
                user.FullName,
                user.Email,
                user.DepartmentID,
                user.Department == null ? null : user.Department.DepartmentName))
            .ToListAsync(cancellationToken);

        return new EligibleStudentsForRepresentativeResult(students);
    }
}
