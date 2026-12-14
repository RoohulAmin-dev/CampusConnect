using System.Buffers.Binary;
using CampusConnect.API.Data;
using CampusConnect.API.DTOs.Marketplace;
using CampusConnect.API.Entities;
using Microsoft.EntityFrameworkCore;

namespace CampusConnect.API.Services;

public sealed class MarketplaceService
{
    private const string StudentRoleName = "Student";
    private const string ApprovedStatus = "Approved";
    private const string AvailableStatus = "Available";
    private const string RemovedStatus = "Removed";
    private const string ImageStorageKeyPrefix = "marketplace-images/";
    private const decimal MaximumPrice = 9999999999.99m;
    public const int MaximumImageSizeBytes = 5 * 1024 * 1024;

    private static readonly string[] AllowedConditions =
    [
        "New",
        "LikeNew",
        "Good",
        "Fair",
        "Poor"
    ];

    private static readonly string[] AllowedStatuses =
    [
        "Available",
        "Reserved",
        "Sold",
        "Removed"
    ];

    private readonly CampusConnectDbContext _dbContext;
    private readonly NotificationService _notificationService;
    private readonly ILogger<MarketplaceService> _logger;
    private readonly string _imageStoragePath;

    public MarketplaceService(
        CampusConnectDbContext dbContext,
        NotificationService notificationService,
        IWebHostEnvironment hostEnvironment,
        ILogger<MarketplaceService> logger)
    {
        _dbContext = dbContext;
        _notificationService = notificationService;
        _logger = logger;
        _imageStoragePath = Path.GetFullPath(Path.Combine(
            hostEnvironment.ContentRootPath,
            "App_Data",
            "MarketplaceImages"));
    }

    public async Task<IReadOnlyList<MarketplaceCategoryDto>> GetCategoriesAsync(
        CancellationToken cancellationToken)
    {
        return await _dbContext.MarketplaceCategories
            .AsNoTracking()
            .Where(category => category.IsActive)
            .OrderBy(category => category.CategoryName)
            .ThenBy(category => category.CategoryID)
            .Select(category => new MarketplaceCategoryDto(
                category.CategoryID,
                category.CategoryName))
            .ToListAsync(cancellationToken);
    }

    public async Task<IReadOnlyList<MarketplaceListingDto>> GetListingsAsync(
        long userId,
        int? categoryId,
        string? search,
        CancellationToken cancellationToken)
    {
        var universityId = await GetUserUniversityIdAsync(userId, cancellationToken);
        if (universityId is null)
        {
            return Array.Empty<MarketplaceListingDto>();
        }

        var query = _dbContext.MarketplaceListings
            .AsNoTracking()
            .Where(listing =>
                listing.SellerUser.UniversityID == universityId.Value
                && listing.Category.IsActive
                && !listing.IsDeleted
                && listing.ListingStatus == AvailableStatus);

        if (categoryId.HasValue)
        {
            query = query.Where(listing => listing.CategoryID == categoryId.Value);
        }

        if (!string.IsNullOrWhiteSpace(search))
        {
            var searchTerm = search.Trim();
            query = query.Where(listing =>
                listing.Title.Contains(searchTerm)
                || (listing.Description != null && listing.Description.Contains(searchTerm)));
        }

        return await query
            .OrderByDescending(listing => listing.CreatedAt)
            .ThenByDescending(listing => listing.ListingID)
            .Select(listing => new MarketplaceListingDto(
                listing.ListingID,
                listing.CategoryID,
                listing.Title,
                listing.Description,
                listing.Price,
                listing.ItemCondition,
                listing.Category.CategoryName,
                listing.SellerUser.FullName,
                listing.CreatedAt,
                listing.UpdatedAt,
                listing.SellerUserID))
            .ToListAsync(cancellationToken);
    }

    public async Task<MarketplaceListingResult> CreateListingAsync(
        long userId,
        CreateMarketplaceListingRequest request,
        CancellationToken cancellationToken)
    {
        var seller = await _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == userId)
            .Select(user => new
            {
                user.FullName,
                user.AccountStatus,
                user.IsActive,
                UniversityIsActive = user.University.IsActive,
                HasStudentRole = user.UserRoleUsers.Any(userRole =>
                    userRole.Role.RoleName == StudentRoleName)
            })
            .SingleOrDefaultAsync(cancellationToken);

        if (seller is null
            || !seller.IsActive
            || !seller.UniversityIsActive
            || !string.Equals(seller.AccountStatus, ApprovedStatus, StringComparison.OrdinalIgnoreCase)
            || !seller.HasStudentRole)
        {
            return new(null, MarketplaceListingError.SellerUnavailable);
        }

        var title = request.Title.Trim();
        if (string.IsNullOrWhiteSpace(title) || title.Length > 150)
        {
            return new(null, MarketplaceListingError.InvalidTitle);
        }

        if (request.Price <= 0 || request.Price > MaximumPrice)
        {
            return new(null, MarketplaceListingError.InvalidPrice);
        }

        if (!AllowedConditions.Contains(request.ItemCondition, StringComparer.Ordinal))
        {
            return new(null, MarketplaceListingError.InvalidCondition);
        }

        var categoryName = await _dbContext.MarketplaceCategories
            .AsNoTracking()
            .Where(category => category.CategoryID == request.CategoryID && category.IsActive)
            .Select(category => category.CategoryName)
            .SingleOrDefaultAsync(cancellationToken);

        if (categoryName is null)
        {
            return new(null, MarketplaceListingError.CategoryUnavailable);
        }

        var listing = new MarketplaceListing
        {
            SellerUserID = userId,
            CategoryID = request.CategoryID,
            Title = title,
            Description = string.IsNullOrWhiteSpace(request.Description)
                ? null
                : request.Description.Trim(),
            Price = request.Price,
            ItemCondition = request.ItemCondition,
            ListingStatus = AvailableStatus,
            IsDeleted = false
        };

        _dbContext.MarketplaceListings.Add(listing);
        await _dbContext.SaveChangesAsync(cancellationToken);

        return new(
            new MarketplaceListingDto(
                listing.ListingID,
                listing.CategoryID,
                listing.Title,
                listing.Description,
                listing.Price,
                listing.ItemCondition,
                categoryName,
                seller.FullName,
                listing.CreatedAt,
                listing.UpdatedAt,
                listing.SellerUserID),
            null);
    }

    public async Task<MarketplaceListingDto?> GetListingByIdAsync(
        long userId,
        long listingId,
        CancellationToken cancellationToken)
    {
        var universityId = await GetUserUniversityIdAsync(userId, cancellationToken);
        if (universityId is null)
        {
            return null;
        }

        return await _dbContext.MarketplaceListings
            .AsNoTracking()
            .Where(listing =>
                listing.ListingID == listingId
                && listing.SellerUser.UniversityID == universityId.Value
                && listing.Category.IsActive
                && !listing.IsDeleted
                && listing.ListingStatus == AvailableStatus)
            .Select(listing => new MarketplaceListingDto(
                listing.ListingID,
                listing.CategoryID,
                listing.Title,
                listing.Description,
                listing.Price,
                listing.ItemCondition,
                listing.Category.CategoryName,
                listing.SellerUser.FullName,
                listing.CreatedAt,
                listing.UpdatedAt,
                listing.SellerUserID))
            .SingleOrDefaultAsync(cancellationToken);
    }

    public async Task<IReadOnlyList<MarketplaceMyListingDto>> GetMyListingsAsync(
        long userId,
        CancellationToken cancellationToken)
    {
        var listings = await _dbContext.MarketplaceListings
            .AsNoTracking()
            .Where(listing => listing.SellerUserID == userId && !listing.IsDeleted)
            .OrderByDescending(listing => listing.CreatedAt)
            .ThenByDescending(listing => listing.ListingID)
            .Select(listing => new
            {
                listing.ListingID,
                listing.Title,
                listing.Price,
                listing.ItemCondition,
                CategoryName = listing.Category.CategoryName,
                listing.ListingStatus,
                listing.CreatedAt,
                PrimaryImageID = listing.ListingImages
                    .Where(image => image.ImageUrl.StartsWith(ImageStorageKeyPrefix))
                    .OrderBy(image => image.DisplayOrder)
                    .ThenBy(image => image.ImageID)
                    .Select(image => (long?)image.ImageID)
                    .FirstOrDefault()
            })
            .ToListAsync(cancellationToken);

        return listings
            .Select(listing => new MarketplaceMyListingDto(
                listing.ListingID,
                listing.Title,
                listing.Price,
                listing.ItemCondition,
                listing.CategoryName,
                listing.ListingStatus,
                listing.CreatedAt,
                listing.PrimaryImageID is null
                    ? null
                    : BuildImageUrl(listing.ListingID, listing.PrimaryImageID.Value)))
            .ToArray();
    }

    public async Task<MarketplaceListingUpdateResult> UpdateListingAsync(
        long listingId,
        long userId,
        UpdateMarketplaceListingRequest request,
        CancellationToken cancellationToken)
    {
        var listingData = await _dbContext.MarketplaceListings
            .Where(listing =>
                listing.ListingID == listingId
                && listing.SellerUserID == userId
                && !listing.IsDeleted)
            .Select(listing => new
            {
                Listing = listing,
                SellerName = listing.SellerUser.FullName
            })
            .SingleOrDefaultAsync(cancellationToken);

        if (listingData is null)
        {
            return new(null, MarketplaceListingUpdateError.NotFound);
        }

        var listing = listingData.Listing;
        if (listing.ListingStatus == RemovedStatus)
        {
            return new(null, MarketplaceListingUpdateError.Removed);
        }

        var title = request.Title?.Trim();
        if (string.IsNullOrWhiteSpace(title) || title.Length > 150)
        {
            return new(null, MarketplaceListingUpdateError.InvalidTitle);
        }

        if (request.Price <= 0 || request.Price > MaximumPrice)
        {
            return new(null, MarketplaceListingUpdateError.InvalidPrice);
        }

        if (!AllowedConditions.Contains(request.ItemCondition, StringComparer.Ordinal))
        {
            return new(null, MarketplaceListingUpdateError.InvalidCondition);
        }

        var categoryName = await _dbContext.MarketplaceCategories
            .AsNoTracking()
            .Where(category => category.CategoryID == request.CategoryID && category.IsActive)
            .Select(category => category.CategoryName)
            .SingleOrDefaultAsync(cancellationToken);

        if (categoryName is null)
        {
            return new(null, MarketplaceListingUpdateError.CategoryUnavailable);
        }

        listing.Title = title;
        listing.Description = NormalizeDescription(request.Description);
        listing.Price = request.Price;
        listing.CategoryID = request.CategoryID;
        listing.ItemCondition = request.ItemCondition;
        listing.UpdatedAt = DateTime.UtcNow;

        await _dbContext.SaveChangesAsync(cancellationToken);

        return new(
            new MarketplaceListingDto(
                listing.ListingID,
                listing.CategoryID,
                listing.Title,
                listing.Description,
                listing.Price,
                listing.ItemCondition,
                categoryName,
                listingData.SellerName,
                listing.CreatedAt,
                listing.UpdatedAt,
                listing.SellerUserID),
            null);
    }

    public async Task<MarketplaceListingStatusResult> UpdateListingStatusAsync(
        long listingId,
        long userId,
        UpdateMarketplaceListingStatusRequest request,
        CancellationToken cancellationToken)
    {
        if (!AllowedStatuses.Contains(request.ListingStatus, StringComparer.Ordinal))
        {
            return new(null, MarketplaceListingStatusError.InvalidStatus);
        }

        var listingData = await _dbContext.MarketplaceListings
            .Where(listing =>
                listing.ListingID == listingId
                && listing.SellerUserID == userId
                && !listing.IsDeleted)
            .Select(listing => new
            {
                Listing = listing,
                SellerName = listing.SellerUser.FullName
            })
            .SingleOrDefaultAsync(cancellationToken);

        if (listingData is null)
        {
            return new(null, MarketplaceListingStatusError.NotFound);
        }

        var previousStatus = listingData.Listing.ListingStatus;
        listingData.Listing.ListingStatus = request.ListingStatus;
        listingData.Listing.UpdatedAt = DateTime.UtcNow;
        await _dbContext.SaveChangesAsync(cancellationToken);

        if (!string.Equals(previousStatus, request.ListingStatus, StringComparison.Ordinal))
        {
            await _notificationService.CreateNotificationAsync(
                listingData.Listing.SellerUserID,
                NotificationTypes.Marketplace,
                "Listing status updated",
                $"Your listing '{listingData.Listing.Title}' is now {listingData.Listing.ListingStatus}.",
                listingData.Listing.ListingID,
                cancellationToken);
        }

        return new(
            new MarketplaceListingStatusDto(
                listingData.Listing.ListingID,
                listingData.Listing.ListingStatus,
                listingData.Listing.UpdatedAt),
            null);
    }

    public async Task<IReadOnlyList<MarketplaceListingImageDto>?> GetListingImagesAsync(
        long userId,
        long listingId,
        CancellationToken cancellationToken)
    {
        var universityId = await GetUserUniversityIdAsync(userId, cancellationToken);
        if (universityId is null)
        {
            return null;
        }

        var imageVisibleListingIds = GetImageVisibleListingIds(userId, universityId.Value);
        var listingIsVisible = await imageVisibleListingIds
            .AnyAsync(visibleListingId => visibleListingId == listingId, cancellationToken);

        if (!listingIsVisible)
        {
            return null;
        }

        var images = await _dbContext.ListingImages
            .AsNoTracking()
            .Where(image =>
                image.ListingID == listingId
                && image.ImageUrl.StartsWith(ImageStorageKeyPrefix)
                && imageVisibleListingIds.Contains(image.ListingID))
            .OrderBy(image => image.DisplayOrder)
            .ThenBy(image => image.ImageID)
            .Select(image => new
            {
                image.ImageID,
                image.DisplayOrder,
                image.CreatedAt
            })
            .ToListAsync(cancellationToken);

        return images
            .Select(image => new MarketplaceListingImageDto(
                image.ImageID,
                BuildImageUrl(listingId, image.ImageID),
                image.DisplayOrder,
                image.CreatedAt))
            .ToArray();
    }

    public async Task<MarketplaceImageUploadResult> UploadListingImageAsync(
        long userId,
        long listingId,
        IFormFile file,
        CancellationToken cancellationToken)
    {
        var listingExists = await _dbContext.MarketplaceListings
            .AsNoTracking()
            .AnyAsync(listing =>
                listing.ListingID == listingId
                && listing.SellerUserID == userId
                && !listing.IsDeleted,
                cancellationToken);

        if (!listingExists)
        {
            return new(null, MarketplaceImageUploadError.ListingNotFound);
        }

        if (file.Length > MaximumImageSizeBytes)
        {
            return new(null, MarketplaceImageUploadError.FileTooLarge);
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
                return new(null, MarketplaceImageUploadError.FileTooLarge);
            }

            await buffer.WriteAsync(readBuffer.AsMemory(0, bytesRead), cancellationToken);
        }

        var imageBytes = buffer.ToArray();
        var format = DetectImageFormat(imageBytes);
        if (format is null)
        {
            return new(null, MarketplaceImageUploadError.InvalidImage);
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

            var image = new ListingImage
            {
                ListingID = listingId,
                ImageUrl = storageKey,
                DisplayOrder = 0
            };
            _dbContext.ListingImages.Add(image);
            await _dbContext.SaveChangesAsync(cancellationToken);
            imageSaved = true;

            return new(
                new MarketplaceListingImageDto(
                    image.ImageID,
                    BuildImageUrl(listingId, image.ImageID),
                    image.DisplayOrder,
                    image.CreatedAt),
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

    public async Task<MarketplaceImageContent?> GetListingImageContentAsync(
        long userId,
        long listingId,
        long imageId,
        CancellationToken cancellationToken)
    {
        var universityId = await GetUserUniversityIdAsync(userId, cancellationToken);
        if (universityId is null)
        {
            return null;
        }

        var imageVisibleListingIds = GetImageVisibleListingIds(userId, universityId.Value);
        var storageKey = await _dbContext.ListingImages
            .AsNoTracking()
            .Where(image =>
                image.ImageID == imageId
                && image.ListingID == listingId
                && imageVisibleListingIds.Contains(image.ListingID)
                && image.ImageUrl.StartsWith(ImageStorageKeyPrefix))
            .Select(image => image.ImageUrl)
            .SingleOrDefaultAsync(cancellationToken);

        if (storageKey is null)
        {
            return null;
        }

        if (!TryResolveImagePath(storageKey, out var filePath, out var contentType))
        {
            _logger.LogWarning(
                "Listing image {ImageID} for listing {ListingID} has an unsupported storage key.",
                imageId,
                listingId);
            return null;
        }

        var content = await File.ReadAllBytesAsync(filePath, cancellationToken);
        return new MarketplaceImageContent(content, contentType);
    }

    public static string GetInvalidConditionMessage()
    {
        return $"ItemCondition must exactly match one of the following: {string.Join(", ", AllowedConditions)}.";
    }

    public static string GetInvalidStatusMessage()
    {
        return $"ListingStatus must exactly match one of the following: {string.Join(", ", AllowedStatuses)}.";
    }

    private static string? NormalizeDescription(string? description)
    {
        return string.IsNullOrWhiteSpace(description)
            ? null
            : description.Trim();
    }

    private static string BuildImageUrl(long listingId, long imageId)
    {
        return $"/api/marketplace/listings/{listingId}/images/{imageId}";
    }

    private static MarketplaceImageFormat? DetectImageFormat(ReadOnlySpan<byte> content)
    {
        if (IsPng(content))
        {
            return new MarketplaceImageFormat("png", "image/png");
        }

        if (IsJpeg(content))
        {
            return new MarketplaceImageFormat("jpg", "image/jpeg");
        }

        if (IsWebP(content))
        {
            return new MarketplaceImageFormat("webp", "image/webp");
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
            _logger.LogError(exception, "Failed to clean up an unreferenced marketplace image file.");
        }
        catch (UnauthorizedAccessException exception)
        {
            _logger.LogError(exception, "Failed to clean up an unreferenced marketplace image file.");
        }
    }

    private Task<long?> GetUserUniversityIdAsync(long userId, CancellationToken cancellationToken)
    {
        return _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == userId)
            .Select(user => (long?)user.UniversityID)
            .SingleOrDefaultAsync(cancellationToken);
    }

    private IQueryable<long> GetImageVisibleListingIds(long userId, long universityId)
    {
        return _dbContext.MarketplaceListings
            .AsNoTracking()
            .Where(listing =>
                listing.SellerUser.UniversityID == universityId
                && !listing.IsDeleted
                && (listing.SellerUserID == userId
                    || (listing.ListingStatus == AvailableStatus && listing.Category.IsActive)))
            .Select(listing => listing.ListingID);
    }

    private sealed record MarketplaceImageFormat(string Extension, string ContentType);
}

public enum MarketplaceListingError
{
    SellerUnavailable,
    CategoryUnavailable,
    InvalidTitle,
    InvalidPrice,
    InvalidCondition
}

public sealed record MarketplaceListingResult(
    MarketplaceListingDto? Listing,
    MarketplaceListingError? Error);

public enum MarketplaceListingUpdateError
{
    NotFound,
    Removed,
    CategoryUnavailable,
    InvalidTitle,
    InvalidPrice,
    InvalidCondition
}

public sealed record MarketplaceListingUpdateResult(
    MarketplaceListingDto? Listing,
    MarketplaceListingUpdateError? Error);

public enum MarketplaceListingStatusError
{
    NotFound,
    InvalidStatus
}

public sealed record MarketplaceListingStatusResult(
    MarketplaceListingStatusDto? Listing,
    MarketplaceListingStatusError? Error);

public enum MarketplaceImageUploadError
{
    ListingNotFound,
    FileTooLarge,
    InvalidImage
}

public sealed record MarketplaceImageUploadResult(
    MarketplaceListingImageDto? Image,
    MarketplaceImageUploadError? Error);

public sealed record MarketplaceImageContent(
    byte[] Content,
    string ContentType);