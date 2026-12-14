using CampusConnect.API.Data;
using CampusConnect.API.DTOs.Complaints;
using CampusConnect.API.Entities;
using Microsoft.EntityFrameworkCore;

namespace CampusConnect.API.Services;

public sealed class ComplaintService
{
    private const string DepartmentRepresentativeRoleName = "DepartmentRepresentative";
    private const string ApprovedStatus = "Approved";

    private static readonly string[] AllowedCategories =
    [
        "Other",
        "Administration",
        "Hostel",
        "Library",
        "Classroom",
        "Water",
        "Electricity",
        "IT"
    ];

    private static readonly string[] AllowedStatuses =
    [
        "Submitted",
        "UnderReview",
        "Assigned",
        "InProgress",
        "Resolved",
        "Closed"
    ];

    private readonly CampusConnectDbContext _dbContext;
    private readonly NotificationService _notificationService;

    public ComplaintService(
        CampusConnectDbContext dbContext,
        NotificationService notificationService)
    {
        _dbContext = dbContext;
        _notificationService = notificationService;
    }

    public async Task<ComplaintSubmissionResult> SubmitComplaintAsync(
        long userId,
        SubmitComplaintRequest request,
        CancellationToken cancellationToken)
    {
        if (!AllowedCategories.Contains(request.Category, StringComparer.Ordinal))
        {
            return new ComplaintSubmissionResult(
                null,
                ComplaintSubmissionError.InvalidCategory);
        }

        var universityId = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == userId)
            .Select(user => (long?)user.UniversityID)
            .SingleOrDefaultAsync(cancellationToken);

        if (universityId is null)
        {
            return new ComplaintSubmissionResult(
                null,
                ComplaintSubmissionError.StudentNotFound);
        }

        var departmentName = await _dbContext.Departments
            .AsNoTracking()
            .Where(department =>
                department.DepartmentID == request.DepartmentID
                && department.UniversityID == universityId.Value
                && department.IsActive)
            .Select(department => department.DepartmentName)
            .SingleOrDefaultAsync(cancellationToken);

        if (departmentName is null)
        {
            return new ComplaintSubmissionResult(
                null,
                ComplaintSubmissionError.DepartmentUnavailable);
        }

        var complaint = new Complaint
        {
            UserID = userId,
            DepartmentID = request.DepartmentID,
            Title = request.Title.Trim(),
            Description = request.Description.Trim(),
            Category = request.Category,
            Priority = "Normal",
            Status = "Submitted"
        };

        _dbContext.Complaints.Add(complaint);
        await _dbContext.SaveChangesAsync(cancellationToken);

        return new ComplaintSubmissionResult(
            new ComplaintResponseDto(
                complaint.ComplaintID,
                complaint.DepartmentID,
                departmentName,
                complaint.Title,
                complaint.Description,
                complaint.Category,
                complaint.Priority,
                complaint.Status,
                complaint.CreatedAt),
            null);
    }

    public async Task<IReadOnlyList<ComplaintResponseDto>> GetMyComplaintsAsync(
        long userId,
        CancellationToken cancellationToken)
    {
        return await _dbContext.Complaints
            .AsNoTracking()
            .Where(complaint => complaint.UserID == userId)
            .OrderByDescending(complaint => complaint.CreatedAt)
            .ThenByDescending(complaint => complaint.ComplaintID)
            .Select(complaint => new ComplaintResponseDto(
                complaint.ComplaintID,
                complaint.DepartmentID,
                complaint.Department.DepartmentName,
                complaint.Title,
                complaint.Description,
                complaint.Category,
                complaint.Priority,
                complaint.Status,
                complaint.CreatedAt))
            .ToListAsync(cancellationToken);
    }

    public async Task<ComplaintDetailsDto?> GetStudentComplaintDetailsAsync(
        long complaintId,
        long userId,
        string universityCode,
        CancellationToken cancellationToken)
    {
        return await _dbContext.Complaints
            .AsNoTracking()
            .AsSplitQuery()
            .Where(complaint =>
                complaint.ComplaintID == complaintId
                && complaint.UserID == userId
                && complaint.User.University.UniversityCode == universityCode)
            .Select(complaint => new ComplaintDetailsDto(
                complaint.ComplaintID,
                complaint.Title,
                complaint.Description,
                complaint.Category,
                complaint.Status,
                complaint.Priority,
                complaint.Department.DepartmentName,
                complaint.CreatedAt,
                complaint.UpdatedAt,
                complaint.ComplaintHistories
                    .OrderBy(history => history.ChangedAt)
                    .ThenBy(history => history.HistoryID)
                    .Select(history => new ComplaintStatusHistoryDto(
                        history.HistoryID,
                        history.PreviousStatus,
                        history.NewStatus,
                        history.Remarks,
                        history.ChangedAt,
                        history.ChangedByUser.FullName))
                    .ToList(),
                complaint.ComplaintResponses
                    .OrderBy(response => response.CreatedAt)
                    .ThenBy(response => response.ResponseID)
                    .Select(response => new OfficialComplaintResponseDto(
                        response.ResponseID,
                        response.ComplaintID,
                        response.ResponseText,
                        response.User.FullName,
                        response.CreatedAt))
                    .ToList()))
            .SingleOrDefaultAsync(cancellationToken);
    }

    public static string GetInvalidCategoryMessage()
    {
        return $"Category must exactly match one of the following: {string.Join(", ", AllowedCategories)}.";
    }

    public async Task<ComplaintWorkflowResult<IReadOnlyList<DepartmentComplaintDto>>> GetDepartmentComplaintsAsync(
        long userId,
        CancellationToken cancellationToken)
    {
        var representative = await GetDepartmentRepresentativeAsync(userId, cancellationToken);
        if (representative is null)
        {
            return new(null, ComplaintWorkflowError.Forbidden);
        }

        var complaints = await _dbContext.Complaints
            .AsNoTracking()
            .Where(complaint => complaint.DepartmentID == representative.DepartmentID)
            .OrderByDescending(complaint => complaint.CreatedAt)
            .ThenByDescending(complaint => complaint.ComplaintID)
            .Select(complaint => new DepartmentComplaintDto(
                complaint.ComplaintID,
                complaint.User.FullName,
                complaint.Title,
                complaint.Description,
                complaint.Category,
                complaint.Priority,
                complaint.Status,
                complaint.CreatedAt))
            .ToListAsync(cancellationToken);

        return new(complaints, null);
    }

    public async Task<ComplaintWorkflowResult<ComplaintStatusUpdateDto>> UpdateComplaintStatusAsync(
        long complaintId,
        long userId,
        UpdateComplaintStatusRequest request,
        CancellationToken cancellationToken)
    {
        if (!AllowedStatuses.Contains(request.Status, StringComparer.Ordinal))
        {
            return new(null, ComplaintWorkflowError.InvalidStatus);
        }

        var representative = await GetDepartmentRepresentativeAsync(userId, cancellationToken);
        if (representative is null)
        {
            return new(null, ComplaintWorkflowError.Forbidden);
        }

        var complaint = await _dbContext.Complaints
            .SingleOrDefaultAsync(item => item.ComplaintID == complaintId, cancellationToken);

        if (complaint is null)
        {
            return new(null, ComplaintWorkflowError.ComplaintNotFound);
        }

        if (complaint.DepartmentID != representative.DepartmentID)
        {
            return new(null, ComplaintWorkflowError.Forbidden);
        }

        if (string.Equals(complaint.Status, request.Status, StringComparison.Ordinal))
        {
            return new(null, ComplaintWorkflowError.StatusUnchanged);
        }

        var previousStatus = complaint.Status;
        var updatedAt = DateTime.UtcNow;
        complaint.Status = request.Status;
        complaint.UpdatedAt = updatedAt;

        if (request.Status == "Assigned" && complaint.AssignedToUserID is null)
        {
            complaint.AssignedToUserID = representative.UserID;
        }

        _dbContext.ComplaintHistories.Add(new ComplaintHistory
        {
            ComplaintID = complaint.ComplaintID,
            ChangedByUserID = representative.UserID,
            PreviousStatus = previousStatus,
            NewStatus = request.Status,
            Remarks = string.IsNullOrWhiteSpace(request.Remarks)
                ? null
                : request.Remarks.Trim()
        });

        await _dbContext.SaveChangesAsync(cancellationToken);

        await _notificationService.CreateNotificationAsync(
            complaint.UserID,
            NotificationTypes.ComplaintUpdate,
            "Complaint status updated",
            $"Your complaint status changed from {previousStatus} to {complaint.Status}.",
            complaint.ComplaintID,
            cancellationToken);

        return new(
            new ComplaintStatusUpdateDto(
                complaint.ComplaintID,
                previousStatus,
                complaint.Status,
                complaint.AssignedToUserID,
                updatedAt),
            null);
    }

    public async Task<ComplaintWorkflowResult<OfficialComplaintResponseDto>> CreateOfficialResponseAsync(
        long complaintId,
        long userId,
        CreateOfficialComplaintResponseRequest request,
        CancellationToken cancellationToken)
    {
        var representative = await GetDepartmentRepresentativeAsync(userId, cancellationToken);
        if (representative is null)
        {
            return new(null, ComplaintWorkflowError.Forbidden);
        }

        if (string.IsNullOrWhiteSpace(request.ResponseText))
        {
            return new(null, ComplaintWorkflowError.InvalidResponse);
        }

        var responseText = request.ResponseText.Trim();
        if (responseText.Length > 2000)
        {
            return new(null, ComplaintWorkflowError.InvalidResponse);
        }

        var complaint = await _dbContext.Complaints
            .AsNoTracking()
            .Where(item => item.ComplaintID == complaintId)
            .Select(item => new { item.ComplaintID, item.UserID, item.DepartmentID })
            .SingleOrDefaultAsync(cancellationToken);

        if (complaint is null)
        {
            return new(null, ComplaintWorkflowError.ComplaintNotFound);
        }

        if (complaint.DepartmentID != representative.DepartmentID)
        {
            return new(null, ComplaintWorkflowError.Forbidden);
        }

        var response = new ComplaintResponse
        {
            ComplaintID = complaint.ComplaintID,
            UserID = representative.UserID,
            ResponseText = responseText
        };

        _dbContext.ComplaintResponses.Add(response);
        await _dbContext.SaveChangesAsync(cancellationToken);

        await _notificationService.CreateNotificationAsync(
            complaint.UserID,
            NotificationTypes.ComplaintUpdate,
            "New official response",
            "An official response was added to your complaint.",
            complaint.ComplaintID,
            cancellationToken);

        return new(
            new OfficialComplaintResponseDto(
                response.ResponseID,
                response.ComplaintID,
                response.ResponseText,
                representative.FullName,
                response.CreatedAt),
            null);
    }

    public static string GetInvalidStatusMessage()
    {
        return $"Status must exactly match one of the following: {string.Join(", ", AllowedStatuses)}.";
    }

    private async Task<DepartmentRepresentative?> GetDepartmentRepresentativeAsync(
        long userId,
        CancellationToken cancellationToken)
    {
        var user = await _dbContext.Users
            .AsNoTracking()
            .Where(item => item.UserID == userId)
            .Select(item => new
            {
                item.UserID,
                item.DepartmentID,
                item.FullName,
                item.AccountStatus,
                item.IsActive,
                HasRepresentativeRole = item.UserRoleUsers.Any(userRole =>
                    userRole.Role.RoleName == DepartmentRepresentativeRoleName)
            })
            .SingleOrDefaultAsync(cancellationToken);

        if (user is null
            || user.DepartmentID is null
            || !user.IsActive
            || !string.Equals(user.AccountStatus, ApprovedStatus, StringComparison.OrdinalIgnoreCase)
            || !user.HasRepresentativeRole)
        {
            return null;
        }

        return new DepartmentRepresentative(user.UserID, user.DepartmentID.Value, user.FullName);
    }

    private sealed record DepartmentRepresentative(long UserID, long DepartmentID, string FullName);
}

public enum ComplaintSubmissionError
{
    StudentNotFound,
    DepartmentUnavailable,
    InvalidCategory
}

public sealed record ComplaintSubmissionResult(
    ComplaintResponseDto? Complaint,
    ComplaintSubmissionError? Error);

public enum ComplaintWorkflowError
{
    Forbidden,
    ComplaintNotFound,
    InvalidStatus,
    StatusUnchanged,
    InvalidResponse
}

public sealed record ComplaintWorkflowResult<T>(
    T? Value,
    ComplaintWorkflowError? Error)
    where T : class;