import '../../../core/models/contact_record.dart';
import '../../settings/domain/ai_parsing_settings.dart';
import '../domain/parsed_business_card.dart';
import 'ai_business_card_parser_service.dart';
import 'business_card_parser_service.dart';
import 'ocr_text_normalizer.dart';

class HybridBusinessCardParserService {
  HybridBusinessCardParserService({
    required BusinessCardParserService localParser,
    required AiBusinessCardParserService aiParser,
    OcrTextNormalizer? normalizer,
  }) : _localParser = localParser,
       _aiParser = aiParser,
       _normalizer = normalizer ?? const OcrTextNormalizer();

  final BusinessCardParserService _localParser;
  final AiBusinessCardParserService _aiParser;
  final OcrTextNormalizer _normalizer;

  Future<ParsedBusinessCard> parse(
    String rawText, {
    required AiParsingSettings settings,
  }) async {
    final local = _localParser.parse(rawText);
    if (!settings.isReady) {
      return local;
    }

    try {
      final normalizedText = _normalizer.normalize(rawText);
      final aiResult = await _aiParser.parseText(
        settings: settings,
        rawText: rawText,
        normalizedText: normalizedText,
        localContact: local.contact,
      );
      final mergedContact = _mergeContact(
        local: local.contact,
        ai: aiResult.contact,
      );

      return ParsedBusinessCard(
        contact: mergedContact,
        linkedinSuggestions: _localParser.buildLinkedInSuggestionsForContact(
          mergedContact,
        ),
        confidence: aiResult.confidence,
        parseMode: BusinessCardParseMode.ai,
      );
    } on AiBusinessCardParserException {
      return ParsedBusinessCard(
        contact: local.contact,
        linkedinSuggestions: local.linkedinSuggestions,
        confidence: local.confidence,
        parseMode: BusinessCardParseMode.localFallback,
      );
    }
  }

  ContactRecord _mergeContact({
    required ContactRecord local,
    required ContactRecord ai,
  }) {
    String pick(String aiValue, String localValue) {
      final trimmedAi = aiValue.trim();
      if (trimmedAi.isNotEmpty) {
        return trimmedAi;
      }
      return localValue.trim();
    }

    return ContactRecord(
      fullName: pick(ai.fullName, local.fullName),
      company: pick(ai.company, local.company),
      jobTitle: pick(ai.jobTitle, local.jobTitle),
      primaryEmail: pick(ai.primaryEmail, local.primaryEmail),
      primaryPhone: pick(ai.primaryPhone, local.primaryPhone),
      website: pick(ai.website, local.website),
      address: pick(ai.address, local.address),
      linkedInUrl: pick(ai.linkedInUrl, local.linkedInUrl),
    );
  }
}
