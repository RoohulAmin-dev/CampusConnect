using System.Security.Claims;
using CampusConnect.API.DTOs.Messages;
using CampusConnect.API.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CampusConnect.API.Controllers;

[ApiController]
[Route("api/messages")]
[Authorize]
public sealed class MessagesController : ControllerBase
{
    private const int DefaultTake = 50;
    private const int MaximumTake = 100;

    private readonly MessagingService _messagingService;

    public MessagesController(MessagingService messagingService)
    {
        _messagingService = messagingService;
    }

    [HttpGet("conversations")]
    [ProducesResponseType(typeof(IReadOnlyList<ConversationSummaryDto>), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    public async Task<ActionResult<IReadOnlyList<ConversationSummaryDto>>> GetConversations(
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var conversations = await _messagingService.GetConversationsAsync(userId, cancellationToken);
        return Ok(conversations);
    }

    [HttpPost("conversations")]
    [ProducesResponseType(typeof(ConversationDetailsDto), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ConversationDetailsDto), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<ConversationDetailsDto>> StartConversation(
        StartConversationRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _messagingService.StartConversationAsync(
            userId,
            request.OtherUserID,
            cancellationToken);

        if (result.Error != MessagingError.None || result.Conversation is null)
        {
            return MapError(result.Error);
        }

        if (result.Created)
        {
            return Created(
                $"/api/messages/conversations/{result.Conversation.ConversationID}",
                result.Conversation);
        }

        return Ok(result.Conversation);
    }

    [HttpGet("conversations/{conversationId:long}")]
    [ProducesResponseType(typeof(ConversationDetailsDto), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<ConversationDetailsDto>> GetConversation(
        long conversationId,
        CancellationToken cancellationToken,
        int skip = 0,
        int take = DefaultTake)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        if (skip < 0 || take < 1 || take > MaximumTake)
        {
            return BadRequest(new ProblemDetails
            {
                Title = "Invalid pagination.",
                Detail = "Use skip >= 0 and take between 1 and 100."
            });
        }

        var result = await _messagingService.GetConversationAsync(
            userId,
            conversationId,
            skip,
            take,
            cancellationToken);

        if (result.Error != MessagingError.None || result.Conversation is null)
        {
            return MapError(result.Error);
        }

        return Ok(result.Conversation);
    }

    [HttpPost("conversations/{conversationId:long}/messages")]
    [ProducesResponseType(typeof(MessageDto), StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status403Forbidden)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<MessageDto>> SendMessage(
        long conversationId,
        SendMessageRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _messagingService.SendMessageAsync(
            userId,
            conversationId,
            request.Content,
            cancellationToken);

        if (result.Error != MessagingError.None || result.Message is null)
        {
            return MapError(result.Error);
        }

        return Created(
            $"/api/messages/conversations/{conversationId}/messages/{result.Message.MessageID}",
            result.Message);
    }

    [HttpPut("conversations/{conversationId:long}/read")]
    [ProducesResponseType(typeof(ConversationReadResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<ConversationReadResponse>> MarkConversationRead(
        long conversationId,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
        {
            return Unauthorized();
        }

        var result = await _messagingService.MarkConversationReadAsync(
            userId,
            conversationId,
            cancellationToken);

        if (result.Error != MessagingError.None || result.Response is null)
        {
            return MapError(result.Error);
        }

        return Ok(result.Response);
    }

    private ActionResult MapError(MessagingError error)
    {
        return error switch
        {
            MessagingError.SelfConversation => BadRequest(new ProblemDetails
            {
                Title = "Invalid conversation.",
                Detail = "You cannot start a conversation with yourself."
            }),
            MessagingError.InvalidContent => BadRequest(new ProblemDetails
            {
                Title = "Invalid message.",
                Detail = "Message content must be between 1 and 2000 characters."
            }),
            MessagingError.UserUnavailable => BadRequest(new ProblemDetails
            {
                Title = "User unavailable.",
                Detail = "This user is unavailable for messaging."
            }),
            MessagingError.AccountUnavailable => StatusCode(
                StatusCodes.Status403Forbidden,
                new ProblemDetails
                {
                    Title = "Account unavailable.",
                    Detail = "Your account is not available for messaging."
                }),
            MessagingError.UserNotFound => NotFound(new ProblemDetails
            {
                Title = "User not found.",
                Detail = "The requested user does not exist."
            }),
            _ => NotFound(new ProblemDetails
            {
                Title = "Conversation not found.",
                Detail = "The requested conversation does not exist."
            })
        };
    }

    private bool TryGetUserId(out long userId)
    {
        return long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out userId);
    }
}
