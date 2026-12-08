namespace CampusConnect.API.DTOs.Community;

public static class CommunityPostCategories
{
    public const string Announcements = "Announcements";
    public const string StudyGroups = "StudyGroups";
    public const string CampusLife = "CampusLife";

    public static bool IsSupported(string? category) =>
        category is Announcements or StudyGroups or CampusLife;
}
