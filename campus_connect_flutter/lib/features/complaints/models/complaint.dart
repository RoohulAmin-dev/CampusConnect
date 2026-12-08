class Complaint {
  const Complaint({
    required this.id,
    required this.departmentId,
    required this.departmentName,
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    required this.status,
    required this.createdAt,
  });

  final int id;
  final int departmentId;
  final String departmentName;
  final String title;
  final String description;
  final String category;
  final String priority;
  final String status;
  final DateTime createdAt;

  factory Complaint.fromJson(Map<String, dynamic> json) {
    final id = json['complaintID'];
    final departmentId = json['departmentID'];
    final createdAtValue = json['createdAt'];
    final title = json['title'];
    final description = json['description'];
    final departmentName = json['departmentName'];
    final category = json['category'];
    final priority = json['priority'];
    final status = json['status'];
    if (id is! num ||
        departmentId is! num ||
        createdAtValue is! String ||
        title is! String ||
        description is! String ||
        departmentName is! String ||
        category is! String ||
        priority is! String ||
        status is! String) {
      throw const FormatException('The server returned an invalid complaint.');
    }

    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'The server returned an invalid complaint date.',
      );
    }

    return Complaint(
      id: id.toInt(),
      departmentId: departmentId.toInt(),
      departmentName: departmentName,
      title: title,
      description: description,
      category: category,
      priority: priority,
      status: status,
      createdAt: createdAt,
    );
  }
}
