class PublicUserProfile {
  const PublicUserProfile({
    required this.userId,
    required this.fullName,
    required this.universityName,
    this.profileImageUrl,
    this.departmentName,
    this.degreeProgram,
    this.semester,
    this.graduationYear,
    this.bio,
    this.skills = const [],
  });

  final int userId;
  final String fullName;
  final String? profileImageUrl;
  final String? departmentName;
  final String universityName;
  final String? degreeProgram;
  final int? semester;
  final int? graduationYear;
  final String? bio;
  final List<String> skills;

  factory PublicUserProfile.fromJson(Map<String, dynamic> json) {
    final userId = json['userID'];
    final fullName = json['fullName'];
    final universityName = json['universityName'];
    final profileImageUrl = json['profileImageUrl'];
    final departmentName = json['departmentName'];
    final degreeProgram = json['degreeProgram'];
    final semester = json['semester'];
    final graduationYear = json['graduationYear'];
    final bio = json['bio'];
    final skillsValue = json['skills'] ?? const <dynamic>[];
    if (userId is! num ||
        fullName is! String ||
        universityName is! String ||
        (profileImageUrl != null && profileImageUrl is! String) ||
        (departmentName != null && departmentName is! String) ||
        (degreeProgram != null && degreeProgram is! String) ||
        (semester != null && semester is! num) ||
        (graduationYear != null && graduationYear is! num) ||
        (bio != null && bio is! String) ||
        skillsValue is! List ||
        skillsValue.any((skill) => skill is! String)) {
      throw const FormatException(
        'The server returned an invalid user profile.',
      );
    }

    return PublicUserProfile(
      userId: userId.toInt(),
      fullName: fullName,
      profileImageUrl: profileImageUrl as String?,
      departmentName: departmentName as String?,
      universityName: universityName,
      degreeProgram: degreeProgram as String?,
      semester: (semester as num?)?.toInt(),
      graduationYear: (graduationYear as num?)?.toInt(),
      bio: bio as String?,
      skills: List<String>.unmodifiable(skillsValue.cast<String>()),
    );
  }
}
