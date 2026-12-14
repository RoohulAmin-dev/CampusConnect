class ComplaintDetails {
  const ComplaintDetails({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.status,
    required this.priority,
    required this.departmentName,
    required this.createdAt,
    required this.statusHistory,
    required this.officialResponses,
    this.updatedAt,
    this.attachments = const [],
  });

  final int id;
  final String title;
  final String description;
  final String category;
  final String status;
  final String priority;
  final String departmentName;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final List<ComplaintHistoryEntry> statusHistory;
  final List<OfficialComplaintResponse> officialResponses;
  final List<ComplaintAttachment> attachments;

  factory ComplaintDetails.fromJson(Map<String, dynamic> json) {
    final id = json['complaintID'];
    final title = json['title'];
    final description = json['description'];
    final category = json['category'];
    final status = json['status'];
    final priority = json['priority'];
    final departmentName = json['departmentName'];
    final createdAtValue = json['createdAt'];
    final updatedAtValue = json['updatedAt'];
    final statusHistoryValue = json['statusHistory'];
    final responsesValue = json['officialResponses'];
    final attachmentsValue = json['attachments'];
    if (id is! num ||
        title is! String ||
        description is! String ||
        category is! String ||
        status is! String ||
        priority is! String ||
        departmentName is! String ||
        createdAtValue is! String ||
        (updatedAtValue != null && updatedAtValue is! String) ||
        statusHistoryValue is! List ||
        responsesValue is! List ||
        (attachmentsValue != null && attachmentsValue is! List)) {
      throw const FormatException(
        'The server returned invalid complaint details.',
      );
    }

    final createdAt = DateTime.tryParse(createdAtValue);
    final updatedAt = updatedAtValue == null
        ? null
        : DateTime.tryParse(updatedAtValue as String);
    if (createdAt == null || (updatedAtValue != null && updatedAt == null)) {
      throw const FormatException(
        'The server returned an invalid complaint date.',
      );
    }

    return ComplaintDetails(
      id: id.toInt(),
      title: title,
      description: description,
      category: category,
      status: status,
      priority: priority,
      departmentName: departmentName,
      createdAt: createdAt,
      updatedAt: updatedAt,
      statusHistory: List<ComplaintHistoryEntry>.unmodifiable(
        statusHistoryValue.map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException(
              'The server returned invalid complaint history.',
            );
          }
          return ComplaintHistoryEntry.fromJson(item);
        }),
      ),
      officialResponses: List<OfficialComplaintResponse>.unmodifiable(
        responsesValue.map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException(
              'The server returned invalid complaint responses.',
            );
          }
          return OfficialComplaintResponse.fromJson(item);
        }),
      ),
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

class ComplaintAttachment {
  const ComplaintAttachment({
    required this.id,
    required this.imageUrl,
    required this.createdAt,
    this.fileType,
  });

  final int id;
  final String imageUrl;
  final String? fileType;
  final DateTime createdAt;

  factory ComplaintAttachment.fromJson(Map<String, dynamic> json) {
    final id = json['attachmentID'];
    final imageUrl = json['imageUrl'];
    final fileType = json['fileType'];
    final createdAtValue = json['createdAt'];
    if (id is! num ||
        imageUrl is! String ||
        (fileType != null && fileType is! String) ||
        createdAtValue is! String) {
      throw const FormatException(
        'The server returned invalid complaint evidence.',
      );
    }
    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'The server returned an invalid complaint evidence date.',
      );
    }
    return ComplaintAttachment(
      id: id.toInt(),
      imageUrl: imageUrl,
      fileType: fileType as String?,
      createdAt: createdAt,
    );
  }
}

class ComplaintHistoryEntry {
  const ComplaintHistoryEntry({
    required this.status,
    required this.changedAt,
    required this.changedByName,
    this.previousStatus,
    this.remarks,
  });

  final String? previousStatus;
  final String status;
  final String? remarks;
  final DateTime changedAt;
  final String changedByName;

  factory ComplaintHistoryEntry.fromJson(Map<String, dynamic> json) {
    final previousStatus = json['previousStatus'];
    final status = json['status'];
    final remarks = json['remarks'];
    final changedAtValue = json['changedAt'];
    final changedByName = json['changedByName'];
    if ((previousStatus != null && previousStatus is! String) ||
        status is! String ||
        (remarks != null && remarks is! String) ||
        changedAtValue is! String ||
        changedByName is! String) {
      throw const FormatException(
        'The server returned invalid complaint history.',
      );
    }
    final changedAt = DateTime.tryParse(changedAtValue);
    if (changedAt == null) {
      throw const FormatException(
        'The server returned an invalid complaint history date.',
      );
    }
    return ComplaintHistoryEntry(
      previousStatus: previousStatus as String?,
      status: status,
      remarks: remarks as String?,
      changedAt: changedAt,
      changedByName: changedByName,
    );
  }
}

class OfficialComplaintResponse {
  const OfficialComplaintResponse({
    required this.responseText,
    required this.representativeName,
    required this.createdAt,
  });

  final String responseText;
  final String representativeName;
  final DateTime createdAt;

  factory OfficialComplaintResponse.fromJson(Map<String, dynamic> json) {
    final responseText = json['responseText'];
    final representativeName = json['representativeName'];
    final createdAtValue = json['createdAt'];
    if (responseText is! String ||
        representativeName is! String ||
        createdAtValue is! String) {
      throw const FormatException(
        'The server returned an invalid official complaint response.',
      );
    }
    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'The server returned an invalid complaint response date.',
      );
    }
    return OfficialComplaintResponse(
      responseText: responseText,
      representativeName: representativeName,
      createdAt: createdAt,
    );
  }
}
