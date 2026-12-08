const marketplaceItemConditions = <String>[
  'New',
  'LikeNew',
  'Good',
  'Fair',
  'Poor',
];

const marketplaceListingStatuses = <String>[
  'Available',
  'Reserved',
  'Sold',
  'Removed',
];

String formatMarketplacePrice(double price) {
  final parts = price.toStringAsFixed(2).split('.');
  final integerPart = parts.first;
  final groupedInteger = StringBuffer();
  for (var index = 0; index < integerPart.length; index++) {
    if (index > 0 && (integerPart.length - index) % 3 == 0) {
      groupedInteger.write(',');
    }
    groupedInteger.write(integerPart[index]);
  }
  final decimalPart = parts.last == '00' ? '' : '.${parts.last}';
  return 'PKR $groupedInteger$decimalPart';
}
