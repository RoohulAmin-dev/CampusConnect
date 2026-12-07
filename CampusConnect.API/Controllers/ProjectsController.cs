using System.Security.Claims;
using CampusConnect.API.DTOs.Projects;
using CampusConnect.API.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CampusConnect.API.Controllers;

[ApiController]
[Route("api/projects")]
[Authorize]
public sealed class ProjectsController : ControllerBase
{
    private const int MaximumSearchLength = 100;

    private readonly ProjectService _projectService;

    public ProjectsController(ProjectService projectService)
    {
        _projectService = projectService;
    }

    [HttpGet("skills")]
    [ProducesResponseType(typeof(IReadOnlyList<ProjectSkillDto>), StatusCodes.Status200OK)]
    public async Task<ActionResult<IReadOnlyList<ProjectSkillDto>>> GetSkills(
        CancellationToken cancellationToken)
    {
        var skills = await _projectService.GetSkillsAsync(cancellationToken);
        return Ok(skills);
    }

    [HttpPost]
    [Authorize(Roles = "Student")]
    [ProducesResponseType(typeof(ProjectResponseDto), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<ActionResult<ProjectResponseDto>> CreateProject(
        CreateProjectRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _projectService.CreateProjectAsync(
            userId,
            request,
            cancellationToken);

        if (result.Error == ProjectCreationError.CreatorUnavailable)
        {
            return Forbid();
        }

        if (result.Error == ProjectCreationError.InvalidInput)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid project details",
                Detail = "Check the title, description, project type, team capacity, and required skill IDs."
            });
        }

        if (result.Error == ProjectCreationError.UnavailableSkills)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid required skills",
                Detail = "Every required skill ID must identify an active skill, without duplicates."
            });
        }

        if (result.Project is null)
        {
            return Problem();
        }

        return CreatedAtAction(
            nameof(GetProjectById),
            new { id = result.Project.ProjectID },
            result.Project);
    }

    [HttpGet]
    [ProducesResponseType(typeof(IReadOnlyList<ProjectResponseDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<ActionResult<IReadOnlyList<ProjectResponseDto>>> GetProjects(
        [FromQuery] string? search,
        [FromQuery] int? skillId,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        if (search?.Length > MaximumSearchLength || skillId is <= 0)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid project filters",
                Detail = $"Search cannot exceed {MaximumSearchLength} characters and SkillID must be positive."
            });
        }

        var projects = await _projectService.GetProjectsAsync(
            userId,
            search,
            skillId,
            cancellationToken);

        if (projects is null)
        {
            return Unauthorized();
        }

        return Ok(projects);
    }

    [HttpGet("{id:long}")]
    [ProducesResponseType(typeof(ProjectResponseDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<ProjectResponseDto>> GetProjectById(
        long id,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var project = await _projectService.GetProjectByIdAsync(
            userId,
            id,
            cancellationToken);

        if (project is null)
        {
            return NotFound();
        }

        return Ok(project);
    }

    private bool TryGetUserId(out long userId)
    {
        return long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out userId);
    }
}