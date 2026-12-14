class MarketplaceListing {
  const MarketplaceListing({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.price,
    required this.itemCondition,
    required this.categoryName,
    required this.sellerName,
    required this.createdAt,
    this.description,
    this.updatedAt,
    this.status,
    this.sellerUserId = 0,
  });

  final int id;
  final int categoryId;
  final String title;
  final String? description;
  final double price;
  final String itemCondition;
  final String categoryName;
  final String sellerName;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? status;
  final int sellerUserId;

  factory MarketplaceListing.fromJson(
    Map<String, dynamic> json, {
    String? knownStatus,
  }) {
    final id = json['listingID'];
    final categoryId = json['categoryID'];
    final title = json['title'];
    final description = json['description'];
    final price = json['price'];
    final itemCondition = json['itemCondition'];
    final categoryName = json['categoryName'];
    final sellerName = json['sellerName'];
    final createdAtValue = json['createdAt'];
    final updatedAtValue = json['updatedAt'];
    final status = json['listingStatus'];
    final sellerUserId = json['sellerUserID'] ?? 0;
    if (id is! num ||
        categoryId is! num ||
        title is! String ||
        (description != null && description is! String) ||
        price is! num ||
        itemCondition is! String ||
        categoryName is! String ||
        sellerName is! String ||
        createdAtValue is! String ||
        (updatedAtValue != null && updatedAtValue is! String) ||
        (status != null && status is! String) ||
        sellerUserId is! num) {
      throw const FormatException(
        'The server returned an invalid marketplace listing.',
      );
    }
    final createdAt = DateTime.tryParse(createdAtValue);
    final updatedAt = updatedAtValue == null
        ? null
        : DateTime.tryParse(updatedAtValue as String);
    if (createdAt == null || (updatedAtValue != null && updatedAt == null)) {
      throw const FormatException(
        'The server returned an invalid marketplace listing date.',
      );
    }
    return MarketplaceListing(
      id: id.toInt(),
      categoryId: categoryId.toInt(),
      title: title,
      description: description as String?,
      price: price.toDouble(),
      itemCondition: itemCondition,
      categoryName: categoryName,
      sellerName: sellerName,
      createdAt: createdAt,
      updatedAt: updatedAt,
      status: status as String? ?? knownStatus,
      sellerUserId: sellerUserId.toInt(),
    );
  }
}

class MarketplaceMyListing {
  const MarketplaceMyListing({
    required this.id,
    required this.title,
    required this.price,
    required this.itemCondition,
    required this.categoryName,
    required this.status,
    required this.createdAt,
    this.primaryImageUrl,
  });

  final int id;
  final String title;
  final double price;
  final String itemCondition;
  final String categoryName;
  final String status;
  final DateTime createdAt;
  final String? primaryImageUrl;

  factory MarketplaceMyListing.fromJson(Map<String, dynamic> json) {
    final id = json['listingID'];
    final title = json['title'];
    final price = json['price'];
    final itemCondition = json['itemCondition'];
    final categoryName = json['categoryName'];
    final status = json['listingStatus'];
    final createdAtValue = json['createdAt'];
    final primaryImageUrl = json['primaryImageUrl'];
    if (id is! num ||
        title is! String ||
        price is! num ||
        itemCondition is! String ||
        categoryName is! String ||
        status is! String ||
        createdAtValue is! String ||
        (primaryImageUrl != null && primaryImageUrl is! String)) {
      throw const FormatException(
        'The server returned an invalid marketplace listing.',
      );
    }
    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'The server returned an invalid marketplace listing date.',
      );
    }
    return MarketplaceMyListing(
      id: id.toInt(),
      title: title,
      price: price.toDouble(),
      itemCondition: itemCondition,
      categoryName: categoryName,
      status: status,
      createdAt: createdAt,
      primaryImageUrl: primaryImageUrl as String?,
    );
  }
}

class MarketplaceListingImage {
  const MarketplaceListingImage({
    required this.id,
    required this.imageUrl,
    required this.displayOrder,
    required this.createdAt,
  });

  final int id;
  final String imageUrl;
  final int displayOrder;
  final DateTime createdAt;

  factory MarketplaceListingImage.fromJson(Map<String, dynamic> json) {
    final id = json['imageID'];
    final imageUrl = json['imageUrl'];
    final displayOrder = json['displayOrder'];
    final createdAtValue = json['createdAt'];
    if (id is! num ||
        imageUrl is! String ||
        displayOrder is! num ||
        createdAtValue is! String) {
      throw const FormatException(
        'The server returned an invalid marketplace image.',
      );
    }
    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException(
        'The server returned an invalid marketplace image date.',
      );
    }
    return MarketplaceListingImage(
      id: id.toInt(),
      imageUrl: imageUrl,
      displayOrder: displayOrder.toInt(),
      createdAt: createdAt,
    );
  }
}
