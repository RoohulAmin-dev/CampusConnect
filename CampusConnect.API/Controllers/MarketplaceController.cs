using System.Security.Claims;
using CampusConnect.API.DTOs.Marketplace;
using CampusConnect.API.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CampusConnect.API.Controllers;

[ApiController]
[Route("api/marketplace")]
[Authorize]
public sealed class MarketplaceController : ControllerBase
{
    private const int MaximumSearchLength = 100;
    private const int MaximumMultipartBodySize = MarketplaceService.MaximumImageSizeBytes + 64 * 1024;

    private readonly MarketplaceService _marketplaceService;

    public MarketplaceController(MarketplaceService marketplaceService)
    {
        _marketplaceService = marketplaceService;
    }

    [HttpGet("categories")]
    [ProducesResponseType(typeof(IReadOnlyList<MarketplaceCategoryDto>), StatusCodes.Status200OK)]
    public async Task<ActionResult<IReadOnlyList<MarketplaceCategoryDto>>> GetCategories(
        CancellationToken cancellationToken)
    {
        var categories = await _marketplaceService.GetCategoriesAsync(cancellationToken);
        return Ok(categories);
    }

    [HttpGet("listings")]
    [ProducesResponseType(typeof(IReadOnlyList<MarketplaceListingDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<ActionResult<IReadOnlyList<MarketplaceListingDto>>> GetListings(
        [FromQuery] int? categoryId,
        [FromQuery] string? search,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        if (categoryId is <= 0 || search?.Length > MaximumSearchLength)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid listing filters",
                Detail = $"CategoryID must be positive and search cannot exceed {MaximumSearchLength} characters."
            });
        }

        var listings = await _marketplaceService.GetListingsAsync(
            userId,
            categoryId,
            search,
            cancellationToken);
        return Ok(listings);
    }

    [HttpPost("listings")]
    [Authorize(Roles = "Student")]
    [ProducesResponseType(typeof(MarketplaceListingDto), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<ActionResult<MarketplaceListingDto>> CreateListing(
        CreateMarketplaceListingRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _marketplaceService.CreateListingAsync(
            userId,
            request,
            cancellationToken);

        if (result.Error == MarketplaceListingError.SellerUnavailable)
        {
            return Forbid();
        }

        if (result.Error == MarketplaceListingError.CategoryUnavailable)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid category",
                Detail = "CategoryID must identify an active marketplace category."
            });
        }

        if (result.Error == MarketplaceListingError.InvalidTitle)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid title",
                Detail = "Title must contain non-whitespace text and be at most 150 characters."
            });
        }

        if (result.Error == MarketplaceListingError.InvalidPrice)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid price",
                Detail = "Price must be greater than zero and fit the database decimal(12,2) range."
            });
        }

        if (result.Error == MarketplaceListingError.InvalidCondition)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid item condition",
                Detail = MarketplaceService.GetInvalidConditionMessage()
            });
        }

        if (result.Listing is null)
        {
            return Problem();
        }

        return CreatedAtAction(
            nameof(GetListingById),
            new { id = result.Listing.ListingID },
            result.Listing);
    }

    [HttpGet("listings/{id:long}")]
    [ProducesResponseType(typeof(MarketplaceListingDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<MarketplaceListingDto>> GetListingById(
        long id,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var listing = await _marketplaceService.GetListingByIdAsync(
            userId,
            id,
            cancellationToken);

        if (listing is null)
        {
            return NotFound();
        }

        return Ok(listing);
    }

    [HttpGet("my-listings")]
    [Authorize(Roles = "Student")]
    [ProducesResponseType(typeof(IReadOnlyList<MarketplaceMyListingDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<ActionResult<IReadOnlyList<MarketplaceMyListingDto>>> GetMyListings(
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var listings = await _marketplaceService.GetMyListingsAsync(userId, cancellationToken);
        return Ok(listings);
    }

    [HttpPut("listings/{id:long}")]
    [Authorize(Roles = "Student")]
    [ProducesResponseType(typeof(MarketplaceListingDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status409Conflict)]
    public async Task<ActionResult<MarketplaceListingDto>> UpdateListing(
        long id,
        UpdateMarketplaceListingRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _marketplaceService.UpdateListingAsync(
            id,
            userId,
            request,
            cancellationToken);

        if (result.Error == MarketplaceListingUpdateError.NotFound)
        {
            return NotFound();
        }

        if (result.Error == MarketplaceListingUpdateError.Removed)
        {
            return Conflict(new ProblemDetails
            {
                Title = "Listing cannot be edited",
                Detail = "A Removed listing cannot be edited."
            });
        }

        if (result.Error == MarketplaceListingUpdateError.CategoryUnavailable)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid category",
                Detail = "CategoryID must identify an active marketplace category."
            });
        }

        if (result.Error == MarketplaceListingUpdateError.InvalidTitle)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid title",
                Detail = "Title must contain non-whitespace text and be at most 150 characters."
            });
        }

        if (result.Error == MarketplaceListingUpdateError.InvalidPrice)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid price",
                Detail = "Price must be greater than zero and fit the database decimal(12,2) range."
            });
        }

        if (result.Error == MarketplaceListingUpdateError.InvalidCondition)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid item condition",
                Detail = MarketplaceService.GetInvalidConditionMessage()
            });
        }

        if (result.Listing is null)
        {
            return Problem();
        }

        return Ok(result.Listing);
    }

    [HttpPatch("listings/{id:long}/status")]
    [Authorize(Roles = "Student")]
    [ProducesResponseType(typeof(MarketplaceListingStatusDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<MarketplaceListingStatusDto>> UpdateListingStatus(
        long id,
        UpdateMarketplaceListingStatusRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _marketplaceService.UpdateListingStatusAsync(
            id,
            userId,
            request,
            cancellationToken);

        if (result.Error == MarketplaceListingStatusError.NotFound)
        {
            return NotFound();
        }

        if (result.Error == MarketplaceListingStatusError.InvalidStatus)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid listing status",
                Detail = MarketplaceService.GetInvalidStatusMessage()
            });
        }

        if (result.Listing is null)
        {
            return Problem();
        }

        return Ok(result.Listing);
    }

    [HttpPost("listings/{id:long}/images")]
    [Authorize(Roles = "Student")]
    [Consumes("multipart/form-data")]
    [RequestSizeLimit(MaximumMultipartBodySize)]
    [RequestFormLimits(MultipartBodyLengthLimit = MaximumMultipartBodySize)]
    [ProducesResponseType(typeof(MarketplaceListingImageDto), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status413PayloadTooLarge)]
    public async Task<ActionResult<MarketplaceListingImageDto>> UploadListingImage(
        long id,
        [FromForm] UploadMarketplaceImageRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        if (request.File is null)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Image file is required."
            });
        }

        var result = await _marketplaceService.UploadListingImageAsync(
            userId,
            id,
            request.File,
            cancellationToken);

        if (result.Error == MarketplaceImageUploadError.ListingNotFound)
        {
            return NotFound();
        }

        if (result.Error == MarketplaceImageUploadError.FileTooLarge)
        {
            return StatusCode(StatusCodes.Status413PayloadTooLarge, new ProblemDetails
            {
                Title = "Image file is too large.",
                Detail = $"Image files must not exceed {MarketplaceService.MaximumImageSizeBytes / (1024 * 1024)} MB."
            });
        }

        if (result.Error == MarketplaceImageUploadError.InvalidImage)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Unsupported or invalid image.",
                Detail = "Upload a valid JPEG, PNG, or WebP image."
            });
        }

        if (result.Image is null)
        {
            return Problem();
        }

        return CreatedAtAction(
            nameof(GetListingImage),
            new { id, imageId = result.Image.ImageID },
            result.Image);
    }

    [HttpGet("listings/{id:long}/images")]
    [ProducesResponseType(typeof(IReadOnlyList<MarketplaceListingImageDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<IReadOnlyList<MarketplaceListingImageDto>>> GetListingImages(
        long id,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var images = await _marketplaceService.GetListingImagesAsync(
            userId,
            id,
            cancellationToken);

        return images is null ? NotFound() : Ok(images);
    }

    [HttpGet("listings/{id:long}/images/{imageId:long}")]
    [ProducesResponseType(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [Produces("image/jpeg", "image/png", "image/webp")]
    public async Task<IActionResult> GetListingImage(
        long id,
        long imageId,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var image = await _marketplaceService.GetListingImageContentAsync(
            userId,
            id,
            imageId,
            cancellationToken);

        if (image is null)
        {
            return NotFound();
        }

        return File(image.Content, image.ContentType);
    }

    private bool TryGetUserId(out long userId)
    {
        return long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out userId);
    }
}