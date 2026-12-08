import '../../../core/widgets/cc_status_chip.dart';

CcStatusTone complaintStatusTone(String status) {
  return switch (status) {
    'Submitted' || 'UnderReview' || 'Assigned' => CcStatusTone.info,
    'InProgress' => CcStatusTone.warning,
    'Resolved' => CcStatusTone.success,
    _ => CcStatusTone.neutral,
  };
}

String formatComplaintDate(DateTime date, {bool includeTime = false}) {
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
  final dateLabel =
      '${months[localDate.month - 1]} ${localDate.day}, ${localDate.year}';
  if (!includeTime) return dateLabel;

  final hour = localDate.hour % 12 == 0 ? 12 : localDate.hour % 12;
  final minute = localDate.minute.toString().padLeft(2, '0');
  final period = localDate.hour < 12 ? 'AM' : 'PM';
  return '$dateLabel · $hour:$minute $period';
}
