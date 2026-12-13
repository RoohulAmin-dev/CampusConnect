abstract final class AppConfig {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:5000',
  );

  static const universityCode = String.fromEnvironment(
    'UNIVERSITY_CODE',
    defaultValue: 'NU-NOW',
  );

  static const universityName = String.fromEnvironment(
    'UNIVERSITY_NAME',
    defaultValue: 'Northern University Nowshera',
  );
}
