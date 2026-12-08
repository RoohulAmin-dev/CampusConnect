import 'dart:typed_data';

import '../../../core/network/api_client.dart';
import '../models/marketplace_category.dart';
import '../models/marketplace_listing.dart';

class MarketplaceService {
  const MarketplaceService({required this.apiClient});

  final ApiClient apiClient;

  Future<List<MarketplaceCategory>> getCategories() async {
    final response = await apiClient.getList(
      'api/marketplace/categories',
      authenticated: true,
    );
    try {
      return response
          .map(MarketplaceCategory.fromJson)
          .toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<List<MarketplaceListing>> getListings({
    int? categoryId,
    String? search,
  }) async {
    final queryParameters = <String, String>{};
    if (categoryId != null) {
      queryParameters['categoryId'] = categoryId.toString();
    }
    final searchTerm = search?.trim();
    if (searchTerm != null && searchTerm.isNotEmpty) {
      queryParameters['search'] = searchTerm;
    }
    final path = Uri(
      path: 'api/marketplace/listings',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    ).toString();
    final response = await apiClient.getList(path, authenticated: true);
    try {
      return response
          .map(
            (json) => MarketplaceListing.fromJson(
              json,
              knownStatus: 'Available',
            ),
          )
          .toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<MarketplaceListing> getListing(int listingId) async {
    final response = await apiClient.get(
      'api/marketplace/listings/$listingId',
      authenticated: true,
    );
    try {
      return MarketplaceListing.fromJson(
        response,
        knownStatus: 'Available',
      );
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<List<MarketplaceListingImage>> getListingImages(
    int listingId,
  ) async {
    final response = await apiClient.getList(
      'api/marketplace/listings/$listingId/images',
      authenticated: true,
    );
    try {
      return response
          .map(MarketplaceListingImage.fromJson)
          .toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<Uint8List> getImageBytes(String imageUrl) {
    final uri = Uri.tryParse(imageUrl);
    if (uri == null ||
        uri.hasScheme ||
        uri.hasAuthority ||
        !uri.path.startsWith('/api/marketplace/')) {
      throw const ApiException(
        message: 'The server returned an invalid marketplace image URL.',
      );
    }
    return apiClient.getBytes(imageUrl, authenticated: true);
  }

  Future<List<MarketplaceMyListing>> getMyListings() async {
    final response = await apiClient.getList(
      'api/marketplace/my-listings',
      authenticated: true,
    );
    try {
      return response
          .map(MarketplaceMyListing.fromJson)
          .toList(growable: false);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<MarketplaceListing> createListing({
    required int categoryId,
    required String title,
    required String? description,
    required double price,
    required String itemCondition,
  }) async {
    final response = await apiClient.post(
      'api/marketplace/listings',
      body: {
        'categoryID': categoryId,
        'title': title.trim(),
        'description': description?.trim().isEmpty == true
            ? null
            : description?.trim(),
        'price': price,
        'itemCondition': itemCondition,
      },
      authenticated: true,
    );
    try {
      return MarketplaceListing.fromJson(response, knownStatus: 'Available');
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }

  Future<MarketplaceListingImage> uploadListingImage({
    required int listingId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final response = await apiClient.postMultipart(
      'api/marketplace/listings/$listingId/images',
      fieldName: 'File',
      bytes: bytes,
      fileName: fileName,
      authenticated: true,
    );
    try {
      return MarketplaceListingImage.fromJson(response);
    } on FormatException catch (exception) {
      throw ApiException(message: exception.message);
    }
  }
}
