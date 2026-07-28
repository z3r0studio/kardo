import 'package:intl/intl.dart';

String formatRelativeScanTime(DateTime dateTime, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final dayStart = DateTime(reference.year, reference.month, reference.day);
  final targetDayStart = DateTime(dateTime.year, dateTime.month, dateTime.day);
  final difference = dayStart.difference(targetDayStart).inDays;

  if (difference == 0) {
    return 'Today, ${DateFormat('HH:mm').format(dateTime)}';
  }

  if (difference == 1) {
    return 'Yesterday, ${DateFormat('HH:mm').format(dateTime)}';
  }

  return DateFormat('d MMM, HH:mm').format(dateTime);
}
