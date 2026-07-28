import '../../../core/models/business_card_scan.dart';
import '../domain/duplicate_match.dart';

class DuplicateDetectionService {
  const DuplicateDetectionService();

  List<DuplicateMatch> findMatches(
    BusinessCardScan target,
    List<BusinessCardScan> allScans,
  ) {
    final matches = <DuplicateMatch>[];

    for (final candidate in allScans) {
      if (candidate.id == target.id) {
        continue;
      }

      final reasons = <String>[];
      var score = 0.0;

      if (_sameEmail(target, candidate)) {
        score += 0.55;
        reasons.add('same email');
      }

      if (_samePhone(target, candidate)) {
        score += 0.45;
        reasons.add('same phone');
      }

      if (_sameFullName(target, candidate)) {
        score += 0.22;
        reasons.add('same full name');
      } else if (_similarFullName(target, candidate)) {
        score += 0.12;
        reasons.add('similar name');
      }

      if (_sameCompany(target, candidate)) {
        score += 0.12;
        reasons.add('same company');
      }

      if (_sameWebsite(target, candidate)) {
        score += 0.08;
        reasons.add('same website');
      }

      if (score >= 0.45) {
        matches.add(
          DuplicateMatch(
            scan: candidate,
            score: score.clamp(0.0, 0.99),
            reasons: reasons,
          ),
        );
      }
    }

    matches.sort((left, right) => right.score.compareTo(left.score));
    return matches;
  }

  bool _sameEmail(BusinessCardScan left, BusinessCardScan right) {
    final leftValue = left.contact.primaryEmail.trim().toLowerCase();
    final rightValue = right.contact.primaryEmail.trim().toLowerCase();
    return leftValue.isNotEmpty && leftValue == rightValue;
  }

  bool _samePhone(BusinessCardScan left, BusinessCardScan right) {
    final leftValue = _digitsOnly(left.contact.primaryPhone);
    final rightValue = _digitsOnly(right.contact.primaryPhone);
    return leftValue.length >= 7 && leftValue == rightValue;
  }

  bool _sameFullName(BusinessCardScan left, BusinessCardScan right) {
    final leftValue = _normalizeWords(left.contact.fullName);
    final rightValue = _normalizeWords(right.contact.fullName);
    return leftValue.isNotEmpty && leftValue == rightValue;
  }

  bool _similarFullName(BusinessCardScan left, BusinessCardScan right) {
    final leftWords = _normalizeWords(left.contact.fullName).split(' ').where((item) => item.isNotEmpty).toList();
    final rightWords = _normalizeWords(right.contact.fullName).split(' ').where((item) => item.isNotEmpty).toList();

    if (leftWords.length < 2 || rightWords.length < 2) {
      return false;
    }

    return leftWords.first == rightWords.first && leftWords.last == rightWords.last;
  }

  bool _sameCompany(BusinessCardScan left, BusinessCardScan right) {
    final leftValue = _normalizeWords(left.contact.company);
    final rightValue = _normalizeWords(right.contact.company);
    return leftValue.isNotEmpty && leftValue == rightValue;
  }

  bool _sameWebsite(BusinessCardScan left, BusinessCardScan right) {
    final leftValue = _normalizeWebsite(left.contact.website);
    final rightValue = _normalizeWebsite(right.contact.website);
    return leftValue.isNotEmpty && leftValue == rightValue;
  }

  String _digitsOnly(String value) {
    return value.replaceAll(RegExp(r'[^0-9]'), '');
  }

  String _normalizeWords(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _normalizeWebsite(String value) {
    return value
        .toLowerCase()
        .replaceFirst(RegExp(r'^https?://'), '')
        .replaceFirst(RegExp(r'^www\.'), '')
        .trim();
  }
}
