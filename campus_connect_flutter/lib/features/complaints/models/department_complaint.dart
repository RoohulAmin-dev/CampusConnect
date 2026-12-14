import 'complaint_details.dart';

class DepartmentComplaint {
  const DepartmentComplaint({
    required this.id,
    required this.studentName,
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    required this.status,
    required this.createdAt,
    this.attachments = const [],
  });

  final int id;
  final String studentName;
  final String title;
  final String description;
  final String category;
  final String priority;
  final String status;
  final DateTime createdAt;
  final List<ComplaintAttachment> attachments;

  factory DepartmentComplaint.fromJson(Map<String, dynamic> json) {
    final id = json['complaintID'];
    final studentName = json['studentName'];
    final title = json['title'];
    final description = json['description'];
    final category = json['category'];
    final priority = json['priority'];
    final status = json['status'];
    final createdAtValue = json['createdAt'];
    final attachmentsValue = json['attachments'];
    if (id is! num ||
        studentName is! String ||
        title is! String ||
        description is! String ||
        category is! String ||
        priority is! String ||
        status is! String ||
        createdAtValue is! String ||
        (attachmentsValue != null && attachmentsValue is! List)) {
      throw const FormatException(
        'The server returned an invalid department complaint.',
      );
    }

    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'The server returned an invalid department complaint date.',
      );
    }

    return DepartmentComplaint(
      id: id.toInt(),
      studentName: studentName,
      title: title,
      description: description,
      category: category,
      priority: priority,
      status: status,
      createdAt: createdAt,
      attachments: attachmentsValue == null
          ? const []
          : List<ComplaintAttachment>.unmodifiable(
              (attachmentsValue as List).map((item) {
                if (item is! Map<String, dynamic>) {
                  throw const FormatException(
                    'The server returned invalid complaint evidence.',
                  );
                }
                return ComplaintAttachment.fromJson(item);
              }),
            ),
    );
  }
}
