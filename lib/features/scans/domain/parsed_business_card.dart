import '../../../core/models/contact_record.dart';
import '../../../core/models/linkedin_suggestion.dart';

enum BusinessCardParseMode { local, ai, localFallback }

class ParsedBusinessCard {
  const ParsedBusinessCard({
    required this.contact,
    required this.linkedinSuggestions,
    required this.confidence,
    required this.parseMode,
  });

  final ContactRecord contact;
  final List<LinkedInSuggestion> linkedinSuggestions;
  final double confidence;
  final BusinessCardParseMode parseMode;
}
