import 'package:flutter_test/flutter_test.dart';
import 'package:kardo_contact_scanner/core/models/contact_record.dart';
import 'package:kardo_contact_scanner/features/scans/domain/parsed_business_card.dart';
import 'package:kardo_contact_scanner/features/scans/services/ai_business_card_parser_service.dart';
import 'package:kardo_contact_scanner/features/scans/services/business_card_parser_service.dart';
import 'package:kardo_contact_scanner/features/scans/services/hybrid_business_card_parser_service.dart';
import 'package:kardo_contact_scanner/features/settings/domain/ai_parsing_settings.dart';

void main() {
  group('HybridBusinessCardParserService', () {
    test('uses local parser when AI is disabled', () async {
      final service = HybridBusinessCardParserService(
        localParser: BusinessCardParserService(),
        aiParser: _FakeAiBusinessCardParserService(),
      );

      final result = await service.parse(
        'ACME SOLUTIONS LTD\nJohn Doe\nSenior Product Manager\njohn@acme.com\nwww.acme.com\n+234 801 234 5678',
        settings: const AiParsingSettings.disabled(),
      );

      expect(result.parseMode, BusinessCardParseMode.local);
      expect(result.contact.fullName, 'John Doe');
    });

    test('merges AI fields when AI parsing succeeds', () async {
      final service = HybridBusinessCardParserService(
        localParser: BusinessCardParserService(),
        aiParser: _FakeAiBusinessCardParserService(
          result: const AiBusinessCardParseResult(
            contact: ContactRecord(
              fullName: 'Sophie Smith',
              company: 'RealLiving Real Estate',
              jobTitle: 'REALTOR',
              primaryEmail: 'sophie@mywebsite.com',
              primaryPhone: '804-368-5864',
              website: 'www.mywebsite.com',
              address: '123 main street., anytown, usa. 33609',
            ),
            confidence: 0.93,
          ),
        ),
      );

      final result = await service.parse(
        'RealLiving\nRealEstate\n804-368-5864\n816-564-8978\nsophie@mywebsite.com\nwww.mywebsite.com\nSophie Smith\nREALTOR\n123 main street.\nanytown, usa. 33609',
        settings: const AiParsingSettings(
          enabled: true,
          provider: AiParsingProvider.openai,
          apiKey: 'sk-test-123',
          model: 'gpt-4.1-mini',
        ),
      );

      expect(result.parseMode, BusinessCardParseMode.ai);
      expect(result.contact.fullName, 'Sophie Smith');
      expect(result.contact.jobTitle, 'REALTOR');
      expect(result.contact.company, 'RealLiving Real Estate');
      expect(result.contact.website, 'www.mywebsite.com');
      expect(result.confidence, 0.93);
      expect(result.linkedinSuggestions, isNotEmpty);
    });

    test('preserves a locally extracted LinkedIn profile URL after AI merge', () async {
      final service = HybridBusinessCardParserService(
        localParser: BusinessCardParserService(),
        aiParser: _FakeAiBusinessCardParserService(
          result: const AiBusinessCardParseResult(
            contact: ContactRecord(
              fullName: 'Michael T. Anderson',
              company: 'Altitude Consulting Group',
              jobTitle: 'Managing Partner',
              primaryEmail: 'michael.anderson@altitudecg.com',
              primaryPhone: '+1 (617) 555-2678',
              website: 'www.altitudecg.com',
              address: '',
            ),
            confidence: 0.9,
          ),
        ),
      );

      final result = await service.parse(
        'Michael T. Anderson\nManaging Partner\nAltitude Consulting Group\nmichael.anderson@altitudecg.com\n+1 (617) 555-2678\nlinkedin.com/in/michael-t-anderson\nwww.altitudecg.com',
        settings: const AiParsingSettings(
          enabled: true,
          provider: AiParsingProvider.gemini,
          apiKey: 'gemini-test-key',
          model: 'gemini-2.5-flash',
        ),
      );

      expect(
        result.contact.linkedInUrl,
        'https://linkedin.com/in/michael-t-anderson',
      );
      expect(result.linkedinSuggestions, isEmpty);
    });

    test('falls back to local parser when AI parsing fails', () async {
      final service = HybridBusinessCardParserService(
        localParser: BusinessCardParserService(),
        aiParser: _FakeAiBusinessCardParserService(
          error: const AiBusinessCardParserException('bad key'),
        ),
      );

      final result = await service.parse(
        'ACME SOLUTIONS LTD\nJohn Doe\nSenior Product Manager\njohn@acme.com\nwww.acme.com\n+234 801 234 5678',
        settings: const AiParsingSettings(
          enabled: true,
          provider: AiParsingProvider.openai,
          apiKey: 'sk-test-123',
          model: 'gpt-4.1-mini',
        ),
      );

      expect(result.parseMode, BusinessCardParseMode.localFallback);
      expect(result.contact.fullName, 'John Doe');
      expect(result.contact.company, 'ACME SOLUTIONS LTD');
    });
  });
}

class _FakeAiBusinessCardParserService extends AiBusinessCardParserService {
  _FakeAiBusinessCardParserService({this.result, this.error});

  final AiBusinessCardParseResult? result;
  final AiBusinessCardParserException? error;

  @override
  Future<AiBusinessCardParseResult> parseText({
    required AiParsingSettings settings,
    required String rawText,
    required String normalizedText,
    required ContactRecord localContact,
  }) async {
    if (error != null) {
      throw error!;
    }

    return result ??
        AiBusinessCardParseResult(contact: localContact, confidence: 0.8);
  }
}
