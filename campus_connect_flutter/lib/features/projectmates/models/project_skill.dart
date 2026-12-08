class ProjectSkill {
  const ProjectSkill({required this.id, required this.name});

  final int id;
  final String name;

  factory ProjectSkill.fromJson(Map<String, dynamic> json) {
    final id = json['skillID'];
    final name = json['skillName'];
    if (id is! num || name is! String) {
      throw const FormatException('The server returned an invalid project skill.');
    }
    return ProjectSkill(id: id.toInt(), name: name);
  }
}
