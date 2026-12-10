using CampusConnect.API.DTOs.Departments;
using CampusConnect.API.Services;
using Microsoft.AspNetCore.Mvc;

namespace CampusConnect.API.Controllers;

[ApiController]
[Route("api/departments")]
public sealed class DepartmentsController : ControllerBase
{
    private readonly DepartmentsService _departmentsService;

    public DepartmentsController(DepartmentsService departmentsService)
    {
        _departmentsService = departmentsService;
    }

    [HttpGet]
    [ProducesResponseType(typeof(IReadOnlyList<DepartmentDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<IReadOnlyList<DepartmentDto>>> GetDepartments(
        [FromQuery] string universityCode,
        CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(universityCode))
        {
            return NotFound(new ProblemDetails
            {
                Title = "University not found.",
                Detail = "A valid university code is required."
            });
        }

        var departments = await _departmentsService.GetDepartmentsAsync(
            universityCode.Trim(),
            cancellationToken);

        return Ok(departments);
    }
}
