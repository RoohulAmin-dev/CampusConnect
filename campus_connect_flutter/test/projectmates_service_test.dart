import 'dart:convert';

import 'package:campus_connect_app/core/network/api_client.dart';
import 'package:campus_connect_app/core/storage/credential_store.dart';
import 'package:campus_connect_app/features/projectmates/data/projectmates_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  late _MemoryCredentialStore credentialStore;

  setUp(() {
    credentialStore = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'projectmates-test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
  });

  test('project search sends supported filters and bearer token', () async {
    late http.BaseRequest capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request;
      return http.Response('[]', 200);
    });

    final projects = await service.getProjects(
      search: '  robotics  ',
      skillId: 9,
    );

    expect(projects, isEmpty);
    expect(capturedRequest.url.path, '/api/projects');
    expect(capturedRequest.url.queryParameters, {
      'search': 'robotics',
      'skillId': '9',
    });
    expect(
      capturedRequest.headers['authorization'],
      'Bearer projectmates-test-token',
    );
  });

  test('project creation uses the backend DTO field names', () async {
    late http.Request capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request as http.Request;
      return http.Response(jsonEncode(_projectResponse), 201);
    });

    final project = await service.createProject(
      title: '  Robotics Lab  ',
      description: '  Build a campus robot.  ',
      projectType: 'Research',
      teamCapacity: 5,
      requiredSkillIds: [3, 9],
    );

    expect(project.id, 12);
    expect(capturedRequest.method, 'POST');
    expect(capturedRequest.url.path, '/api/projects');
    expect(jsonDecode(capturedRequest.body), {
      'title': 'Robotics Lab',
      'description': 'Build a campus robot.',
      'projectType': 'Research',
      'teamCapacity': 5,
      'requiredSkillIDs': [3, 9],
    });
  });

  test('application and owner decisions use the existing endpoints', () async {
    final requests = <http.BaseRequest>[];
    final service = _service(credentialStore, (request) async {
      requests.add(request);
      if (request.method == 'POST') {
        return http.Response(jsonEncode(_applicationResponse), 201);
      }
      return http.Response('', 204);
    });

    final application = await service.submitApplication(
      projectId: 12,
      message: '  I would like to join.  ',
    );
    await service.acceptApplication(projectId: 12, applicationId: 35);
    await service.rejectApplication(projectId: 12, applicationId: 36);

    expect(application.id, 35);
    expect(requests[0].method, 'POST');
    expect(requests[0].url.path, '/api/projects/12/applications');
    expect(jsonDecode((requests[0] as http.Request).body), {
      'applicationMessage': 'I would like to join.',
    });
    expect(requests[1].method, 'PATCH');
    expect(requests[1].url.path, '/api/projects/12/applications/35/accept');
    expect(requests[2].method, 'PATCH');
    expect(requests[2].url.path, '/api/projects/12/applications/36/reject');
  });

  test(
    'my teams parses the API response rather than fabricated data',
    () async {
      final service = _service(
        credentialStore,
        (_) async => http.Response(
          jsonEncode([
            {
              'projectID': 12,
              'projectTitle': 'Robotics Lab',
              'projectDescription': 'Build a campus robot.',
              'projectCreator': 'Project Owner',
              'projectStatus': 'Open',
              'teamCapacity': 5,
              'currentMemberCount': 2,
              'joinedAt': '2026-03-03T11:00:00Z',
            },
          ]),
          200,
        ),
      );

      final teams = await service.getMyTeams();

      expect(teams.single.projectId, 12);
      expect(teams.single.currentMemberCount, 2);
      expect(teams.single.status, 'Open');
    },
  );
}

const _projectResponse = {
  'projectID': 12,
  'title': 'Robotics Lab',
  'description': 'Build a campus robot.',
  'projectType': 'Research',
  'teamCapacity': 5,
  'projectStatus': 'Open',
  'creatorName': 'Project Owner',
  'requiredSkills': [],
  'createdAt': '2026-03-03T11:00:00Z',
};

const _applicationResponse = {
  'applicationID': 35,
  'projectID': 12,
  'projectTitle': 'Robotics Lab',
  'projectCreatorName': 'Project Owner',
  'applicationMessage': 'I would like to join.',
  'applicationStatus': 'Pending',
  'appliedAt': '2026-03-03T11:00:00Z',
};

ProjectMatesService _service(
  CredentialStore credentialStore,
  Future<http.Response> Function(http.BaseRequest) handler,
) {
  return ProjectMatesService(
    apiClient: ApiClient(
      baseUrl: 'http://localhost:5000',
      credentialStore: credentialStore,
      httpClient: _FakeHttpClient(handler),
    ),
  );
}

class _MemoryCredentialStore implements CredentialStore {
  _MemoryCredentialStore(this.credentials);

  StoredCredentials? credentials;

  @override
  Future<void> clear() async => credentials = null;

  @override
  Future<StoredCredentials?> read() async => credentials;

  @override
  Future<void> write(StoredCredentials value) async {
    credentials = value;
  }
}

class _FakeHttpClient extends http.BaseClient {
  _FakeHttpClient(this.handler);

  final Future<http.Response> Function(http.BaseRequest) handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await handler(request);
    return http.StreamedResponse(
      Stream.value(utf8.encode(response.body)),
      response.statusCode,
      headers: response.headers,
      reasonPhrase: response.reasonPhrase,
    );
  }
}
