class Department {
  const Department({
    required this.departmentId,
    required this.departmentName,
    required this.departmentCode,
  });

  final int departmentId;
  final String departmentName;
  final String departmentCode;

  factory Department.fromJson(Map<String, dynamic> json) {
    return Department(
      departmentId: _requiredInt(json, 'departmentID'),
      departmentName: _requiredString(json, 'departmentName'),
      departmentCode: _requiredString(json, 'departmentCode'),
    );
  }

  static int _requiredInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is num) return value.toInt();
    throw FormatException('The department response is missing $key.');
  }

  static String _requiredString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String) return value;
    throw FormatException('The department response is missing $key.');
  }
}
