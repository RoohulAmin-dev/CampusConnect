import '../../../core/widgets/cc_status_chip.dart';

CcStatusTone projectStatusTone(String status) {
  return switch (status) {
    'Open' => CcStatusTone.success,
    'InProgress' => CcStatusTone.warning,
    'Completed' => CcStatusTone.neutral,
    'Cancelled' => CcStatusTone.danger,
    _ => CcStatusTone.neutral,
  };
}

CcStatusTone applicationStatusTone(String status) {
  return switch (status) {
    'Pending' => CcStatusTone.warning,
    'Accepted' => CcStatusTone.success,
    'Rejected' => CcStatusTone.danger,
    _ => CcStatusTone.neutral,
  };
}

String formatProjectDate(DateTime date) {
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
