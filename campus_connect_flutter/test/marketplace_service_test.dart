import 'dart:convert';

import 'package:campus_connect_app/core/network/api_client.dart';
import 'package:campus_connect_app/core/storage/credential_store.dart';
import 'package:campus_connect_app/features/marketplace/data/marketplace_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  late _MemoryCredentialStore credentialStore;

  setUp(() {
    credentialStore = _MemoryCredentialStore(
      StoredCredentials(
        accessToken: 'marketplace-test-token',
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
  });

  test(
    'listing search uses supported category and search query parameters',
    () async {
      late http.BaseRequest capturedRequest;
      final service = _service(credentialStore, (request) async {
        capturedRequest = request;
        return http.Response(jsonEncode([_listingResponse]), 200);
      });

      final listings = await service.getListings(
        categoryId: 7,
        search: 'physics book',
      );

      expect(capturedRequest.url.path, '/api/marketplace/listings');
      expect(capturedRequest.url.queryParameters, {
        'categoryId': '7',
        'search': 'physics book',
      });
      expect(
        capturedRequest.headers['authorization'],
        'Bearer marketplace-test-token',
      );
      expect(listings.single.id, 12);
      expect(listings.single.status, 'Available');
    },
  );

  test('listing creation sends the backend request contract', () async {
    late http.Request capturedRequest;
    final service = _service(credentialStore, (request) async {
      capturedRequest = request as http.Request;
      return http.Response(jsonEncode(_listingResponse), 201);
    });

    await service.createListing(
      categoryId: 7,
      title: 'Used physics textbook',
      description: 'Good condition',
      price: 1250,
      itemCondition: 'Good',
    );

    expect(capturedRequest.method, 'POST');
    expect(capturedRequest.url.path, '/api/marketplace/listings');
    expect(jsonDecode(capturedRequest.body), {
      'categoryID': 7,
      'title': 'Used physics textbook',
      'description': 'Good condition',
      'price': 1250,
      'itemCondition': 'Good',
    });
  });

  test('my listings retain real status and primary image URL', () async {
    final service = _service(
      credentialStore,
      (_) async => http.Response(
        jsonEncode([
          {
            'listingID': 12,
            'title': 'Used physics textbook',
            'price': 1250,
            'itemCondition': 'Good',
            'categoryName': 'Books',
            'listingStatus': 'Sold',
            'createdAt': '2026-03-03T11:00:00Z',
            'primaryImageUrl': '/api/marketplace/listings/12/images/4',
          },
        ]),
        200,
      ),
    );

    final listings = await service.getMyListings();

    expect(listings.single.status, 'Sold');
    expect(
      listings.single.primaryImageUrl,
      '/api/marketplace/listings/12/images/4',
    );
  });
}

MarketplaceService _service(
  CredentialStore credentialStore,
  Future<http.Response> Function(http.BaseRequest) handler,
) {
  return MarketplaceService(
    apiClient: ApiClient(
      baseUrl: 'http://localhost:5000',
      credentialStore: credentialStore,
      httpClient: _FakeHttpClient(handler),
    ),
  );
}

const _listingResponse = {
  'listingID': 12,
  'categoryID': 7,
  'title': 'Used physics textbook',
  'description': 'Good condition',
  'price': 1250,
  'itemCondition': 'Good',
  'categoryName': 'Books',
  'sellerName': 'Campus Student',
  'createdAt': '2026-03-03T11:00:00Z',
};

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
