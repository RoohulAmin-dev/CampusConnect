using System.Buffers.Binary;
using CampusConnect.API.Data;
using CampusConnect.API.DTOs.Users;
using CampusConnect.API.Entities;
using Microsoft.EntityFrameworkCore;

namespace CampusConnect.API.Services;

public sealed class UserService
{
    private const string ImageStorageKeyPrefix = "profile-images/";
    private const string ApprovedStatus = "Approved";
    private const string DefaultSkillProficiency = "Intermediate";
    public const int MaximumImageSizeBytes = 5 * 1024 * 1024;

    private readonly CampusConnectDbContext _dbContext;
    private readonly ILogger<UserService> _logger;
    private readonly string _imageStoragePath;

    public UserService(
        CampusConnectDbContext dbContext,
        IWebHostEnvironment hostEnvironment,
        ILogger<UserService> logger)
    {
        _dbContext = dbContext;
        _logger = logger;
        _imageStoragePath = Path.GetFullPath(Path.Combine(
            hostEnvironment.ContentRootPath,
            "App_Data",
            "ProfileImages"));
    }

    public async Task<UserProfileResponse?> GetCurrentUserAsync(
        long userId,
        CancellationToken cancellationToken)
    {
        var user = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == userId)
            .Select(user => new
            {
                user.UserID,
                user.FullName,
                user.Email,
                user.RegistrationNo,
                UniversityCode = user.University.UniversityCode,
                user.DepartmentID,
                user.ProfileImageUrl,
                Roles = user.UserRoleUsers
                    .Select(userRole => userRole.Role.RoleName)
                    .ToArray()
            })
            .SingleOrDefaultAsync(cancellationToken);

        return user is null
            ? null
            : new UserProfileResponse(
                user.UserID,
                user.FullName,
                user.Email,
                user.RegistrationNo,
                user.UniversityCode,
                user.DepartmentID,
                user.ProfileImageUrl is null
                    ? null
                    : BuildProfileImageUrl(user.UserID),
                user.Roles);
    }

    public async Task<PublicUserProfileResponse?> GetPublicProfileAsync(
        long requesterUserId,
        long targetUserId,
        CancellationToken cancellationToken)
    {
        var requesterUniversityId = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == requesterUserId)
            .Select(user => (long?)user.UniversityID)
            .SingleOrDefaultAsync(cancellationToken);

        if (requesterUniversityId is null)
        {
            return null;
        }

        var isVisible = await _dbContext.Users
            .AsNoTracking()
            .AnyAsync(
                user => user.UserID == targetUserId
                    && user.UniversityID == requesterUniversityId.Value
                    && user.IsActive
                    && user.AccountStatus == ApprovedStatus,
                cancellationToken);

        if (!isVisible)
        {
            return null;
        }

        return await FetchPublicProfileAsync(
            requesterUniversityId.Value,
            targetUserId,
            cancellationToken);
    }

    public async Task<ProfileUpdateResult> UpdateProfileAsync(
        long userId,
        UpdateUserProfileRequest request,
        CancellationToken cancellationToken)
    {
        List<int>? distinctSkillIds = null;
        if (request.SkillIDs is not null)
        {
            distinctSkillIds = request.SkillIDs.Distinct().ToList();
            if (distinctSkillIds.Count > 0)
            {
                var validSkillCount = await _dbContext.Skills
                    .AsNoTracking()
                    .CountAsync(
                        skill => distinctSkillIds.Contains(skill.SkillID) && skill.IsActive,
                        cancellationToken);
                if (validSkillCount != distinctSkillIds.Count)
                {
                    return new(null, ProfileUpdateError.InvalidSkills);
                }
            }
        }

        var user = await _dbContext.Users
            .Include(user => user.StudentProfile)
            .Include(user => user.StudentSkills)
            .SingleOrDefaultAsync(user => user.UserID == userId, cancellationToken);

        if (user is null)
        {
            return new(null, ProfileUpdateError.UserNotFound);
        }

        var profile = user.StudentProfile;
        if (profile is null)
        {
            profile = new StudentProfile
            {
                UserID = userId,
                CreatedAt = DateTime.UtcNow
            };
            _dbContext.StudentProfiles.Add(profile);
            user.StudentProfile = profile;
        }

        profile.Bio = TrimOrNull(request.Bio);
        profile.DegreeProgram = TrimOrNull(request.DegreeProgram);
        profile.Semester = request.Semester;
        profile.GraduationYear = request.GraduationYear;
        profile.UpdatedAt = DateTime.UtcNow;
        user.UpdatedAt = DateTime.UtcNow;

        if (distinctSkillIds is not null)
        {
            var desiredSkillIds = distinctSkillIds.ToHashSet();
            var toRemove = user.StudentSkills
                .Where(skill => !desiredSkillIds.Contains(skill.SkillID))
                .ToList();
            _dbContext.StudentSkills.RemoveRange(toRemove);
            foreach (var removed in toRemove)
            {
                user.StudentSkills.Remove(removed);
            }

            var existingSkillIds = user.StudentSkills
                .Select(skill => skill.SkillID)
                .ToHashSet();
            foreach (var skillId in distinctSkillIds)
            {
                if (!existingSkillIds.Contains(skillId))
                {
                    _dbContext.StudentSkills.Add(new StudentSkill
                    {
                        UserID = userId,
                        SkillID = skillId,
                        ProficiencyLevel = DefaultSkillProficiency,
                        CreatedAt = DateTime.UtcNow
                    });
                }
            }
        }

        await _dbContext.SaveChangesAsync(cancellationToken);

        var updated = await FetchPublicProfileAsync(
            user.UniversityID,
            userId,
            cancellationToken);
        return new(updated, null);
    }

    private async Task<PublicUserProfileResponse?> FetchPublicProfileAsync(
        long universityId,
        long userId,
        CancellationToken cancellationToken)
    {
        var user = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == userId && user.UniversityID == universityId)
            .Select(user => new
            {
                user.UserID,
                user.FullName,
                user.ProfileImageUrl,
                DepartmentName = user.Department != null
                    ? user.Department.DepartmentName
                    : null,
                UniversityName = user.University.UniversityName,
                DegreeProgram = user.StudentProfile != null
                    ? user.StudentProfile.DegreeProgram
                    : null,
                Semester = user.StudentProfile != null
                    ? user.StudentProfile.Semester
                    : null,
                GraduationYear = user.StudentProfile != null
                    ? user.StudentProfile.GraduationYear
                    : null,
                Bio = user.StudentProfile != null ? user.StudentProfile.Bio : null,
                Skills = user.StudentSkills
                    .Where(skill => skill.Skill.IsActive)
                    .Select(skill => skill.Skill.SkillName)
                    .ToArray()
            })
            .SingleOrDefaultAsync(cancellationToken);

        return user is null
            ? null
            : new PublicUserProfileResponse(
                user.UserID,
                user.FullName,
                user.ProfileImageUrl is null
                    ? null
                    : BuildProfileImageUrl(user.UserID),
                user.DepartmentName,
                user.UniversityName,
                user.DegreeProgram,
                user.Semester,
                user.GraduationYear,
                user.Bio,
                user.Skills.OrderBy(skill => skill, StringComparer.Ordinal).ToArray());
    }

    private static string? TrimOrNull(string? value)
    {
        var trimmed = value?.Trim();
        return string.IsNullOrEmpty(trimmed) ? null : trimmed;
    }

    public async Task<ProfileImageUploadResult> UploadProfileImageAsync(
        long userId,
        IFormFile file,
        CancellationToken cancellationToken)
    {
        var user = await _dbContext.Users
            .SingleOrDefaultAsync(user => user.UserID == userId, cancellationToken);

        if (user is null)
        {
            return new(null, ProfileImageUploadError.UserNotFound);
        }

        var (imageBytes, format, readError) = await ReadAndValidateImageAsync(
            file,
            cancellationToken);
        if (readError is not null)
        {
            return new(null, readError);
        }

        var fileName = $"{Guid.NewGuid():N}.{format!.Extension}";
        var filePath = Path.Combine(_imageStoragePath, fileName);
        var storageKey = ImageStorageKeyPrefix + fileName;
        Directory.CreateDirectory(_imageStoragePath);

        var previousStorageKey = user.ProfileImageUrl;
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

            user.ProfileImageUrl = storageKey;
            user.UpdatedAt = DateTime.UtcNow;
            await _dbContext.SaveChangesAsync(cancellationToken);
            imageSaved = true;
        }
        finally
        {
            if (fileCreated && !imageSaved)
            {
                TryDeleteImageFile(filePath);
            }
        }

        // The new image is persisted; only now remove the replaced file.
        if (!string.Equals(previousStorageKey, storageKey, StringComparison.Ordinal)
            && previousStorageKey is not null
            && TryResolveImagePath(previousStorageKey, out var previousFilePath, out _))
        {
            TryDeleteImageFile(previousFilePath);
        }

        var profile = await GetCurrentUserAsync(userId, cancellationToken);
        return new(profile, null);
    }

    public async Task<ProfileImageUploadError?> ValidateProfileImageAsync(
        IFormFile file,
        CancellationToken cancellationToken)
    {
        var (_, _, error) = await ReadAndValidateImageAsync(file, cancellationToken);
        return error;
    }

    private static async Task<(byte[] Bytes, ProfileImageFormat? Format, ProfileImageUploadError? Error)>
        ReadAndValidateImageAsync(IFormFile file, CancellationToken cancellationToken)
    {
        if (file.Length > MaximumImageSizeBytes)
        {
            return (Array.Empty<byte>(), null, ProfileImageUploadError.FileTooLarge);
        }

        await using var input = file.OpenReadStream();
        using var buffer = new MemoryStream((int)Math.Min(file.Length, MaximumImageSizeBytes));
        var readBuffer = new byte[81920];

        while (true)
        {
            var bytesRead = await input.ReadAsync(readBuffer.AsMemory(), cancellationToken);
            if (bytesRead == 0)
            {
                break;
            }

            if (buffer.Length + bytesRead > MaximumImageSizeBytes)
            {
                return (Array.Empty<byte>(), null, ProfileImageUploadError.FileTooLarge);
            }

            await buffer.WriteAsync(readBuffer.AsMemory(0, bytesRead), cancellationToken);
        }

        var imageBytes = buffer.ToArray();
        var format = DetectImageFormat(imageBytes);
        if (format is null)
        {
            return (imageBytes, null, ProfileImageUploadError.InvalidImage);
        }

        return (imageBytes, format, null);
    }

    public async Task<ProfileImageContent?> GetProfileImageContentAsync(
        long requesterUserId,
        long targetUserId,
        CancellationToken cancellationToken)
    {
        var requesterUniversityId = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == requesterUserId)
            .Select(user => (long?)user.UniversityID)
            .SingleOrDefaultAsync(cancellationToken);

        if (requesterUniversityId is null)
        {
            return null;
        }

        var storageKey = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == targetUserId
                && user.UniversityID == requesterUniversityId.Value
                && user.ProfileImageUrl != null)
            .Select(user => user.ProfileImageUrl)
            .SingleOrDefaultAsync(cancellationToken);

        if (storageKey is null)
        {
            return null;
        }

        if (!TryResolveImagePath(storageKey, out var filePath, out var contentType)
            || !File.Exists(filePath))
        {
            _logger.LogWarning(
                "Profile image for user {UserID} has an unsupported storage key.",
                targetUserId);
            return null;
        }

        var content = await File.ReadAllBytesAsync(filePath, cancellationToken);
        return new ProfileImageContent(content, contentType);
    }

    private static string BuildProfileImageUrl(long userId) =>
        $"/api/users/{userId}/profile-image";

    // Image content validation mirrors MarketplaceService: structural
    // magic-byte checks for JPEG, PNG and WebP (never extension/MIME only).
    private static ProfileImageFormat? DetectImageFormat(ReadOnlySpan<byte> content)
    {
        if (IsPng(content))
        {
            return new ProfileImageFormat("png", "image/png");
        }

        if (IsJpeg(content))
        {
            return new ProfileImageFormat("jpg", "image/jpeg");
        }

        if (IsWebP(content))
        {
            return new ProfileImageFormat("webp", "image/webp");
        }

        return null;
    }

    private static bool IsPng(ReadOnlySpan<byte> content)
    {
        ReadOnlySpan<byte> signature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
        if (content.Length < 45 || !content[..8].SequenceEqual(signature))
        {
            return false;
        }

        var position = 8;
        var hasHeader = false;
        var hasImageData = false;

        while (position <= content.Length - 12)
        {
            var chunkLength = BinaryPrimitives.ReadUInt32BigEndian(content.Slice(position, 4));
            if (chunkLength > content.Length - position - 12)
            {
                return false;
            }

            var chunkType = content.Slice(position + 4, 4);
            if (!hasHeader)
            {
                if (!chunkType.SequenceEqual("IHDR"u8) || chunkLength != 13)
                {
                    return false;
                }

                var width = BinaryPrimitives.ReadUInt32BigEndian(content.Slice(position + 8, 4));
                var height = BinaryPrimitives.ReadUInt32BigEndian(content.Slice(position + 12, 4));
                if (width == 0 || height == 0)
                {
                    return false;
                }

                hasHeader = true;
            }
            else if (chunkType.SequenceEqual("IHDR"u8))
            {
                return false;
            }

            if (chunkType.SequenceEqual("IDAT"u8))
            {
                hasImageData = chunkLength > 0;
            }

            if (chunkType.SequenceEqual("IEND"u8))
            {
                return chunkLength == 0
                    && hasHeader
                    && hasImageData
                    && position + 12 == content.Length;
            }

            position += checked((int)chunkLength) + 12;
        }

        return false;
    }

    private static bool IsJpeg(ReadOnlySpan<byte> content)
    {
        if (content.Length < 4
            || content[0] != 0xFF
            || content[1] != 0xD8
            || content[^2] != 0xFF
            || content[^1] != 0xD9)
        {
            return false;
        }

        var position = 2;
        var hasFrame = false;

        while (position < content.Length - 2)
        {
            if (content[position++] != 0xFF)
            {
                return false;
            }

            while (position < content.Length && content[position] == 0xFF)
            {
                position++;
            }

            if (position >= content.Length)
            {
                return false;
            }

            var marker = content[position++];
            if (marker == 0xDA)
            {
                if (position + 2 > content.Length - 2)
                {
                    return false;
                }

                var scanLength = BinaryPrimitives.ReadUInt16BigEndian(content.Slice(position, 2));
                return hasFrame
                    && scanLength >= 6
                    && position + scanLength < content.Length - 2;
            }

            if (marker == 0xD9)
            {
                return false;
            }

            if (marker == 0xD8)
            {
                return false;
            }

            if (marker == 0x01 || marker is >= 0xD0 and <= 0xD7)
            {
                continue;
            }

            if (position + 2 > content.Length - 2)
            {
                return false;
            }

            var segmentLength = BinaryPrimitives.ReadUInt16BigEndian(content.Slice(position, 2));
            if (segmentLength < 2 || position + segmentLength > content.Length - 2)
            {
                return false;
            }

            if (IsJpegStartOfFrame(marker))
            {
                if (segmentLength < 8)
                {
                    return false;
                }

                var height = BinaryPrimitives.ReadUInt16BigEndian(content.Slice(position + 3, 2));
                var width = BinaryPrimitives.ReadUInt16BigEndian(content.Slice(position + 5, 2));
                if (height == 0 || width == 0)
                {
                    return false;
                }

                hasFrame = true;
            }

            position += segmentLength;
        }

        return false;
    }

    private static bool IsJpegStartOfFrame(byte marker)
    {
        return marker is 0xC0 or 0xC1 or 0xC2 or 0xC3
            or 0xC5 or 0xC6 or 0xC7
            or 0xC9 or 0xCA or 0xCB
            or 0xCD or 0xCE or 0xCF;
    }

    private static bool IsWebP(ReadOnlySpan<byte> content)
    {
        if (content.Length < 30
            || !content[..4].SequenceEqual("RIFF"u8)
            || !content.Slice(8, 4).SequenceEqual("WEBP"u8)
            || BinaryPrimitives.ReadUInt32LittleEndian(content.Slice(4, 4)) != content.Length - 8)
        {
            return false;
        }

        var chunkType = content.Slice(12, 4);
        var chunkLength = BinaryPrimitives.ReadUInt32LittleEndian(content.Slice(16, 4));
        if (chunkLength > content.Length - 20)
        {
            return false;
        }

        return (chunkType.SequenceEqual("VP8 "u8) && chunkLength >= 10)
            || (chunkType.SequenceEqual("VP8L"u8) && chunkLength >= 5)
            || (chunkType.SequenceEqual("VP8X"u8) && chunkLength >= 10);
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
            _logger.LogError(exception, "Failed to clean up an unreferenced profile image file.");
        }
        catch (UnauthorizedAccessException exception)
        {
            _logger.LogError(exception, "Failed to clean up an unreferenced profile image file.");
        }
    }

    private sealed record ProfileImageFormat(string Extension, string ContentType);
}

public enum ProfileImageUploadError
{
    UserNotFound,
    FileTooLarge,
    InvalidImage
}

public sealed record ProfileImageUploadResult(
    UserProfileResponse? Profile,
    ProfileImageUploadError? Error);

public sealed record ProfileImageContent(
    byte[] Content,
    string ContentType);

public enum ProfileUpdateError
{
    UserNotFound,
    InvalidSkills
}

public sealed record ProfileUpdateResult(
    PublicUserProfileResponse? Profile,
    ProfileUpdateError? Error);
