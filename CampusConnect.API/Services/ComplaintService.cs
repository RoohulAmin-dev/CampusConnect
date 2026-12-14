using CampusConnect.API.Data;
using CampusConnect.API.DTOs.Complaints;
using CampusConnect.API.Entities;
using Microsoft.EntityFrameworkCore;

namespace CampusConnect.API.Services;

public sealed class ComplaintService
{
    private const string DepartmentRepresentativeRoleName = "DepartmentRepresentative";
    private const string ApprovedStatus = "Approved";
    private const string ImageStorageKeyPrefix = "complaint-evidence/";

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
    private readonly UserService _userService;
    private readonly ILogger<ComplaintService> _logger;
    private readonly string _imageStoragePath;

    public ComplaintService(
        CampusConnectDbContext dbContext,
        NotificationService notificationService,
        UserService userService,
        IWebHostEnvironment hostEnvironment,
        ILogger<ComplaintService> logger)
    {
        _dbContext = dbContext;
        _notificationService = notificationService;
        _userService = userService;
        _logger = logger;
        _imageStoragePath = Path.GetFullPath(Path.Combine(
            hostEnvironment.ContentRootPath,
            "App_Data",
            "ComplaintEvidence"));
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
        var details = await _dbContext.Complaints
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
                    .ToList(),
                complaint.ComplaintAttachments
                    .Where(attachment => attachment.FileUrl.StartsWith(ImageStorageKeyPrefix))
                    .OrderBy(attachment => attachment.CreatedAt)
                    .ThenBy(attachment => attachment.AttachmentID)
                    .Select(attachment => new ComplaintAttachmentDto(
                        attachment.AttachmentID,
                        string.Empty,
                        attachment.FileType,
                        attachment.CreatedAt))
                    .ToList()))
            .SingleOrDefaultAsync(cancellationToken);

        if (details is null)
        {
            return null;
        }

        return details with
        {
            Attachments = details.Attachments
                .Select(attachment => attachment with
                {
                    ImageUrl = BuildEvidenceImageUrl(details.ComplaintID, attachment.AttachmentID)
                })
                .ToList()
        };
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
                complaint.CreatedAt,
                complaint.ComplaintAttachments
                    .Where(attachment => attachment.FileUrl.StartsWith(ImageStorageKeyPrefix))
                    .OrderBy(attachment => attachment.CreatedAt)
                    .ThenBy(attachment => attachment.AttachmentID)
                    .Select(attachment => new ComplaintAttachmentDto(
                        attachment.AttachmentID,
                        string.Empty,
                        attachment.FileType,
                        attachment.CreatedAt))
                    .ToList()))
            .ToListAsync(cancellationToken);

        return new(
            complaints
                .Select(complaint => complaint with
                {
                    Attachments = complaint.Attachments
                        .Select(attachment => attachment with
                        {
                            ImageUrl = BuildEvidenceImageUrl(complaint.ComplaintID, attachment.AttachmentID)
                        })
                        .ToList()
                })
                .ToList(),
            null);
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

    public async Task<ComplaintEvidenceUploadResult> UploadEvidenceImageAsync(
        long userId,
        long complaintId,
        IFormFile file,
        CancellationToken cancellationToken)
    {
        var complaintExists = await _dbContext.Complaints
            .AsNoTracking()
            .AnyAsync(complaint =>
                complaint.ComplaintID == complaintId
                && complaint.UserID == userId,
                cancellationToken);

        if (!complaintExists)
        {
            return new(null, ComplaintEvidenceUploadError.ComplaintNotFound);
        }

        var validationError = await _userService.ValidateProfileImageAsync(
            file,
            cancellationToken);

        if (validationError == ProfileImageUploadError.FileTooLarge)
        {
            return new(null, ComplaintEvidenceUploadError.FileTooLarge);
        }

        if (validationError is not null)
        {
            return new(null, ComplaintEvidenceUploadError.InvalidImage);
        }

        await using var input = file.OpenReadStream();
        using var buffer = new MemoryStream(
            (int)Math.Min(file.Length, UserService.MaximumImageSizeBytes));
        await input.CopyToAsync(buffer, cancellationToken);
        var imageBytes = buffer.ToArray();

        var format = DetectImageFormat(imageBytes);
        if (format is null)
        {
            return new(null, ComplaintEvidenceUploadError.InvalidImage);
        }

        var fileName = $"{Guid.NewGuid():N}.{format.Extension}";
        var filePath = Path.Combine(_imageStoragePath, fileName);
        var storageKey = ImageStorageKeyPrefix + fileName;
        Directory.CreateDirectory(_imageStoragePath);

        var fileCreated = false;
        var imageSaved = false;
        try
        {
            await using (var output = new FileStream(
                filePath,
                FileMode.CreateNew,
                FileAccess.Write,
                FileShare.None,
                81920,
                FileOptions.Asynchronous | FileOptions.SequentialScan))
            {
                fileCreated = true;
                await output.WriteAsync(imageBytes.AsMemory(), cancellationToken);
            }

            var attachment = new ComplaintAttachment
            {
                ComplaintID = complaintId,
                FileUrl = storageKey,
                FileType = format.ContentType
            };
            _dbContext.ComplaintAttachments.Add(attachment);
            await _dbContext.SaveChangesAsync(cancellationToken);
            imageSaved = true;

            return new(
                new ComplaintAttachmentDto(
                    attachment.AttachmentID,
                    BuildEvidenceImageUrl(complaintId, attachment.AttachmentID),
                    attachment.FileType,
                    attachment.CreatedAt),
                null);
        }
        finally
        {
            if (fileCreated && !imageSaved)
            {
                TryDeleteImageFile(filePath);
            }
        }
    }

    public async Task<ComplaintEvidenceContent?> GetEvidenceImageContentAsync(
        long userId,
        long complaintId,
        long attachmentId,
        CancellationToken cancellationToken)
    {
        var requesterUniversityId = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == userId)
            .Select(user => (long?)user.UniversityID)
            .SingleOrDefaultAsync(cancellationToken);

        if (requesterUniversityId is null)
        {
            return null;
        }

        var complaint = await _dbContext.Complaints
            .AsNoTracking()
            .Where(item => item.ComplaintID == complaintId)
            .Select(item => new
            {
                item.UserID,
                item.DepartmentID,
                OwnerUniversityID = item.User.UniversityID
            })
            .SingleOrDefaultAsync(cancellationToken);

        if (complaint is null
            || complaint.OwnerUniversityID != requesterUniversityId.Value)
        {
            return null;
        }

        var isOwner = complaint.UserID == userId;
        var isDepartmentRepresentative = false;
        if (!isOwner)
        {
            var representative = await GetDepartmentRepresentativeAsync(
                userId,
                cancellationToken);
            isDepartmentRepresentative = representative is not null
                && representative.DepartmentID == complaint.DepartmentID;
        }

        if (!isOwner && !isDepartmentRepresentative)
        {
            return null;
        }

        var storageKey = await _dbContext.ComplaintAttachments
            .AsNoTracking()
            .Where(attachment =>
                attachment.AttachmentID == attachmentId
                && attachment.ComplaintID == complaintId
                && attachment.FileUrl.StartsWith(ImageStorageKeyPrefix))
            .Select(attachment => attachment.FileUrl)
            .SingleOrDefaultAsync(cancellationToken);

        if (storageKey is null)
        {
            return null;
        }

        if (!TryResolveImagePath(storageKey, out var filePath, out var contentType)
            || !File.Exists(filePath))
        {
            _logger.LogWarning(
                "Complaint evidence image {AttachmentID} for complaint {ComplaintID} has an unsupported storage key.",
                attachmentId,
                complaintId);
            return null;
        }

        var content = await File.ReadAllBytesAsync(filePath, cancellationToken);
        return new ComplaintEvidenceContent(content, contentType);
    }

    private static string BuildEvidenceImageUrl(long complaintId, long attachmentId)
    {
        return $"/api/complaints/{complaintId}/evidence-images/{attachmentId}";
    }

    private static ComplaintEvidenceImageFormat? DetectImageFormat(ReadOnlySpan<byte> content)
    {
        ReadOnlySpan<byte> pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
        if (content.Length >= pngSignature.Length
            && content[..pngSignature.Length].SequenceEqual(pngSignature))
        {
            return new ComplaintEvidenceImageFormat("png", "image/png");
        }

        if (content.Length >= 3
            && content[0] == 0xFF
            && content[1] == 0xD8
            && content[2] == 0xFF)
        {
            return new ComplaintEvidenceImageFormat("jpg", "image/jpeg");
        }

        if (content.Length >= 12
            && content[..4].SequenceEqual("RIFF"u8)
            && content.Slice(8, 4).SequenceEqual("WEBP"u8))
        {
            return new ComplaintEvidenceImageFormat("webp", "image/webp");
        }

        return null;
    }

    private bool TryResolveImagePath(
        string storageKey,
        out string filePath,
        out string contentType)
    {
        filePath = string.Empty;
        contentType = string.Empty;

        if (!storageKey.StartsWith(ImageStorageKeyPrefix, StringComparison.Ordinal))
        {
            return false;
        }

        var fileName = storageKey[ImageStorageKeyPrefix.Length..];
        if (fileName.Contains('/') || fileName.Contains('\\'))
        {
            return false;
        }

        var extension = Path.GetExtension(fileName);
        var contentTypeForExtension = extension switch
        {
            ".jpg" => "image/jpeg",
            ".png" => "image/png",
            ".webp" => "image/webp",
            _ => null
        };

        if (contentTypeForExtension is null
            || !Guid.TryParseExact(Path.GetFileNameWithoutExtension(fileName), "N", out _))
        {
            return false;
        }

        var rootPath = Path.GetFullPath(_imageStoragePath);
        var candidatePath = Path.GetFullPath(Path.Combine(rootPath, fileName));
        var rootPrefix = rootPath.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar)
            + Path.DirectorySeparatorChar;
        var comparison = OperatingSystem.IsWindows()
            ? StringComparison.OrdinalIgnoreCase
            : StringComparison.Ordinal;

        if (!candidatePath.StartsWith(rootPrefix, comparison))
        {
            return false;
        }

        filePath = candidatePath;
        contentType = contentTypeForExtension;
        return true;
    }

    private void TryDeleteImageFile(string filePath)
    {
        try
        {
            File.Delete(filePath);
        }
        catch (IOException exception)
        {
            _logger.LogError(exception, "Failed to clean up an unreferenced complaint evidence image file.");
        }
        catch (UnauthorizedAccessException exception)
        {
            _logger.LogError(exception, "Failed to clean up an unreferenced complaint evidence image file.");
        }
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

    private sealed record ComplaintEvidenceImageFormat(string Extension, string ContentType);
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

public enum ComplaintEvidenceUploadError
{
    ComplaintNotFound,
    FileTooLarge,
    InvalidImage
}

public sealed record ComplaintEvidenceUploadResult(
    ComplaintAttachmentDto? Attachment,
    ComplaintEvidenceUploadError? Error);

public sealed record ComplaintEvidenceContent(
    byte[] Content,
    string ContentType);