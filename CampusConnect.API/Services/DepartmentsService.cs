using CampusConnect.API.Data;
using CampusConnect.API.DTOs.Departments;
using Microsoft.EntityFrameworkCore;

namespace CampusConnect.API.Services;

public sealed class DepartmentsService
{
    private readonly CampusConnectDbContext _dbContext;

    public DepartmentsService(CampusConnectDbContext dbContext)
    {
        _dbContext = dbContext;
    }

    public async Task<IReadOnlyList<DepartmentDto>> GetDepartmentsAsync(
        string universityCode,
        CancellationToken cancellationToken)
    {
        return await _dbContext.Departments
            .AsNoTracking()
            .Where(department =>
                department.University.UniversityCode == universityCode
                && department.University.IsActive
                && department.IsActive)
            .OrderBy(department => department.DepartmentName)
            .Select(department => new DepartmentDto(
                department.DepartmentID,
                department.DepartmentName,
                department.DepartmentCode))
            .ToListAsync(cancellationToken);
    }
}
