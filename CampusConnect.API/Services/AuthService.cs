using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using CampusConnect.API.Data;
using CampusConnect.API.DTOs.Auth;
using CampusConnect.API.DTOs.Users;
using CampusConnect.API.Entities;
using CampusConnect.API.Helpers;
using Microsoft.AspNetCore.Identity;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;

namespace CampusConnect.API.Services;

public enum RegistrationStatus
{
    Created,
    UniversityUnavailable,
    Duplicate,
    StudentRoleUnavailable,
    DepartmentUnavailable,
    InvalidRegistrationNumber,
    InvalidProfileImage,
    ProfileImageTooLarge
}

public sealed record RegistrationResult(
    RegistrationStatus Status,
    RegistrationResponse? Response = null);

public enum LoginFailure
{
    InvalidCredentials,
    PendingApproval,
    Rejected
}

public sealed record LoginResult(
    LoginResponse? Response,
    LoginFailure? Failure);

public sealed class AuthService
{
    private const string StudentRoleName = "Student";
    private const string DepartmentRepresentativeRoleName = "DepartmentRepresentative";
    private const string AdministratorRoleName = "Administrator";
    private const string PendingStatus = "Pending";
    private const string ApprovedStatus = "Approved";
    private const string RejectedStatus = "Rejected";

    private readonly CampusConnectDbContext _dbContext;
    private readonly IPasswordHasher<User> _passwordHasher;
    private readonly JwtSettings _jwtSettings;
    private readonly UserService _userService;
    private readonly ILogger<AuthService> _logger;

    public AuthService(
        CampusConnectDbContext dbContext,
        IPasswordHasher<User> passwordHasher,
        JwtSettings jwtSettings,
        UserService userService,
        ILogger<AuthService> logger)
    {
        _dbContext = dbContext;
        _passwordHasher = passwordHasher;
        _jwtSettings = jwtSettings;
        _userService = userService;
        _logger = logger;
    }

    public async Task<RegistrationResult> RegisterAsync(
        RegisterRequest request,
        CancellationToken cancellationToken)
    {
        var universityCode = request.UniversityCode.Trim();
        var university = await _dbContext.Universities
            .AsNoTracking()
            .SingleOrDefaultAsync(
                item => item.UniversityCode == universityCode && item.IsActive,
                cancellationToken);

        if (university is null)
        {
            return new RegistrationResult(RegistrationStatus.UniversityUnavailable);
        }

        if (request.DepartmentID <= 0)
        {
            return new RegistrationResult(RegistrationStatus.DepartmentUnavailable);
        }

        var department = await _dbContext.Departments
            .AsNoTracking()
            .SingleOrDefaultAsync(
                item => item.DepartmentID == request.DepartmentID
                    && item.UniversityID == university.UniversityID
                    && item.IsActive,
                cancellationToken);

        if (department is null)
        {
            return new RegistrationResult(RegistrationStatus.DepartmentUnavailable);
        }

        var departmentId = department.DepartmentID;

        var email = request.Email.Trim().ToLowerInvariant();
        var rawRegistrationNo = request.RegistrationNo.Trim();
        
        // Normalize registration number: uppercase the NUN segment
        var registrationNo = NormalizeRegistrationNumber(rawRegistrationNo);
        
        // Validate registration number format: XXX-NUN-XXXX
        if (!IsValidRegistrationNumber(registrationNo))
        {
            return new RegistrationResult(RegistrationStatus.InvalidRegistrationNumber);
        }
        
        var normalizedEmail = email.ToUpperInvariant();
        var normalizedRegistrationNo = registrationNo.ToUpperInvariant();

        var emailExists = await _dbContext.Users.AnyAsync(
            user => user.UniversityID == university.UniversityID
                && user.Email.ToUpper() == normalizedEmail,
            cancellationToken);

        var registrationNoExists = await _dbContext.Users.AnyAsync(
            user => user.UniversityID == university.UniversityID
                && user.RegistrationNo.ToUpper() == normalizedRegistrationNo,
            cancellationToken);

        if (emailExists || registrationNoExists)
        {
            return new RegistrationResult(RegistrationStatus.Duplicate);
        }

        if (request.ProfileImage is not null)
        {
            var imageError = await _userService.ValidateProfileImageAsync(
                request.ProfileImage,
                cancellationToken);
            if (imageError == ProfileImageUploadError.FileTooLarge)
            {
                return new RegistrationResult(RegistrationStatus.ProfileImageTooLarge);
            }

            if (imageError == ProfileImageUploadError.InvalidImage)
            {
                return new RegistrationResult(RegistrationStatus.InvalidProfileImage);
            }
        }

        var studentRole = await _dbContext.Roles
            .SingleOrDefaultAsync(role => role.RoleName == StudentRoleName, cancellationToken);

        if (studentRole is null)
        {
            return new RegistrationResult(RegistrationStatus.StudentRoleUnavailable);
        }

        var user = new User
        {
            UniversityID = university.UniversityID,
            DepartmentID = departmentId,
            RegistrationNo = registrationNo,
            FullName = request.FullName.Trim(),
            Email = email,
            AccountStatus = PendingStatus,
            IsActive = true
        };
        user.PasswordHash = _passwordHasher.HashPassword(user, request.Password);

        try
        {
            await using var transaction = await _dbContext.Database.BeginTransactionAsync(cancellationToken);

            _dbContext.Users.Add(user);
            await _dbContext.SaveChangesAsync(cancellationToken);

            _dbContext.UserRoles.Add(new UserRole
            {
                UserID = user.UserID,
                RoleID = studentRole.RoleID
            });
            await _dbContext.SaveChangesAsync(cancellationToken);

            await transaction.CommitAsync(cancellationToken);
        }
        catch (DbUpdateException exception) when (IsUniqueConstraintViolation(exception))
        {
            return new RegistrationResult(RegistrationStatus.Duplicate);
        }

        if (request.ProfileImage is not null)
        {
            var uploadResult = await _userService.UploadProfileImageAsync(
                user.UserID,
                request.ProfileImage,
                cancellationToken);
            if (uploadResult.Error is not null)
            {
                _logger.LogWarning(
                    "Profile picture upload after registration failed for user {UserID}: {Error}",
                    user.UserID,
                    uploadResult.Error);
            }
        }

        return new RegistrationResult(
            RegistrationStatus.Created,
            new RegistrationResponse(
                user.UserID,
                university.UniversityCode,
                user.RegistrationNo,
                user.Email,
                user.AccountStatus,
                "Registration submitted. An administrator must approve the account before login."));
    }

    public async Task<LoginResult> LoginAsync(
        LoginRequest request,
        CancellationToken cancellationToken)
    {
        var universityCode = request.UniversityCode.Trim();
        var normalizedEmail = request.Email.Trim().ToUpperInvariant();

        var user = await _dbContext.Users
            .Include(item => item.University)
            .Include(item => item.UserRoleUsers)
                .ThenInclude(userRole => userRole.Role)
            .SingleOrDefaultAsync(
                item => item.University.UniversityCode == universityCode
                    && item.University.IsActive
                    && item.Email.ToUpper() == normalizedEmail,
                cancellationToken);

        if (user is null)
        {
            return new LoginResult(null, LoginFailure.InvalidCredentials);
        }

        var passwordVerification = _passwordHasher.VerifyHashedPassword(
            user,
            user.PasswordHash,
            request.Password);

        if (passwordVerification == PasswordVerificationResult.Failed)
        {
            return new LoginResult(null, LoginFailure.InvalidCredentials);
        }

        if (string.Equals(user.AccountStatus, PendingStatus, StringComparison.OrdinalIgnoreCase))
        {
            return new LoginResult(null, LoginFailure.PendingApproval);
        }

        if (string.Equals(user.AccountStatus, RejectedStatus, StringComparison.OrdinalIgnoreCase))
        {
            return new LoginResult(null, LoginFailure.Rejected);
        }

        var roles = user.UserRoleUsers
            .Select(userRole => userRole.Role.RoleName)
            .Distinct(StringComparer.Ordinal)
            .ToArray();

        if (!user.IsActive
            || !string.Equals(user.AccountStatus, ApprovedStatus, StringComparison.OrdinalIgnoreCase)
            || (!roles.Contains(StudentRoleName, StringComparer.Ordinal)
                && !roles.Contains(DepartmentRepresentativeRoleName, StringComparer.Ordinal)
                && !roles.Contains(AdministratorRoleName, StringComparer.Ordinal)))
        {
            return new LoginResult(null, LoginFailure.InvalidCredentials);
        }

        return new LoginResult(CreateLoginResponse(user, roles), null);
    }

    private LoginResponse CreateLoginResponse(User user, IReadOnlyList<string> roles)
    {
        var issuedAtUtc = DateTime.UtcNow;
        var expiresAtUtc = issuedAtUtc.AddMinutes(_jwtSettings.ExpirationMinutes);
        var claims = new List<Claim>
        {
            new(ClaimTypes.NameIdentifier, user.UserID.ToString()),
            new(ClaimTypes.Name, user.FullName),
            new(ClaimTypes.Email, user.Email),
            new("university_code", user.University.UniversityCode)
        };
        claims.AddRange(roles.Select(role => new Claim(ClaimTypes.Role, role)));

        var credentials = new SigningCredentials(
            new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_jwtSettings.SigningKey)),
            SecurityAlgorithms.HmacSha256);
        var token = new JwtSecurityToken(
            issuer: _jwtSettings.Issuer,
            audience: _jwtSettings.Audience,
            claims: claims,
            notBefore: issuedAtUtc,
            expires: expiresAtUtc,
            signingCredentials: credentials);

        return new LoginResponse(
            new JwtSecurityTokenHandler().WriteToken(token),
            "Bearer",
            expiresAtUtc,
            ToUserProfile(user, roles));
    }

    private static UserProfileResponse ToUserProfile(User user, IReadOnlyList<string> roles) =>
        new(
            user.UserID,
            user.FullName,
            user.Email,
            user.RegistrationNo,
            user.University.UniversityCode,
            user.DepartmentID,
            user.ProfileImageUrl is null
                ? null
                : $"/api/users/{user.UserID}/profile-image",
            roles);

    private static string NormalizeRegistrationNumber(string registrationNo)
    {
        var parts = registrationNo.Split('-');
        if (parts.Length == 3)
        {
            return $"{parts[0]}-{parts[1].ToUpperInvariant()}-{parts[2]}";
        }
        return registrationNo;
    }

    private static bool IsValidRegistrationNumber(string registrationNo)
    {
        // Pattern: XXX-NUN-XXXX (3 digits, hyphen, NUN, hyphen, 4 digits)
        if (string.IsNullOrWhiteSpace(registrationNo))
        {
            return false;
        }

        var parts = registrationNo.Split('-');
        if (parts.Length != 3)
        {
            return false;
        }

        // First part: exactly 3 ASCII digits
        if (parts[0].Length != 3 || !parts[0].All(IsAsciiDigit))
        {
            return false;
        }

        // Middle part: must be NUN (case-insensitive, but normalized to uppercase)
        if (!string.Equals(parts[1], "NUN", StringComparison.OrdinalIgnoreCase))
        {
            return false;
        }

        // Last part: exactly 4 ASCII digits
        if (parts[2].Length != 4 || !parts[2].All(IsAsciiDigit))
        {
            return false;
        }

        return true;
    }

    private static bool IsAsciiDigit(char value) => value is >= '0' and <= '9';

    private static bool IsUniqueConstraintViolation(DbUpdateException exception)
    {
        for (var innerException = exception.InnerException;
             innerException is not null;
             innerException = innerException.InnerException)
        {
            if (innerException is SqlException { Number: 2601 or 2627 })
            {
                return true;
            }
        }

        return false;
    }
}