using CampusConnect.API.DTOs.Users;

namespace CampusConnect.API.DTOs.Auth;

public sealed record LoginResponse(
    string AccessToken,
    string TokenType,
    DateTime ExpiresAtUtc,
    UserProfileResponse User);
