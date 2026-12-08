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

public sealed class AdministratorApprovalService
{
    private const string PendingStatus = "Pending";
    private const string AdministratorRoleName = "Administrator";
    private const string StudentRoleName = "Student";

    private readonly CampusConnectDbContext _dbContext;

    public AdministratorApprovalService(CampusConnectDbContext dbContext)
    {
        _dbContext = dbContext;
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

        return new RegistrationDecisionResult(
            new RegistrationDecisionDto(targetUserId, newStatus, isActive, updatedAt),
            null);
    }
}
