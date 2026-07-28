import 'duplicate_match.dart';

class DuplicateConflictException implements Exception {
  const DuplicateConflictException(this.matches);

  final List<DuplicateMatch> matches;

  @override
  String toString() => 'Strong duplicate matches must be reviewed before syncing.';
}
