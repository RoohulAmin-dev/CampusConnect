import '../../../core/widgets/cc_status_chip.dart';

CcStatusTone marketplaceStatusTone(String status) {
  return switch (status) {
    'Available' => CcStatusTone.success,
    'Reserved' => CcStatusTone.warning,
    'Sold' => CcStatusTone.neutral,
    'Removed' => CcStatusTone.danger,
    _ => CcStatusTone.neutral,
  };
}

String formatMarketplaceDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final localDate = date.toLocal();
  return '${months[localDate.month - 1]} ${localDate.day}, ${localDate.year}';
}
