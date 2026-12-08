class MarketplaceCategory {
  const MarketplaceCategory({required this.id, required this.name});

  final int id;
  final String name;

  factory MarketplaceCategory.fromJson(Map<String, dynamic> json) {
    final id = json['categoryID'];
    final name = json['categoryName'];
    if (id is! num || name is! String) {
      throw const FormatException(
        'The server returned an invalid marketplace category.',
      );
    }
    return MarketplaceCategory(id: id.toInt(), name: name);
  }
}
