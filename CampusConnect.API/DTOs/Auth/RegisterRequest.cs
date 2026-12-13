using System.ComponentModel.DataAnnotations;

namespace CampusConnect.API.DTOs.Auth;

public sealed class RegisterRequest
{
    [Required]
    [StringLength(30)]
    public string UniversityCode { get; init; } = string.Empty;

    [Required]
    [StringLength(40)]
    public string RegistrationNo { get; init; } = string.Empty;

    [Required]
    [StringLength(120)]
    public string FullName { get; init; } = string.Empty;

    [Required]
    [RegularExpression(
        @"^[^@\s]+@(?:[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?\.)+(?:[A-Za-z]{2,}|xn--[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?)$",
        ErrorMessage = "Enter a valid email address (e.g., student@gmail.com).")]
    [StringLength(150)]
    public string Email { get; init; } = string.Empty;

    [Required]
    [StringLength(128, MinimumLength = 8)]
    public string Password { get; init; } = string.Empty;

    [Required]
    public long DepartmentID { get; init; }

    public IFormFile? ProfileImage { get; init; }
}
