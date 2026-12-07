using CampusConnect.API.Data;
using CampusConnect.API.DTOs.Users;
using Microsoft.EntityFrameworkCore;

namespace CampusConnect.API.Services;

public sealed class UserService
{
    private readonly CampusConnectDbContext _dbContext;

    public UserService(CampusConnectDbContext dbContext)
    {
        _dbContext = dbContext;
    }

    public Task<UserProfileResponse?> GetCurrentUserAsync(
        long userId,
        CancellationToken cancellationToken)
    {
        return _dbContext.Users
            .AsNoTracking()
            .Where(user => user.UserID == userId)
            .Select(user => new UserProfileResponse(
                user.UserID,
                user.FullName,
                user.Email,
                user.RegistrationNo,
                user.University.UniversityCode,
                user.DepartmentID,
                user.UserRoleUsers
                    .Select(userRole => userRole.Role.RoleName)
                    .ToArray()))
            .SingleOrDefaultAsync(cancellationToken);
    }
}