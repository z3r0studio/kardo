import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kardo_contact_scanner/core/models/contact_record.dart';
import 'package:kardo_contact_scanner/features/scans/services/ai_business_card_parser_service.dart';
import 'package:kardo_contact_scanner/features/settings/domain/ai_parsing_settings.dart';

void main() {
  group('AiBusinessCardParserService', () {
    test('maps quota failures to a billing message', () async {
      final service = AiBusinessCardParserService(
        client: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'error': {
                'message':
                    'You exceeded your current quota, please check your plan and billing details.',
                'type': 'insufficient_quota',
                'code': 'insufficient_quota',
              },
            }),
            429,
          );
        }),
      );

      expect(
        () => service.verify(
          const AiParsingSettings(
            enabled: true,
            provider: AiParsingProvider.openai,
            apiKey: 'sk-test-123',
            model: 'gpt-4o-mini',
          ),
        ),
        throwsA(
          isA<AiBusinessCardParserException>().having(
            (error) => error.userMessage,
            'userMessage',
            'Your OpenAI API account needs billing or credits before this can work.',
          ),
        ),
      );
    });

    test('maps invalid keys to a paste-again message', () async {
      final service = AiBusinessCardParserService(
        client: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'error': {
                'message': 'Incorrect API key provided.',
                'type': 'invalid_request_error',
                'code': 'invalid_api_key',
              },
            }),
            401,
          );
        }),
      );

      expect(
        () => service.parseText(
          settings: const AiParsingSettings(
            enabled: true,
            provider: AiParsingProvider.openai,
            apiKey: 'sk-test-123',
            model: 'gpt-4o-mini',
          ),
          rawText: 'John Doe\njohn@acme.com',
          normalizedText: 'John Doe\njohn@acme.com',
          localContact: const ContactRecord(
            fullName: 'John Doe',
            company: '',
            jobTitle: '',
            primaryEmail: 'john@acme.com',
            primaryPhone: '',
            website: '',
            address: '',
          ),
        ),
        throwsA(
          isA<AiBusinessCardParserException>().having(
            (error) => error.userMessage,
            'userMessage',
            'That key was rejected. Paste it again and try once more.',
          ),
        ),
      );
    });

    test('maps non-json Gemini failures to a readable message', () async {
      final service = AiBusinessCardParserService(
        client: MockClient((request) async {
          return http.Response('<html>forbidden</html>', 403);
        }),
      );

      expect(
        () => service.parseText(
          settings: const AiParsingSettings(
            enabled: true,
            provider: AiParsingProvider.gemini,
            apiKey: 'gemini-test-key',
            model: 'gemini-2.5-flash',
          ),
          rawText: 'John Doe\njohn@acme.com',
          normalizedText: 'John Doe\njohn@acme.com',
          localContact: const ContactRecord(
            fullName: 'John Doe',
            company: '',
            jobTitle: '',
            primaryEmail: 'john@acme.com',
            primaryPhone: '',
            website: '',
            address: '',
          ),
        ),
        throwsA(
          isA<AiBusinessCardParserException>().having(
            (error) => error.userMessage,
            'userMessage',
            'Could not read the Gemini reply. Try again.',
          ),
        ),
      );
    });

    test('parses Claude JSON responses with Anthropic headers', () async {
      late http.Request capturedRequest;
      final service = AiBusinessCardParserService(
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({
              'content': [
                {
                  'type': 'text',
                  'text': jsonEncode({
                    'fullName': 'John Doe',
                    'company': 'Acme',
                    'jobTitle': 'Manager',
                    'primaryEmail': 'john@acme.com',
                    'primaryPhone': '123',
                    'website': 'acme.com',
                    'address': 'Somewhere',
                    'confidence': 0.91,
                  }),
                },
              ],
            }),
            200,
          );
        }),
      );

      final result = await service.parseText(
        settings: const AiParsingSettings(
          enabled: true,
          provider: AiParsingProvider.claude,
          apiKey: 'claude-test-key',
          model: 'claude-3-haiku-20240307',
        ),
        rawText: 'John Doe\njohn@acme.com',
        normalizedText: 'John Doe\njohn@acme.com',
        localContact: const ContactRecord(
          fullName: 'John Doe',
          company: '',
          jobTitle: '',
          primaryEmail: 'john@acme.com',
          primaryPhone: '',
          website: '',
          address: '',
        ),
      );

      expect(capturedRequest.url.toString(), 'https://api.anthropic.com/v1/messages');
      expect(capturedRequest.headers['x-api-key'], 'claude-test-key');
      expect(capturedRequest.headers['anthropic-version'], '2023-06-01');
      expect(result.contact.fullName, 'John Doe');
      expect(result.confidence, 0.91);
    });

    test('sends lowercase JSON schema types to Gemini REST API', () async {
      late Map<String, dynamic> requestBody;
      final service = AiBusinessCardParserService(
        client: MockClient((request) async {
          requestBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {
                        'text': jsonEncode({
                          'fullName': 'John Doe',
                          'company': 'Acme',
                          'jobTitle': 'Manager',
                          'primaryEmail': 'john@acme.com',
                          'primaryPhone': '123',
                          'website': 'acme.com',
                          'address': 'Somewhere',
                          'confidence': 0.9,
                        }),
                      },
                    ],
                  },
                },
              ],
            }),
            200,
          );
        }),
      );

      await service.parseText(
        settings: const AiParsingSettings(
          enabled: true,
          provider: AiParsingProvider.gemini,
          apiKey: 'gemini-test-key',
          model: 'gemini-2.5-flash',
        ),
        rawText: 'John Doe\njohn@acme.com',
        normalizedText: 'John Doe\njohn@acme.com',
        localContact: const ContactRecord(
          fullName: 'John Doe',
          company: '',
          jobTitle: '',
          primaryEmail: 'john@acme.com',
          primaryPhone: '',
          website: '',
          address: '',
        ),
      );

      final generationConfig =
          requestBody['generationConfig'] as Map<String, dynamic>;
      final responseSchema =
          generationConfig['responseSchema'] as Map<String, dynamic>;
      final properties =
          responseSchema['properties'] as Map<String, dynamic>;

      expect(responseSchema['type'], 'object');
        expect(responseSchema.containsKey('additionalProperties'), isFalse);
      expect(properties['fullName'], {'type': 'string'});
      expect(properties['confidence'], {'type': 'number'});
    });

      test('handles Gemini numeric error codes without crashing', () async {
        final service = AiBusinessCardParserService(
          client: MockClient((request) async {
            return http.Response(
              jsonEncode({
                'error': {
                  'code': 400,
                  'message':
                      'Invalid JSON payload received. Unknown name "additionalProperties" at \'generation_config.response_schema\': Cannot find field.',
                  'status': 'INVALID_ARGUMENT',
                },
              }),
              400,
            );
          }),
        );

        expect(
          () => service.parseText(
            settings: const AiParsingSettings(
              enabled: true,
              provider: AiParsingProvider.gemini,
              apiKey: 'gemini-test-key',
              model: 'gemini-2.5-flash',
            ),
            rawText: 'John Doe\njohn@acme.com',
            normalizedText: 'John Doe\njohn@acme.com',
            localContact: const ContactRecord(
              fullName: 'John Doe',
              company: '',
              jobTitle: '',
              primaryEmail: 'john@acme.com',
              primaryPhone: '',
              website: '',
              address: '',
            ),
          ),
          throwsA(
            isA<AiBusinessCardParserException>().having(
              (error) => error.userMessage,
              'userMessage',
              'Gemini rejected this test request. Try again.',
            ),
          ),
        );
      });
  });
}
