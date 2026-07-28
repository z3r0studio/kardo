import '../../../core/models/contact_record.dart';
import '../../../core/models/linkedin_suggestion.dart';
import '../domain/parsed_business_card.dart';
import 'ocr_text_normalizer.dart';

class BusinessCardParserService {
  BusinessCardParserService({OcrTextNormalizer? normalizer})
    : _normalizer = normalizer ?? const OcrTextNormalizer();

  final OcrTextNormalizer _normalizer;

  ParsedBusinessCard parse(String rawText) {
    final normalizedText = _normalizer.normalize(rawText);
    final lines = normalizedText
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final email = _firstMatch(
      normalizedText,
      RegExp(r'([A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,})', caseSensitive: false),
    );
    final phoneMatches = RegExp(r'(\+?\d[\d ().-]{7,}\d)')
        .allMatches(normalizedText)
        .map((match) => match.group(0)?.trim() ?? '')
        .where((value) => value.isNotEmpty)
        .toList();
    final phone = phoneMatches.isEmpty ? null : phoneMatches.first;
    final linkedInUrl = _extractLinkedInUrl(normalizedText);
    final website = _extractWebsite(
      normalizedText,
      email,
      linkedInUrl: linkedInUrl,
    );
    final address = _extractAddress(lines);
    final peopleLines = lines
        .where(
          (line) => !_looksLikeMetadata(line, email, phoneMatches, website),
        )
        .toList();
    final fullName = _extractFullName(peopleLines);
    final jobTitle = _extractJobTitle(peopleLines, fullName);
    final company = _extractCompany(peopleLines, fullName, jobTitle);

    final contact = ContactRecord(
      fullName: fullName,
      company: company,
      jobTitle: jobTitle,
      primaryEmail: email ?? '',
      primaryPhone: phone ?? '',
      website: website ?? '',
      address: address,
      linkedInUrl: linkedInUrl ?? '',
    );

    final confidence = _estimateConfidence(
      contact,
      normalizedText,
      lines.length,
    );
    final suggestions = _buildLinkedInSuggestions(contact);

    return ParsedBusinessCard(
      contact: contact,
      linkedinSuggestions: suggestions,
      confidence: confidence,
      parseMode: BusinessCardParseMode.local,
    );
  }

  double estimateConfidenceForContact(
    ContactRecord contact, {
    required String rawText,
    required int lineCount,
  }) {
    return _estimateConfidence(contact, rawText, lineCount);
  }

  List<LinkedInSuggestion> buildLinkedInSuggestionsForContact(
    ContactRecord contact,
  ) {
    return _buildLinkedInSuggestions(contact);
  }

  String _extractFullName(List<String> lines) {
    final roleIndex = _findRoleLineIndex(lines);
    if (roleIndex != null) {
      final adjacentIndexes = [roleIndex - 1, roleIndex + 1];
      for (final index in adjacentIndexes) {
        if (index < 0 || index >= lines.length) {
          continue;
        }

        final candidate = lines[index];
        if (_looksLikeNameCandidate(candidate)) {
          return candidate;
        }
      }
    }

    final candidates = lines.where(_looksLikeNameCandidate).toList()
      ..sort(_compareNameCandidates);

    if (candidates.isNotEmpty) {
      return candidates.first;
    }

    return lines.isEmpty ? '' : lines.first;
  }

  String _extractJobTitle(List<String> lines, String fullName) {
    const titleKeywords = [
      'director',
      'manager',
      'lead',
      'head',
      'founder',
      'co-founder',
      'chief',
      'officer',
      'engineer',
      'developer',
      'consultant',
      'sales',
      'marketing',
      'partnership',
      'operations',
      'product',
      'growth',
      'specialist',
      'advisor',
      'analyst',
      'executive',
      'president',
      'owner',
      'realtor',
      'broker',
      'broker associate',
      'agent',
    ];

    for (final line in lines) {
      if (line == fullName) {
        continue;
      }

      final lower = line.toLowerCase();
      if (titleKeywords.any(lower.contains)) {
        return line;
      }
    }

    if (lines.length > 1 && lines[1] != fullName) {
      return lines[1];
    }

    return '';
  }

  String _extractCompany(List<String> lines, String fullName, String jobTitle) {
    for (final line in lines) {
      if (line == fullName || line == jobTitle) {
        continue;
      }

      final lower = line.toLowerCase();
      if (_containsCompanyMarker(lower)) {
        return line;
      }
    }

    for (final line in lines) {
      if (line != fullName && line != jobTitle) {
        return line;
      }
    }

    return '';
  }

  bool _looksLikeNameCandidate(String line) {
    final words = line
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.length < 2 || words.length > 4) {
      return false;
    }

    final alphaWords = words
        .where((word) => RegExp(r"^[A-Za-z.'-]+$").hasMatch(word))
        .length;
    if (alphaWords != words.length) {
      return false;
    }

    final lower = line.toLowerCase();
    return !_containsCompanyMarker(lower) && !_looksLikeRoleLine(lower);
  }

  int _compareNameCandidates(String left, String right) {
    final leftScore = _nameCandidateScore(left);
    final rightScore = _nameCandidateScore(right);
    return rightScore.compareTo(leftScore);
  }

  int _nameCandidateScore(String line) {
    final words = line
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    var score = 0;

    if (words.length == 2 || words.length == 3) {
      score += 4;
    }

    if (line == _toTitleCase(line)) {
      score += 3;
    }

    if (line == line.toUpperCase()) {
      score -= 2;
    }

    score -= line.length ~/ 24;
    return score;
  }

  String _extractAddress(List<String> lines) {
    final addressLines = lines.where(_looksLikeAddressLine).toList();

    if (addressLines.isEmpty) {
      return '';
    }

    return addressLines
        .join(', ')
        .replaceAllMapped(
          RegExp(r'([A-Za-z])\.(\d)'),
          (match) => '${match.group(1)}. ${match.group(2)}',
        );
  }

  String? _extractLinkedInUrl(String rawText) {
    final lines = rawText
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    for (final line in lines) {
      final sanitizedLine = line.replaceFirst(
        RegExp(r'^[A-Z]+\s*:\s*', caseSensitive: false),
        '',
      );
      if (!_containsLinkedInDomain(sanitizedLine)) {
        continue;
      }

      final normalized = _normalizeLinkedInUrl(sanitizedLine);
      if (normalized != null) {
        return normalized;
      }
    }

    final matches = RegExp(
      r'((?:https?:\/\/)?(?:[A-Z]{2,3}\.)?(?:www\.)?linkedin\.com\/[^\s]+)',
      caseSensitive: false,
    ).allMatches(rawText);

    for (final match in matches) {
      final candidate = match.group(0)?.trim();
      final normalized = _normalizeLinkedInUrl(candidate);
      if (normalized != null) {
        return normalized;
      }
    }

    return null;
  }

  String? _extractWebsite(
    String rawText,
    String? email, {
    String? linkedInUrl,
  }) {
    final lines = rawText
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    for (final line in lines) {
      final sanitizedLine = line.replaceFirst(
        RegExp(r'^[A-Z]\s*:\s*', caseSensitive: false),
        '',
      );
      if (sanitizedLine.contains('@') ||
          _containsLinkedInDomain(sanitizedLine) ||
          !_looksLikeWebsiteLine(sanitizedLine)) {
        continue;
      }

      return sanitizedLine;
    }

    final websiteMatches = RegExp(
      r'((?:https?:\/\/)?(?:www\.)?[A-Z0-9.-]+\.[A-Z]{2,}(?:\/[^\s]*)?)',
      caseSensitive: false,
    ).allMatches(rawText);
    String? website;
    for (final match in websiteMatches) {
      final candidate = match.group(0)?.trim();
      if (candidate == null || candidate.isEmpty) {
        continue;
      }

      if (_containsLinkedInDomain(candidate)) {
        continue;
      }

      final start = match.start;
      if (start > 0 && rawText[start - 1] == '@') {
        continue;
      }

      website = candidate;
      break;
    }

    if (website == null) {
      return null;
    }

    if (email != null && website.toLowerCase() == email.toLowerCase()) {
      return null;
    }

    if (email != null &&
        email.toLowerCase().endsWith('@${website.toLowerCase()}')) {
      return null;
    }

    if (linkedInUrl != null &&
        website.toLowerCase() == linkedInUrl.toLowerCase()) {
      return null;
    }

    return website;
  }

  String? _normalizeLinkedInUrl(String? rawUrl) {
    if (rawUrl == null) {
      return null;
    }

    var value = rawUrl.trim();
    if (value.isEmpty || !_containsLinkedInDomain(value)) {
      return null;
    }

    value = value.replaceAll(RegExp(r'[)\],;:.]+$'), '');
    if (!value.startsWith(RegExp(r'https?:\/\/', caseSensitive: false))) {
      value = 'https://$value';
    }

    final uri = Uri.tryParse(value);
    if (uri == null || !_containsLinkedInDomain(uri.toString())) {
      return null;
    }

    return uri.toString();
  }

  bool _containsLinkedInDomain(String value) {
    return value.toLowerCase().contains('linkedin.com/');
  }

  String? _firstMatch(String rawText, RegExp expression) {
    return expression.firstMatch(rawText)?.group(0)?.trim();
  }

  bool _looksLikeMetadata(
    String line,
    String? email,
    List<String> phones,
    String? website,
  ) {
    final lower = line.toLowerCase();
    return lower == (email ?? '').toLowerCase() ||
        phones.any((phone) => lower == phone.toLowerCase()) ||
        _looksLikePhoneLine(line) ||
        _looksLikeEmailLine(line) ||
        lower == (website ?? '').toLowerCase() ||
        _looksLikeWebsiteLine(line) ||
        lower.startsWith('m:') ||
        lower.startsWith('t:') ||
        lower.startsWith('p:') ||
        lower.startsWith('e:') ||
        lower.startsWith('w:') ||
        lower.startsWith('www.') ||
        lower.startsWith('http');
  }

  bool _containsCompanyMarker(String lower) {
    const companyMarkers = [
      'inc',
      'llc',
      'ltd',
      'limited',
      'technologies',
      'systems',
      'group',
      'partners',
      'advisory',
      'agency',
      'solutions',
      'studio',
      'ventures',
      'labs',
      'consulting',
      'media',
      'capital',
      'holdings',
      'real estate',
      'realestate',
      'realty',
      'properties',
      'homes',
      'brokerage',
    ];

    return companyMarkers.any(lower.contains);
  }

  bool _looksLikeRoleLine(String lower) {
    const roleMarkers = [
      'director',
      'manager',
      'lead',
      'head',
      'founder',
      'co-founder',
      'chief',
      'officer',
      'engineer',
      'developer',
      'consultant',
      'sales',
      'marketing',
      'partnership',
      'operations',
      'product',
      'growth',
      'specialist',
      'advisor',
      'analyst',
      'executive',
      'president',
      'owner',
      'realtor',
      'broker',
      'broker associate',
      'agent',
    ];

    return roleMarkers.any(lower.contains);
  }

  int? _findRoleLineIndex(List<String> lines) {
    for (var index = 0; index < lines.length; index++) {
      if (_looksLikeRoleLine(lines[index].toLowerCase())) {
        return index;
      }
    }

    return null;
  }

  bool _looksLikePhoneLine(String line) {
    return RegExp(r'^\+?\d[\d\s().-]{7,}\d$').hasMatch(line);
  }

  bool _looksLikeEmailLine(String line) {
    return RegExp(
      r'^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$',
      caseSensitive: false,
    ).hasMatch(line);
  }

  bool _looksLikeWebsiteLine(String line) {
    return RegExp(
      r'^(?:https?:\/\/)?(?:www\.)?[A-Z0-9.-]+\.[A-Z]{2,}(?:\/[^\s]*)?$',
      caseSensitive: false,
    ).hasMatch(line);
  }

  bool _looksLikeAddressLine(String line) {
    final lower = line.toLowerCase();
    if (_looksLikePhoneLine(line) ||
        _looksLikeEmailLine(line) ||
        _looksLikeWebsiteLine(line)) {
      return false;
    }

    return lower.contains('street') ||
        lower.contains('st.') ||
        lower.contains('road') ||
        lower.contains('rd') ||
        lower.contains('avenue') ||
        lower.contains('ave') ||
        lower.contains('boulevard') ||
        lower.contains('blvd') ||
        lower.contains('close') ||
        lower.contains('drive') ||
        lower.contains('dr') ||
        lower.contains('lane') ||
        lower.contains('ln') ||
        lower.contains('suite') ||
        lower.contains('ste') ||
        lower.contains('floor') ||
        lower.contains('fl') ||
        lower.contains('city') ||
        lower.contains('district') ||
        lower.contains('lagos') ||
        lower.contains('accra') ||
        lower.contains('usa') ||
        lower.contains('united states') ||
        RegExp(r'\b\d{5}(?:-\d{4})?\b').hasMatch(lower);
  }

  String _toTitleCase(String value) {
    return value
        .split(RegExp(r'\s+'))
        .map((word) {
          if (word.isEmpty) {
            return word;
          }

          final lower = word.toLowerCase();
          return '${lower[0].toUpperCase()}${lower.substring(1)}';
        })
        .join(' ');
  }

  double _estimateConfidence(
    ContactRecord contact,
    String rawText,
    int lineCount,
  ) {
    var score = 0.2;

    if (contact.fullName.isNotEmpty) score += 0.2;
    if (contact.company.isNotEmpty) score += 0.15;
    if (contact.jobTitle.isNotEmpty) score += 0.1;
    if (contact.primaryEmail.isNotEmpty) score += 0.15;
    if (contact.primaryPhone.isNotEmpty) score += 0.15;
    if (contact.website.isNotEmpty || contact.linkedInUrl.isNotEmpty) {
      score += 0.1;
    }
    if (contact.address.isNotEmpty) score += 0.05;
    if (rawText.trim().length > 40) score += 0.05;
    if (lineCount >= 4) score += 0.05;

    return score.clamp(0.0, 0.99);
  }

  List<LinkedInSuggestion> _buildLinkedInSuggestions(ContactRecord contact) {
    if (contact.fullName.trim().isEmpty ||
        contact.linkedInUrl.trim().isNotEmpty) {
      return const [];
    }

    final queries = <LinkedInSuggestion>[
      LinkedInSuggestion(
        displayName: contact.fullName,
        headline: _headline(contact),
        searchQuery: _composeQuery(contact, includeTitle: true),
        matchScore: 0,
      ),
    ];

    if (contact.company.isNotEmpty) {
      queries.add(
        LinkedInSuggestion(
          displayName: '${contact.fullName} at ${contact.company}',
          headline: _headline(contact),
          searchQuery: _composeQuery(contact, includeTitle: false),
          matchScore: 0,
        ),
      );
    }

    return queries;
  }

  String _headline(ContactRecord contact) {
    if (contact.jobTitle.isNotEmpty && contact.company.isNotEmpty) {
      return '${contact.jobTitle} at ${contact.company}';
    }

    if (contact.company.isNotEmpty) {
      return contact.company;
    }

    return 'LinkedIn search suggestion';
  }

  String _composeQuery(ContactRecord contact, {required bool includeTitle}) {
    final parts = <String>[contact.fullName];
    if (contact.company.isNotEmpty) {
      parts.add(contact.company);
    }
    if (includeTitle && contact.jobTitle.isNotEmpty) {
      parts.add(contact.jobTitle);
    }
    parts.add('LinkedIn');
    return parts.join(' ');
  }
}
