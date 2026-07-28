import '../../../core/models/business_card_scan.dart';

class DuplicateMatch {
  const DuplicateMatch({
    required this.scan,
    required this.score,
    required this.reasons,
  });

  final BusinessCardScan scan;
  final double score;
  final List<String> reasons;
}
