using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Auth;

public sealed class LoginRequest
{
    [Required]
    [StringLength(30)]
    public string UniversityCode { get; init; } = string.Empty;

    [Required]
    [EmailAddress]
    [StringLength(150)]
    public string Email { get; init; } = string.Empty;

    [Required]
    [StringLength(128)]
    public string Password { get; init; } = string.Empty;
}
