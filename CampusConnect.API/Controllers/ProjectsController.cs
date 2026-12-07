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

    [HttpPost("{projectId:long}/applications")]
    [Authorize(Roles = "Student")]
    [ProducesResponseType(typeof(ProjectApplicationDto), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status409Conflict)]
    public async Task<ActionResult<ProjectApplicationDto>> SubmitApplication(
        long projectId,
        SubmitProjectApplicationRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _projectService.SubmitApplicationAsync(
            userId,
            projectId,
            request,
            cancellationToken);

        if (result.Error == ProjectApplicationSubmissionError.StudentUnavailable)
        {
            return Forbid();
        }

        if (result.Error == ProjectApplicationSubmissionError.ProjectNotFound)
        {
            return NotFound();
        }

        if (result.Error == ProjectApplicationSubmissionError.ProjectUnavailable)
        {
            return Conflict(new ProblemDetails
            {
                Title = "Project is not accepting applications",
                Detail = "Applications can only be submitted to Open or InProgress projects."
            });
        }

        if (result.Error == ProjectApplicationSubmissionError.OwnProject)
        {
            return Conflict(new ProblemDetails
            {
                Title = "Cannot apply to your own project"
            });
        }

        if (result.Error == ProjectApplicationSubmissionError.DuplicateApplication)
        {
            return Conflict(new ProblemDetails
            {
                Title = "Application already exists",
                Detail = "You have already applied to this project."
            });
        }

        if (result.Application is null)
        {
            return Problem();
        }

        return StatusCode(StatusCodes.Status201Created, result.Application);
    }

    [HttpGet("my-applications")]
    [Authorize(Roles = "Student")]
    [ProducesResponseType(typeof(IReadOnlyList<ProjectApplicationDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<ActionResult<IReadOnlyList<ProjectApplicationDto>>> GetMyApplications(
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var applications = await _projectService.GetMyApplicationsAsync(userId, cancellationToken);
        return Ok(applications);
    }

    [HttpGet("{projectId:long}/applications")]
    [ProducesResponseType(typeof(IReadOnlyList<ProjectApplicantDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<IReadOnlyList<ProjectApplicantDto>>> GetProjectApplications(
        long projectId,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _projectService.GetProjectApplicationsAsync(
            userId,
            projectId,
            cancellationToken);

        if (result.Error == ProjectApplicationsForProjectError.NotFound)
        {
            return NotFound();
        }

        if (result.Error == ProjectApplicationsForProjectError.NotCreator)
        {
            return Forbid();
        }

        if (result.Applications is null)
        {
            return Problem();
        }

        return Ok(result.Applications);
    }

    [HttpPatch("{projectId:long}/applications/{applicationId:long}/accept")]
    [ProducesResponseType(typeof(ProjectApplicationDecisionDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status409Conflict)]
    public async Task<ActionResult<ProjectApplicationDecisionDto>> AcceptApplication(
        long projectId,
        long applicationId,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _projectService.AcceptApplicationAsync(
            userId,
            projectId,
            applicationId,
            cancellationToken);

        if (result.Error == ProjectApplicationDecisionError.ProjectNotFound
            || result.Error == ProjectApplicationDecisionError.ApplicationNotFound)
        {
            return NotFound();
        }

        if (result.Error == ProjectApplicationDecisionError.NotCreator)
        {
            return Forbid();
        }

        if (result.Error is not null)
        {
            return Conflict(new ProblemDetails
            {
                Title = result.Error switch
                {
                    ProjectApplicationDecisionError.InvalidApplicationState =>
                        "Application is no longer pending",
                    ProjectApplicationDecisionError.ProjectUnavailable =>
                        "Project is not accepting members",
                    ProjectApplicationDecisionError.TeamCapacityFull =>
                        "Project team is full",
                    ProjectApplicationDecisionError.AlreadyMember =>
                        "Applicant is already a team member",
                    _ => "Application could not be accepted"
                }
            });
        }

        if (result.Decision is null)
        {
            return Problem();
        }

        return Ok(result.Decision);
    }

    [HttpPatch("{projectId:long}/applications/{applicationId:long}/reject")]
    [ProducesResponseType(typeof(ProjectApplicationDecisionDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status409Conflict)]
    public async Task<ActionResult<ProjectApplicationDecisionDto>> RejectApplication(
        long projectId,
        long applicationId,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _projectService.RejectApplicationAsync(
            userId,
            projectId,
            applicationId,
            cancellationToken);

        if (result.Error == ProjectApplicationDecisionError.ProjectNotFound
            || result.Error == ProjectApplicationDecisionError.ApplicationNotFound)
        {
            return NotFound();
        }

        if (result.Error == ProjectApplicationDecisionError.NotCreator)
        {
            return Forbid();
        }

        if (result.Error is not null)
        {
            return Conflict(new ProblemDetails
            {
                Title = result.Error == ProjectApplicationDecisionError.InvalidApplicationState
                    ? "Application is no longer pending"
                    : "Application could not be rejected"
            });
        }

        if (result.Decision is null)
        {
            return Problem();
        }

        return Ok(result.Decision);
    }

    [HttpGet("{projectId:long}/members")]
    [ProducesResponseType(typeof(IReadOnlyList<ProjectTeamMemberDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<IReadOnlyList<ProjectTeamMemberDto>>> GetProjectMembers(
        long projectId,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var members = await _projectService.GetProjectMembersAsync(
            userId,
            projectId,
            cancellationToken);

        if (members is null)
        {
            return NotFound();
        }

        return Ok(members);
    }

    [HttpGet("my-teams")]
    [Authorize(Roles = "Student")]
    [ProducesResponseType(typeof(IReadOnlyList<MyProjectTeamDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    public async Task<ActionResult<IReadOnlyList<MyProjectTeamDto>>> GetMyTeams(
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var teams = await _projectService.GetMyTeamsAsync(userId, cancellationToken);
        return Ok(teams);
    }

    private bool TryGetUserId(out long userId)
    {
        return long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out userId);
    }
}