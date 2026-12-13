import 'dart:convert';

import 'package:campus_connect_app/app/campus_connect_app.dart';
import 'package:campus_connect_app/core/network/api_client.dart';
import 'package:campus_connect_app/core/storage/credential_store.dart';
import 'package:campus_connect_app/features/admin/data/admin_approval_service.dart';
import 'package:campus_connect_app/features/community/data/community_service.dart';
import 'package:campus_connect_app/features/complaints/data/complaint_service.dart';
import 'package:campus_connect_app/features/marketplace/data/marketplace_service.dart';
import 'package:campus_connect_app/features/projectmates/data/projectmates_service.dart';
import 'package:campus_connect_app/features/auth/data/auth_service.dart';
import 'package:campus_connect_app/features/auth/presentation/session_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('sign-in and student registration screens are reachable', (
    tester,
  ) async {
    final session = await _createSession(
      store: _MemoryCredentialStore(),
      handler: (_) async => http.Response('{}', 500),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(_testApp(session));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('University code'), findsOneWidget);
    await tester.ensureVisible(find.text('Create an account'));
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();

    expect(find.text('Create your student account'), findsOneWidget);
    expect(find.text('Registration number'), findsOneWidget);
    expect(
      find.text(
        'New accounts require university administrator approval before sign-in.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('registration success shows pending approval confirmation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final session = await _createSession(
      store: _MemoryCredentialStore(),
      handler: (request) async {
        if (request.method == 'GET' && request.url.path == '/api/departments') {
          return http.Response(
            jsonEncode([
              {
                'departmentID': 1,
                'departmentName': 'Computer Science',
                'departmentCode': 'CS',
              },
              {
                'departmentID': 2,
                'departmentName': 'Electrical Engineering',
                'departmentCode': 'EE',
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        expect(request.method, 'POST');
        expect(request.url.path, '/api/auth/register');
        return http.Response(
          jsonEncode({
            'userID': 81,
            'universityCode': 'NU-NOW',
            'registrationNo': '0081-NUN-0081',
            'email': 'new.student@example.edu',
            'accountStatus': 'Pending',
            'message': 'Registration submitted. An administrator must approve the account before login.',
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      },
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(_testApp(session));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();

    // University is preselected, departments should load automatically
    await tester.pumpAndSettle();
    // Select a department from the dropdown
    await tester.tap(find.byKey(const Key('department-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Computer Science (CS)').last);
    await tester.pumpAndSettle();
    
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '0081-NUN-0081');
    await tester.enterText(fields.at(1), 'New Student');
    await tester.enterText(fields.at(2), 'new.student@example.edu');
    await tester.enterText(fields.at(3), 'secure-password');
    await tester.ensureVisible(find.text('Create student account'));
    await tester.tap(find.text('Create student account'));
    await tester.pumpAndSettle();

    expect(
      find.text('Your registration has been submitted successfully.'),
      findsOneWidget,
    );
    expect(find.text('Pending approval'), findsOneWidget);
    expect(find.text('Return to Login'), findsOneWidget);
  });

  testWidgets('login displays the server pending approval message', (
    tester,
  ) async {
    await _expectLoginErrorMessage(
      tester,
      'Your registration is awaiting administrator approval.',
    );
  });

  testWidgets('login displays the server rejected account message', (
    tester,
  ) async {
    await _expectLoginErrorMessage(
      tester,
      'Your registration was rejected. Please contact your university administrator.',
    );
  });

  test('administrator login accepts the Administrator role', () async {
    final store = _MemoryCredentialStore();
    final apiClient = ApiClient(
      baseUrl: 'http://localhost:5000',
      credentialStore: store,
      httpClient: _FakeHttpClient((_) async {
        return http.Response(
          jsonEncode({
            'accessToken': 'administrator-token',
            'tokenType': 'Bearer',
            'expiresAtUtc': DateTime.now()
                .toUtc()
                .add(const Duration(hours: 1))
                .toIso8601String(),
            'user': _administratorResponse,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final authService = AuthService(
      apiClient: apiClient,
      credentialStore: store,
    );

    final session = await authService.login(
      universityCode: 'UNI',
      email: 'administrator@example.edu',
      password: 'secure-password',
    );

    expect(session.user.isAdministrator, isTrue);
    expect(store.credentials?.accessToken, 'administrator-token');
  });

  testWidgets('mobile navigation drawer opens the Marketplace feed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    final session = await _createSession(
      store: store,
      handler: (request) async => http.Response(
        request.url.path == '/api/users/me'
            ? jsonEncode(_studentResponse)
            : '[]',
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(_testApp(session));
    await tester.pumpAndSettle();

    expect(find.text('Overview'), findsWidgets);
    expect(find.byKey(const Key('navigation-menu-button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('navigation-menu-button')));
    await tester.pumpAndSettle();
    expect(find.text('Marketplace'), findsOneWidget);

    await tester.tap(find.text('Marketplace'));
    await tester.pumpAndSettle();
    expect(find.text('Campus Marketplace'), findsOneWidget);
    expect(find.text('Search listings'), findsOneWidget);
  });

  testWidgets('profile and settings display account data and apply theme', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    final session = await _createSession(
      store: store,
      handler: (request) async => http.Response(
        request.url.path == '/api/users/me'
            ? jsonEncode(_studentResponse)
            : '[]',
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(_testApp(session));
    await tester.pumpAndSettle();

    await tester.tap(find.text('My Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Registration number'), findsOneWidget);
    expect(find.text('0042-NUN-0042'), findsOneWidget);
    expect(find.text('CampusConnect ID'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('University account'), findsOneWidget);
    expect(find.text('student@example.edu'), findsWidgets);
    await tester.tap(find.text('Dark mode'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Appearance'))).brightness,
      Brightness.dark,
    );

    await tester.ensureVisible(find.text('Sign out'));
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('overview shows live dashboard sections and quick actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    final session = await _createSession(
      store: store,
      handler: (request) async => http.Response(
        request.url.path == '/api/users/me'
            ? jsonEncode(_studentResponse)
            : '[]',
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(_testApp(session));
    await tester.pumpAndSettle();

    expect(find.text('Quick Actions'), findsOneWidget);
    expect(find.text('Community Posts'), findsOneWidget);
    expect(find.text('Active Projects'), findsOneWidget);
    expect(find.text('Recent Community Activity'), findsOneWidget);
    expect(find.text('Upcoming Campus Events'), findsOneWidget);
    expect(find.text('148'), findsNothing);
    await tester.tap(find.text('Create a Post'));
    await tester.pumpAndSettle();
    expect(find.text('Community Feed'), findsOneWidget);
  });

  testWidgets('student can load and publish a community post', (tester) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    final posts = <Map<String, dynamic>>[_communityPostResponse];
    Map<String, dynamic>? submittedPost;
    var feedRequestCount = 0;
    Future<http.Response> apiHandler(http.BaseRequest request) async {
      if (request.url.path == '/api/users/me') {
        return http.Response(
          jsonEncode(_studentResponse),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/community/posts' &&
          request.method == 'GET') {
        feedRequestCount++;
        return http.Response(
          jsonEncode(posts),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/community/posts' &&
          request.method == 'POST') {
        expect(request.headers['Authorization'], 'Bearer test-token');
        submittedPost =
            jsonDecode((request as http.Request).body) as Map<String, dynamic>;
        final response = <String, dynamic>{
          'postID': 102,
          'title': null,
          'content': submittedPost!['content'],
          'authorName': 'Test Student',
          'createdAt': DateTime.utc(2026, 12, 8, 12).toIso8601String(),
        };
        posts.insert(0, response);
        return http.Response(
          jsonEncode(response),
          201,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    }

    final session = await _createSession(store: store, handler: apiHandler);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      _testApp(
        session,
        communityService: CommunityService(
          apiClient: ApiClient(
            baseUrl: 'http://localhost:5000',
            credentialStore: store,
            httpClient: _FakeHttpClient(apiHandler),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('navigation-menu-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Community').last);
    await tester.pumpAndSettle();

    expect(find.text('Community Feed'), findsOneWidget);
    expect(find.text('Existing community post'), findsOneWidget);
    expect(find.text('Student Author'), findsOneWidget);
    await tester.tap(find.text('Create Post'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('community-post-content')),
        matching: find.byType(TextFormField),
      ),
      '  A new community update  ',
    );
    await tester.tap(find.text('Publish Post'));
    await tester.pumpAndSettle();

    expect(submittedPost, {
      'content': 'A new community update',
      'category': 'CampusLife',
    });
    expect(feedRequestCount, 3);
    expect(find.text('A new community update'), findsOneWidget);
    expect(find.text('Your post has been published.'), findsOneWidget);
  });

  testWidgets('student can filter, like, comment on, and report a post', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    final post = <String, dynamic>{
      ..._communityPostResponse,
      'category': 'CampusLife',
      'likeCount': 0,
      'commentCount': 0,
      'isLikedByCurrentUser': false,
    };
    String? requestedCategory;
    String? submittedComment;
    String? submittedReport;
    var likeMethod = '';

    Future<http.Response> apiHandler(http.BaseRequest request) async {
      if (request.url.path == '/api/users/me') {
        return http.Response(
          jsonEncode(_studentResponse),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/community/posts' &&
          request.method == 'GET') {
        requestedCategory = request.url.queryParameters['category'];
        return http.Response(
          jsonEncode(requestedCategory == null ? [post] : []),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/community/posts/101/likes') {
        likeMethod = request.method;
        return http.Response(
          jsonEncode({
            'postID': 101,
            'likeCount': 1,
            'commentCount': 0,
            'isLikedByCurrentUser': true,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/community/posts/101/comments' &&
          request.method == 'GET') {
        return http.Response('[]', 200);
      }
      if (request.url.path == '/api/community/posts/101/comments' &&
          request.method == 'POST') {
        final body =
            jsonDecode((request as http.Request).body) as Map<String, dynamic>;
        submittedComment = body['commentText'] as String;
        return http.Response(
          jsonEncode({
            'commentID': 22,
            'authorName': 'Test Student',
            'commentText': submittedComment,
            'createdAt': DateTime.utc(2026, 12, 8, 12).toIso8601String(),
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/community/posts/101/reports') {
        final body =
            jsonDecode((request as http.Request).body) as Map<String, dynamic>;
        submittedReport = body['reason'] as String;
        return http.Response('{}', 202);
      }
      return http.Response('{}', 404);
    }

    final session = await _createSession(store: store, handler: apiHandler);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      _testApp(
        session,
        communityService: CommunityService(
          apiClient: ApiClient(
            baseUrl: 'http://localhost:5000',
            credentialStore: store,
            httpClient: _FakeHttpClient(apiHandler),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('navigation-menu-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Community').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('like-post-101')));
    await tester.tap(find.byKey(const Key('like-post-101')));
    await tester.pumpAndSettle();
    expect(likeMethod, 'PUT');
    expect(find.text('Like (1)'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('comments-post-101')));
    await tester.tap(find.byKey(const Key('comments-post-101')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('community-comment-input')),
      'Thanks for sharing.',
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('community-comment-input')))
          .controller!
          .text,
      'Thanks for sharing.',
    );
    await tester.ensureVisible(find.text('Comment'));
    await tester.tap(find.text('Comment'));
    await tester.pumpAndSettle();
    expect(submittedComment, 'Thanks for sharing.');
    expect(find.text('Thanks for sharing.'), findsOneWidget);
    await tester.tap(find.byTooltip('Close comments'));
    await tester.pumpAndSettle();
    expect(find.text('Comments (1)'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Post options'));
    await tester.tap(find.byTooltip('Post options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Report post'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'This post is inappropriate.',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit report'));
    await tester.pumpAndSettle();
    expect(submittedReport, 'This post is inappropriate.');
    expect(
      find.text('Your report has been submitted for review.'),
      findsOneWidget,
    );

    await tester.ensureVisible(
      find.widgetWithText(ChoiceChip, 'Announcements'),
    );
    await tester.tap(find.widgetWithText(ChoiceChip, 'Announcements'));
    await tester.pumpAndSettle();
    expect(requestedCategory, 'Announcements');
    expect(find.text('No posts in this category yet.'), findsOneWidget);
  });

  testWidgets('student can open complaint details with history and responses', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    Future<http.Response> apiHandler(http.BaseRequest request) async {
      if (request.url.path == '/api/users/me') {
        return http.Response(
          jsonEncode(_studentResponse),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/complaints/my') {
        return http.Response(
          jsonEncode([_complaintResponse]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/complaints/15') {
        return http.Response(
          jsonEncode(_complaintDetailsResponse),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    }

    final session = await _createSession(store: store, handler: apiHandler);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      _testApp(
        session,
        complaintService: ComplaintService(
          apiClient: ApiClient(
            baseUrl: 'http://localhost:5000',
            credentialStore: store,
            httpClient: _FakeHttpClient(apiHandler),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('navigation-menu-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Complaints').last);
    await tester.pumpAndSettle();

    expect(find.text('Wi-Fi access point issue'), findsOneWidget);
    expect(find.text('UnderReview'), findsWidgets);
    await tester.tap(find.text('Wi-Fi access point issue'));
    await tester.pumpAndSettle();

    expect(find.text('Complaint History'), findsOneWidget);
    expect(find.text('Submitted'), findsWidgets);
    expect(find.text('Submitted → UnderReview'), findsOneWidget);
    expect(find.text('Official Responses'), findsOneWidget);
    expect(find.text('A technician has been assigned.'), findsOneWidget);
  });

  testWidgets('student submits a complaint and returns to refreshed list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    final complaints = <Map<String, dynamic>>[];
    Map<String, dynamic>? submittedBody;
    var listRequestCount = 0;
    Future<http.Response> apiHandler(http.BaseRequest request) async {
      if (request.url.path == '/api/users/me') {
        return http.Response(
          jsonEncode(_studentResponse),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/departments') {
        return http.Response(
          jsonEncode([
            {
              'departmentID': 3,
              'departmentName': 'IT Services',
              'departmentCode': 'IT',
            },
            {
              'departmentID': 4,
              'departmentName': 'Facilities',
              'departmentCode': 'FAC',
            },
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/complaints/my') {
        listRequestCount++;
        return http.Response(
          jsonEncode(complaints),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/complaints' && request.method == 'POST') {
        expect(request.headers['Authorization'], 'Bearer test-token');
        submittedBody =
            jsonDecode((request as http.Request).body) as Map<String, dynamic>;
        final response = <String, dynamic>{
          'complaintID': 21,
          'departmentID': 3,
          'departmentName': 'IT Services',
          'title': submittedBody!['title'],
          'description': submittedBody!['description'],
          'category': submittedBody!['category'],
          'priority': 'Normal',
          'status': 'Submitted',
          'createdAt': DateTime.utc(2026, 12, 8, 12).toIso8601String(),
        };
        complaints.add(response);
        return http.Response(
          jsonEncode(response),
          201,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    }

    final session = await _createSession(store: store, handler: apiHandler);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      _testApp(
        session,
        complaintService: ComplaintService(
          apiClient: ApiClient(
            baseUrl: 'http://localhost:5000',
            credentialStore: store,
            httpClient: _FakeHttpClient(apiHandler),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('navigation-menu-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Complaints').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit Complaint').first);
    await tester.pumpAndSettle();

    // Select department from dropdown
    await tester.ensureVisible(find.byKey(const Key('complaint-department-dropdown')));
    await tester.tap(find.byKey(const Key('complaint-department-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('IT Services (IT)').last);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Wi-Fi access point issue');
    await tester.enterText(fields.at(1), 'Connection drops in the library.');
    await tester.ensureVisible(find.byKey(const Key('complaint-category')));
    await tester.tap(find.byKey(const Key('complaint-category')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Other').last);
    await tester.tap(find.text('Other').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('submit-complaint-button')),
    );
    await tester.tap(find.byKey(const Key('submit-complaint-button')));
    await tester.pumpAndSettle();

    expect(submittedBody, {
      'departmentID': 3,
      'title': 'Wi-Fi access point issue',
      'description': 'Connection drops in the library.',
      'category': 'Other',
    });
    expect(listRequestCount, 3);
    expect(find.text('Wi-Fi access point issue'), findsOneWidget);
    expect(find.text('Your complaint has been submitted.'), findsOneWidget);
  });

  testWidgets('desktop sidebar is visible without opening a drawer', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    final session = await _createSession(
      store: store,
      handler: (request) async => http.Response(
        jsonEncode(_studentResponse),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(_testApp(session));
    await tester.pumpAndSettle();

    expect(find.text('CampusConnect'), findsOneWidget);
    expect(find.text('Community'), findsOneWidget);
    expect(find.byKey(const Key('navigation-menu-button')), findsNothing);
  });

  testWidgets('department representatives get their complaint queue', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    var currentComplaintStatus = 'UnderReview';
    var departmentQueueRequests = 0;
    String? submittedOfficialResponse;
    Future<http.Response> apiHandler(http.BaseRequest request) async {
      if (request.url.path == '/api/users/me') {
        return http.Response(
          jsonEncode(_representativeResponse),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/complaints/department') {
        departmentQueueRequests++;
        return http.Response(
          jsonEncode([
            {
              ..._departmentRepresentativeComplaint,
              'status': currentComplaintStatus,
            },
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/complaints/15/status') {
        final body = jsonDecode((request as http.Request).body);
        currentComplaintStatus = body['status'] as String;
        return http.Response(
          jsonEncode({
            'complaintID': 15,
            'previousStatus': 'UnderReview',
            'status': currentComplaintStatus,
            'assignedToUserID': 84,
            'updatedAt': DateTime.utc(2026, 12, 8, 12).toIso8601String(),
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/complaints/15/responses') {
        final body = jsonDecode((request as http.Request).body);
        submittedOfficialResponse = body['responseText'] as String;
        return http.Response(
          jsonEncode({
            'responseID': 4,
            'complaintID': 15,
            'responseText': submittedOfficialResponse,
            'representativeName': 'Department Representative',
            'createdAt': DateTime.utc(2026, 12, 8, 12).toIso8601String(),
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('', 404);
    }

    final session = await _createSession(store: store, handler: apiHandler);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      _testApp(
        session,
        complaintService: ComplaintService(
          apiClient: ApiClient(
            baseUrl: 'http://localhost:5000',
            credentialStore: store,
            httpClient: _FakeHttpClient(apiHandler),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('navigation-menu-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Complaints'));
    await tester.pumpAndSettle();

    expect(find.text('Department Complaint Queue'), findsOneWidget);
    expect(find.text('Wi-Fi access point issue'), findsNWidgets(2));
    expect(find.text('Student Reporter'), findsWidgets);
    expect(
      find.textContaining('does not provide complaint history'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.byKey(const Key('status-update-15')));
    await tester.tap(find.byKey(const Key('status-update-15')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('InProgress').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('update-department-complaint-status')),
    );
    await tester.tap(
      find.byKey(const Key('update-department-complaint-status')),
    );
    await tester.pumpAndSettle();

    expect(currentComplaintStatus, 'InProgress');
    expect(departmentQueueRequests, 3);

    await tester.ensureVisible(
      find.byKey(const Key('department-official-response')),
    );
    await tester.enterText(
      find.byKey(const Key('department-official-response')),
      'A technician has been assigned.',
    );
    await tester.ensureVisible(
      find.byKey(const Key('send-department-official-response')),
    );
    await tester.tap(
      find.byKey(const Key('send-department-official-response')),
    );
    await tester.pumpAndSettle();

    expect(submittedOfficialResponse, 'A technician has been assigned.');
    expect(departmentQueueRequests, 4);
  });

  testWidgets('administrator approves a pending registration from the queue', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    final decidedRegistrationIds = <int>{};
    Future<http.Response> apiHandler(http.BaseRequest request) async {
      if (request.url.path == '/api/users/me') {
        return http.Response(
          jsonEncode(_administratorResponse),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/admin/registrations/pending') {
        return http.Response(
          jsonEncode(
            [_pendingRegistrationResponse, _pendingRegistrationResponseTwo]
                .where(
                  (registration) =>
                      !decidedRegistrationIds.contains(registration['userID']),
                )
                .toList(),
          ),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.method == 'PATCH' &&
          (request.url.path == '/api/admin/registrations/71/approve' ||
              request.url.path == '/api/admin/registrations/72/reject')) {
        expect(request.headers['Authorization'], 'Bearer test-token');
        final registrationId = request.url.path.contains('/71/') ? 71 : 72;
        decidedRegistrationIds.add(registrationId);
        return http.Response(
          jsonEncode({
            'userID': registrationId,
            'accountStatus': registrationId == 71 ? 'Approved' : 'Rejected',
            'isActive': registrationId == 71,
            'updatedAt': DateTime.now().toUtc().toIso8601String(),
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    }

    final session = await _createSession(store: store, handler: apiHandler);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      _testApp(
        session,
        adminApprovalService: AdminApprovalService(
          apiClient: ApiClient(
            baseUrl: 'http://localhost:5000',
            credentialStore: store,
            httpClient: _FakeHttpClient(apiHandler),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('navigation-menu-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pending Registrations').last);
    await tester.pumpAndSettle();

    expect(find.text('Pending Student'), findsOneWidget);
    expect(find.text('pending.student@example.edu'), findsOneWidget);
    await tester.tap(find.text('Approve').first);
    await tester.pumpAndSettle();
    expect(find.text('Approve registration?'), findsOneWidget);
    await tester.tap(find.text('Approve').last);
    await tester.pumpAndSettle();

    expect(decidedRegistrationIds, contains(71));
    expect(find.text('Pending Student is approved.'), findsOneWidget);
    expect(find.text('Pending Student Two'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reject'));
    await tester.pumpAndSettle();
    expect(find.text('Reject registration?'), findsOneWidget);
    await tester.tap(find.text('Reject').last);
    await tester.pumpAndSettle();

    expect(decidedRegistrationIds, containsAll([71, 72]));
    expect(find.text('No pending registrations'), findsOneWidget);
    expect(find.text('Pending Student Two was rejected.'), findsOneWidget);
  });

  testWidgets('administrator lands on a console with live task count', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    Future<http.Response> apiHandler(http.BaseRequest request) async {
      if (request.url.path == '/api/users/me') {
        return http.Response(
          jsonEncode(_administratorResponse),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/admin/registrations/pending') {
        return http.Response(
          jsonEncode([
            _pendingRegistrationResponse,
            _pendingRegistrationResponseTwo,
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    }

    final session = await _createSession(store: store, handler: apiHandler);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      _testApp(
        session,
        adminApprovalService: AdminApprovalService(
          apiClient: ApiClient(
            baseUrl: 'http://localhost:5000',
            credentialStore: store,
            httpClient: _FakeHttpClient(apiHandler),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Administrator Console'), findsWidgets);
    expect(find.text('2 student registrations need review.'), findsOneWidget);
    await tester.tap(find.text('Review registrations'));
    await tester.pumpAndSettle();
    expect(find.text('Pending Registrations'), findsWidgets);
    expect(find.text('Pending Student'), findsOneWidget);
  });

  testWidgets('student cannot see administrator navigation', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    final session = await _createSession(
      store: store,
      handler: (request) async => http.Response(
        jsonEncode(_studentResponse),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(_testApp(session));
    await tester.pumpAndSettle();

    expect(find.text('Pending Registrations'), findsNothing);
  });

  test(
    'login request uses backend contract and stores returned credentials',
    () async {
      final store = _MemoryCredentialStore();
      late Map<String, dynamic> submittedBody;
      final client = _FakeHttpClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/auth/login');
        submittedBody =
            jsonDecode((request as http.Request).body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'accessToken': 'opaque-test-token',
            'tokenType': 'Bearer',
            'expiresAtUtc': DateTime.now()
                .toUtc()
                .add(const Duration(hours: 1))
                .toIso8601String(),
            'user': _studentResponse,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final apiClient = ApiClient(
        baseUrl: 'http://localhost:5000',
        credentialStore: store,
        httpClient: client,
      );
      final authService = AuthService(
        apiClient: apiClient,
        credentialStore: store,
      );

      final session = await authService.login(
        universityCode: '  UNI  ',
        email: '  student@example.edu ',
        password: 'password-value',
      );

      expect(submittedBody, {
        'universityCode': 'UNI',
        'email': 'student@example.edu',
        'password': 'password-value',
      });
      expect(session.user.fullName, 'Test Student');
      expect(store.credentials?.accessToken, 'opaque-test-token');
      expect(
        store.credentials?.expiresAtUtc.isAfter(DateTime.now().toUtc()),
        isTrue,
      );
    },
  );

  test(
    'registration returns pending status without creating a session',
    () async {
      final store = _MemoryCredentialStore();
      final client = _FakeHttpClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/auth/register');
        return http.Response(
          jsonEncode({
            'userID': 7,
            'universityCode': 'NU-NOW',
            'registrationNo': '0007-NUN-0007',
            'email': 'student@example.edu',
            'accountStatus': 'Pending',
            'message': 'Registration submitted for approval.',
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      });
      final authService = AuthService(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000',
          credentialStore: store,
          httpClient: client,
        ),
        credentialStore: store,
      );

      final result = await authService.register(
        universityCode: 'NU-NOW',
        registrationNo: '0007-NUN-0007',
        fullName: 'Test Student',
        email: 'student@example.edu',
        password: 'password-value',
        departmentId: 1,
      );

      expect(result.accountStatus, 'Pending');
      expect(result.message, 'Registration submitted for approval.');
      expect(store.credentials, isNull);
    },
  );

  test(
    'authenticated API requests attach bearer token and clear on 401',
    () async {
      final store = _MemoryCredentialStore(
        StoredCredentials(
          accessToken: 'session-token',
          expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );
      String? authorizationHeader;
      var unauthorizedCalls = 0;
      final apiClient = ApiClient(
        baseUrl: 'http://localhost:5000',
        credentialStore: store,
        httpClient: _FakeHttpClient((request) async {
          authorizationHeader = request.headers['Authorization'];
          return http.Response(
            jsonEncode({'message': 'Invalid session.'}),
            401,
            headers: {'content-type': 'application/json'},
          );
        }),
        onUnauthorized: () async {
          unauthorizedCalls++;
        },
      );

      await expectLater(
        apiClient.get('api/users/me', authenticated: true),
        throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'status',
            401,
          ),
        ),
      );

      expect(authorizationHeader, 'Bearer session-token');
      expect(store.credentials, isNull);
      expect(unauthorizedCalls, 1);
    },
  );
}

CampusConnectApp _testApp(
  SessionController session, {
  AdminApprovalService? adminApprovalService,
  CommunityService? communityService,
  ComplaintService? complaintService,
  MarketplaceService? marketplaceService,
  ProjectMatesService? projectMatesService,
}) => CampusConnectApp(
  session: session,
  adminApprovalService:
      adminApprovalService ??
      AdminApprovalService(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000',
          credentialStore: _MemoryCredentialStore(),
          httpClient: _FakeHttpClient((_) async => http.Response('[]', 200)),
        ),
      ),
  communityService:
      communityService ??
      CommunityService(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000',
          credentialStore: _MemoryCredentialStore(),
          httpClient: _FakeHttpClient((_) async => http.Response('[]', 200)),
        ),
      ),
  complaintService:
      complaintService ??
      ComplaintService(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000',
          credentialStore: _MemoryCredentialStore(),
          httpClient: _FakeHttpClient((_) async => http.Response('[]', 200)),
        ),
      ),
  marketplaceService:
      marketplaceService ??
      MarketplaceService(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000',
          credentialStore: _MemoryCredentialStore(),
          httpClient: _FakeHttpClient((_) async => http.Response('[]', 200)),
        ),
      ),
  projectMatesService:
      projectMatesService ??
      ProjectMatesService(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000',
          credentialStore: _MemoryCredentialStore(),
          httpClient: _FakeHttpClient((_) async => http.Response('[]', 200)),
        ),
      ),
);

Future<void> _expectLoginErrorMessage(
  WidgetTester tester,
  String errorMessage,
) async {
  tester.view.physicalSize = const Size(800, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final session = await _createSession(
    store: _MemoryCredentialStore(),
    handler: (request) async => http.Response(
      jsonEncode({'message': errorMessage}),
      401,
      headers: {'content-type': 'application/json'},
    ),
  );
  addTearDown(session.dispose);
  await tester.pumpWidget(_testApp(session));
  await tester.pumpAndSettle();

  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), 'UNI');
  await tester.enterText(fields.at(1), 'student@example.edu');
  await tester.enterText(fields.at(2), 'a-valid-password');
  await tester.tap(find.text('Sign in'));
  await tester.pumpAndSettle();

  expect(find.text(errorMessage), findsOneWidget);
}

Future<SessionController> _createSession({
  required _MemoryCredentialStore store,
  required Future<http.Response> Function(http.BaseRequest) handler,
}) async {
  final apiClient = ApiClient(
    baseUrl: 'http://localhost:5000',
    credentialStore: store,
    httpClient: _FakeHttpClient(handler),
  );
  final session = SessionController(
    authService: AuthService(apiClient: apiClient, credentialStore: store),
    apiClient: apiClient,
    credentialStore: store,
  );
  await session.restore();
  return session;
}

const _studentResponse = {
  'userID': 42,
  'fullName': 'Test Student',
  'email': 'student@example.edu',
  'registrationNo': '0042-NUN-0042',
  'universityCode': 'NU-NOW',
  'departmentID': 3,
  'roles': ['Student'],
};

final _communityPostResponse = {
  'postID': 101,
  'title': null,
  'content': 'Existing community post',
  'authorName': 'Student Author',
  'createdAt': DateTime.utc(2026, 12, 8, 11).toIso8601String(),
};

final _complaintResponse = {
  'complaintID': 15,
  'departmentID': 3,
  'departmentName': 'IT Services',
  'title': 'Wi-Fi access point issue',
  'description': 'Connection drops in the library.',
  'category': 'IT',
  'priority': 'Normal',
  'status': 'UnderReview',
  'createdAt': DateTime.utc(2026, 12, 8, 11).toIso8601String(),
};

final _departmentRepresentativeComplaint = {
  'complaintID': 15,
  'studentName': 'Student Reporter',
  'title': 'Wi-Fi access point issue',
  'description': 'Connection drops in the library.',
  'category': 'IT',
  'priority': 'Normal',
  'status': 'UnderReview',
  'createdAt': DateTime.utc(2026, 12, 8, 11).toIso8601String(),
};

final _complaintDetailsResponse = {
  'complaintID': 15,
  'title': 'Wi-Fi access point issue',
  'description': 'Connection drops in the library.',
  'category': 'IT',
  'status': 'UnderReview',
  'priority': 'Normal',
  'departmentName': 'IT Services',
  'createdAt': DateTime.utc(2026, 12, 8, 11).toIso8601String(),
  'updatedAt': DateTime.utc(2026, 12, 8, 12).toIso8601String(),
  'statusHistory': [
    {
      'historyID': 9,
      'previousStatus': 'Submitted',
      'status': 'UnderReview',
      'remarks': 'Assigned for review.',
      'changedAt': DateTime.utc(2026, 12, 8, 12).toIso8601String(),
      'changedByName': 'Department Representative',
    },
  ],
  'officialResponses': [
    {
      'responseID': 4,
      'complaintID': 15,
      'responseText': 'A technician has been assigned.',
      'representativeName': 'Department Representative',
      'createdAt': DateTime.utc(2026, 12, 8, 12).toIso8601String(),
    },
  ],
};

const _representativeResponse = {
  'userID': 84,
  'fullName': 'Department Representative',
  'email': 'representative@example.edu',
  'registrationNo': 'EMP-01',
  'universityCode': 'UNI',
  'departmentID': 3,
  'roles': ['DepartmentRepresentative'],
};

const _administratorResponse = {
  'userID': 99,
  'fullName': 'Campus Administrator',
  'email': 'administrator@example.edu',
  'registrationNo': 'ADMIN-01',
  'universityCode': 'UNI',
  'departmentID': null,
  'roles': ['Administrator'],
};

final _pendingRegistrationResponse = {
  'userID': 71,
  'fullName': 'Pending Student',
  'email': 'pending.student@example.edu',
  'registrationNo': '0071-NUN-0071',
  'universityCode': 'NU-NOW',
  'departmentName': null,
  'createdAt': DateTime.utc(2026, 12, 1).toIso8601String(),
};

final _pendingRegistrationResponseTwo = {
  'userID': 72,
  'fullName': 'Pending Student Two',
  'email': 'pending.student.two@example.edu',
  'registrationNo': '0072-NUN-0072',
  'universityCode': 'NU-NOW',
  'departmentName': 'Engineering',
  'createdAt': DateTime.utc(2026, 12, 2).toIso8601String(),
};

class _MemoryCredentialStore implements CredentialStore {
  _MemoryCredentialStore([this.credentials]);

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
