using System.ComponentModel.DataAnnotations;
using System.Data;
using CampusConnect.API.Data;
using CampusConnect.API.Entities;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;

namespace CampusConnect.API.Helpers;

public static class AdministratorProvisioner
{
    private const string AdministratorRoleName = "Administrator";
    private const string ApprovedStatus = "Approved";

    public static async Task ProvisionAsync(
        string connectionString,
        IConfiguration configuration)
    {
        var universityCode = RequiredValue(configuration, "CAMPUSCONNECT_ADMIN_UNIVERSITY_CODE", 30);
        var registrationNo = RequiredValue(configuration, "CAMPUSCONNECT_ADMIN_REGISTRATION_NO", 40);
        var fullName = RequiredValue(configuration, "CAMPUSCONNECT_ADMIN_FULL_NAME", 120);
        var email = RequiredValue(configuration, "CAMPUSCONNECT_ADMIN_EMAIL", 150).ToLowerInvariant();
        var password = configuration["CAMPUSCONNECT_ADMIN_PASSWORD"];

        if (string.IsNullOrEmpty(password) || password.Length is < 8 or > 128)
        {
            throw new InvalidOperationException(
                "CAMPUSCONNECT_ADMIN_PASSWORD is required and must contain 8 to 128 characters.");
        }

        if (!new EmailAddressAttribute().IsValid(email))
        {
            throw new InvalidOperationException(
                "CAMPUSCONNECT_ADMIN_EMAIL must be a valid email address.");
        }

        var options = new DbContextOptionsBuilder<CampusConnectDbContext>()
            .UseSqlServer(connectionString)
            .Options;
        await using var dbContext = new CampusConnectDbContext(options);
        var university = await dbContext.Universities
            .AsNoTracking()
            .SingleOrDefaultAsync(item =>
                item.UniversityCode == universityCode && item.IsActive);
        if (university is null)
        {
            throw new InvalidOperationException(
                "The configured administrator university code is not active.");
        }

        await using var transaction = await dbContext.Database.BeginTransactionAsync(
            IsolationLevel.Serializable);
        var matchingUsers = await dbContext.Users
            .Include(user => user.UserRoleUsers)
                .ThenInclude(userRole => userRole.Role)
            .Where(user => user.UniversityID == university.UniversityID
                && (user.Email.ToUpper() == email.ToUpper()
                    || user.RegistrationNo.ToUpper() == registrationNo.ToUpper()))
            .ToListAsync();

        if (matchingUsers.Count > 0)
        {
            var exactExistingAdministrator = matchingUsers.Count == 1
                && matchingUsers[0].Email.Equals(email, StringComparison.OrdinalIgnoreCase)
                && matchingUsers[0].RegistrationNo.Equals(
                    registrationNo,
                    StringComparison.OrdinalIgnoreCase)
                && matchingUsers[0].IsActive
                && string.Equals(
                    matchingUsers[0].AccountStatus,
                    ApprovedStatus,
                    StringComparison.OrdinalIgnoreCase)
                && matchingUsers[0].UserRoleUsers.Any(userRole =>
                    userRole.Role.RoleName == AdministratorRoleName);
            if (exactExistingAdministrator)
            {
                await transaction.CommitAsync();
                Console.WriteLine("Administrator is already provisioned; no changes were made.");
                return;
            }

            throw new InvalidOperationException(
                "The configured administrator email or registration number already belongs to another account. No changes were made.");
        }

        var administratorRole = await dbContext.Roles
            .SingleOrDefaultAsync(role => role.RoleName == AdministratorRoleName);
        if (administratorRole is null)
        {
            administratorRole = new Role
            {
                RoleName = AdministratorRoleName,
                Description = "CampusConnect administrator"
            };
            dbContext.Roles.Add(administratorRole);
            await dbContext.SaveChangesAsync();
        }

        var user = new User
        {
            UniversityID = university.UniversityID,
            DepartmentID = null,
            RegistrationNo = registrationNo,
            FullName = fullName,
            Email = email,
            AccountStatus = ApprovedStatus,
            IsActive = true
        };
        user.PasswordHash = new PasswordHasher<User>()
            .HashPassword(user, password);
        dbContext.Users.Add(user);
        await dbContext.SaveChangesAsync();

        dbContext.UserRoles.Add(new UserRole
        {
            UserID = user.UserID,
            RoleID = administratorRole.RoleID,
            AssignedAt = DateTime.UtcNow
        });
        await dbContext.SaveChangesAsync();
        await transaction.CommitAsync();

        Console.WriteLine("Administrator account provisioned successfully.");
    }

    private static string RequiredValue(
        IConfiguration configuration,
        string key,
        int maximumLength)
    {
        var value = configuration[key]?.Trim();
        if (string.IsNullOrWhiteSpace(value) || value.Length > maximumLength)
        {
            throw new InvalidOperationException(
                $"{key} is required and must be at most {maximumLength} characters.");
        }

        return value;
    }
}
