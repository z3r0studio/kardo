import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/models/contact_record.dart';
import '../../settings/domain/ai_parsing_settings.dart';

class AiBusinessCardParserException implements Exception {
  const AiBusinessCardParserException(this.message, {String? userMessage})
    : userMessage = userMessage ?? message;

  final String message;
  final String userMessage;

  @override
  String toString() => message;
}

class AiBusinessCardParseResult {
  const AiBusinessCardParseResult({
    required this.contact,
    required this.confidence,
  });

  final ContactRecord contact;
  final double confidence;

  factory AiBusinessCardParseResult.fromJson(Map<String, dynamic> json) {
    String readString(String key) => (json[key] as String? ?? '').trim();

    return AiBusinessCardParseResult(
      contact: ContactRecord(
        fullName: readString('fullName'),
        company: readString('company'),
        jobTitle: readString('jobTitle'),
        primaryEmail: readString('primaryEmail'),
        primaryPhone: readString('primaryPhone'),
        website: readString('website'),
        address: readString('address'),
      ),
      confidence: ((json['confidence'] as num?)?.toDouble() ?? 0.7).clamp(
        0.0,
        0.99,
      ),
    );
  }
}

class AiBusinessCardParserService {
  AiBusinessCardParserService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<AiBusinessCardParseResult> parseText({
    required AiParsingSettings settings,
    required String rawText,
    required String normalizedText,
    required ContactRecord localContact,
  }) async {
    if (!settings.isReady) {
      throw const AiBusinessCardParserException(
        'AI parsing is not ready yet.',
        userMessage: 'Add your AI key first.',
      );
    }

    try {
      return switch (settings.provider) {
        AiParsingProvider.openai => _parseWithOpenAi(
          settings: settings,
          rawText: rawText,
          normalizedText: normalizedText,
          localContact: localContact,
        ),
        AiParsingProvider.gemini => _parseWithGemini(
          settings: settings,
          rawText: rawText,
          normalizedText: normalizedText,
          localContact: localContact,
        ),
        AiParsingProvider.claude => _parseWithClaude(
          settings: settings,
          rawText: rawText,
          normalizedText: normalizedText,
          localContact: localContact,
        ),
      };
    } on AiBusinessCardParserException {
      rethrow;
    } on FormatException {
      throw AiBusinessCardParserException(
        '${settings.provider.label} returned invalid JSON.',
        userMessage:
            '${settings.provider.label} sent back something we could not read. Try again.',
      );
    } on TypeError {
      throw AiBusinessCardParserException(
        '${settings.provider.label} returned an unexpected response shape.',
        userMessage:
            '${settings.provider.label} replied in an unexpected format. Try again.',
      );
    }
  }

  Future<void> verify(AiParsingSettings settings) async {
    await parseText(
      settings: settings.copyWith(enabled: true),
      rawText:
          'ACME SOLUTIONS\nJohn Doe\nProduct Manager\njohn@acme.com\nwww.acme.com\n+1 555 123 4567',
      normalizedText:
          'ACME SOLUTIONS\nJohn Doe\nProduct Manager\njohn@acme.com\nwww.acme.com\n+1 555 123 4567',
      localContact: const ContactRecord(
        fullName: 'John Doe',
        company: 'ACME SOLUTIONS',
        jobTitle: 'Product Manager',
        primaryEmail: 'john@acme.com',
        primaryPhone: '+1 555 123 4567',
        website: 'www.acme.com',
        address: '',
      ),
    );
  }

  Future<AiBusinessCardParseResult> _parseWithOpenAi({
    required AiParsingSettings settings,
    required String rawText,
    required String normalizedText,
    required ContactRecord localContact,
  }) async {
    final response = await _sendRequest(
      providerLabel: 'OpenAI',
      request: () => _client.post(
        Uri.parse('https://api.openai.com/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer ${settings.apiKey.trim()}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': settings.resolvedModel,
          'temperature': 0,
          'messages': [
            {
              'role': 'developer',
              'content':
                  'Extract one contact from business card OCR text and return only the requested JSON.',
            },
            {
              'role': 'user',
              'content': _prompt(
                rawText: rawText,
                normalizedText: normalizedText,
                localContact: localContact,
              ),
            },
          ],
          'response_format': {
            'type': 'json_schema',
            'json_schema': {
              'name': 'business_card_contact',
              'strict': true,
              'schema': _openAiResponseSchema(),
            },
          },
        }),
      ),
    );

    final data = _decodeResponse(response, providerLabel: 'OpenAI');
    final choice = (data['choices'] as List<dynamic>? ?? const []).firstOrNull;
    final message = choice is Map<String, dynamic>
        ? choice['message'] as Map<String, dynamic>?
        : null;
    if (message == null) {
      throw const AiBusinessCardParserException(
        'OpenAI returned an empty response.',
        userMessage: 'OpenAI did not return a result. Try again.',
      );
    }

    final refusal = message['refusal'] as String?;
    if (refusal != null && refusal.trim().isNotEmpty) {
      throw AiBusinessCardParserException(refusal);
    }

    final content = message['content'];
    if (content is String && content.trim().isNotEmpty) {
      return AiBusinessCardParseResult.fromJson(
        jsonDecode(content) as Map<String, dynamic>,
      );
    }

    if (content is List) {
      for (final item in content) {
        final text = (item as Map<String, dynamic>)['text'] as String?;
        if (text != null && text.trim().isNotEmpty) {
          return AiBusinessCardParseResult.fromJson(
            jsonDecode(text) as Map<String, dynamic>,
          );
        }
      }
    }

    throw const AiBusinessCardParserException(
      'OpenAI did not return structured contact data.',
      userMessage: 'OpenAI sent back something we could not use. Try again.',
    );
  }

  Future<AiBusinessCardParseResult> _parseWithGemini({
    required AiParsingSettings settings,
    required String rawText,
    required String normalizedText,
    required ContactRecord localContact,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/${settings.resolvedModel}:generateContent?key=${Uri.encodeQueryComponent(settings.apiKey.trim())}',
    );
    final response = await _sendRequest(
      providerLabel: 'Gemini',
      request: () => _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'text': _prompt(
                    rawText: rawText,
                    normalizedText: normalizedText,
                    localContact: localContact,
                  ),
                },
              ],
            },
          ],
          'generationConfig': {
            'temperature': 0,
            'responseMimeType': 'application/json',
            'responseSchema': _geminiResponseSchema(),
          },
        }),
      ),
    );

    final data = _decodeResponse(response, providerLabel: 'Gemini');
    final candidates = data['candidates'] as List<dynamic>? ?? const [];
    if (candidates.isEmpty) {
      final promptFeedback =
          data['promptFeedback'] as Map<String, dynamic>? ?? const {};
      final blockReason = (promptFeedback['blockReason'] as String? ?? '')
          .trim();
      if (blockReason.isNotEmpty) {
        throw AiBusinessCardParserException(
          'Gemini blocked the request: $blockReason',
          userMessage:
              'Gemini blocked that test request. Try again in a moment.',
        );
      }
      throw const AiBusinessCardParserException(
        'Gemini returned an empty response.',
        userMessage: 'Gemini did not return a result. Try again.',
      );
    }

    final firstCandidate = candidates.first as Map<String, dynamic>;
    final content = firstCandidate['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>? ?? const [];
    final text = parts.firstOrNull is Map<String, dynamic>
        ? (parts.first as Map<String, dynamic>)['text'] as String?
        : null;
    if (text == null || text.trim().isEmpty) {
      throw const AiBusinessCardParserException(
        'Gemini did not return structured contact data.',
        userMessage: 'Gemini sent back something we could not use. Try again.',
      );
    }

    return AiBusinessCardParseResult.fromJson(
      jsonDecode(text) as Map<String, dynamic>,
    );
  }

  Future<AiBusinessCardParseResult> _parseWithClaude({
    required AiParsingSettings settings,
    required String rawText,
    required String normalizedText,
    required ContactRecord localContact,
  }) async {
    final response = await _sendRequest(
      providerLabel: 'Claude',
      request: () => _client.post(
        Uri.parse('https://api.anthropic.com/v1/messages'),
        headers: {
          'x-api-key': settings.apiKey.trim(),
          'anthropic-version': '2023-06-01',
          'content-type': 'application/json',
        },
        body: jsonEncode({
          'model': settings.resolvedModel,
          'max_tokens': 400,
          'temperature': 0,
          'system':
              'Extract one contact from business card OCR text. Return only valid JSON with the exact requested fields and no markdown.',
          'messages': [
            {
              'role': 'user',
              'content': _claudePrompt(
                rawText: rawText,
                normalizedText: normalizedText,
                localContact: localContact,
              ),
            },
          ],
        }),
      ),
    );

    final data = _decodeResponse(response, providerLabel: 'Claude');
    final content = data['content'] as List<dynamic>? ?? const [];
    for (final item in content) {
      if (item is! Map<String, dynamic>) {
        continue;
      }

      final type = item['type'] as String? ?? '';
      final text = item['text'] as String? ?? '';
      if (type == 'text' && text.trim().isNotEmpty) {
        return AiBusinessCardParseResult.fromJson(
          jsonDecode(text.trim()) as Map<String, dynamic>,
        );
      }
    }

    throw const AiBusinessCardParserException(
      'Claude did not return structured contact data.',
      userMessage: 'Claude sent back something we could not use. Try again.',
    );
  }

  Future<http.Response> _sendRequest({
    required String providerLabel,
    required Future<http.Response> Function() request,
  }) async {
    try {
      return await request().timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw AiBusinessCardParserException(
        '$providerLabel request timed out.',
        userMessage: 'Could not reach $providerLabel right now. Try again.',
      );
    } on SocketException {
      throw AiBusinessCardParserException(
        '$providerLabel network error.',
        userMessage: 'Check your connection, then try $providerLabel again.',
      );
    } on http.ClientException {
      throw AiBusinessCardParserException(
        '$providerLabel client error.',
        userMessage: 'Could not reach $providerLabel right now. Try again.',
      );
    }
  }

  Map<String, dynamic> _decodeResponse(
    http.Response response, {
    required String providerLabel,
  }) {
    final body = response.body.trim();
    late final Map<String, dynamic> json;
    if (body.isEmpty) {
      json = <String, dynamic>{};
    } else {
      try {
        json = jsonDecode(body) as Map<String, dynamic>;
      } on FormatException {
        throw AiBusinessCardParserException(
          '$providerLabel returned a non-JSON response.',
          userMessage: 'Could not read the $providerLabel reply. Try again.',
        );
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json;
    }

    final error = json['error'] as Map<String, dynamic>?;
    final message =
        error?['message'] as String? ?? '$providerLabel rejected this request.';
    final errorCode = '${error?['code'] ?? ''}'.toLowerCase();
    final errorType =
        (error?['type'] as String? ?? error?['status'] as String? ?? '')
            .toLowerCase();
    final loweredMessage = message.toLowerCase();

    if (response.statusCode == 401 ||
        loweredMessage.contains('incorrect api key') ||
        loweredMessage.contains('invalid api key') ||
        loweredMessage.contains('invalid authentication')) {
      throw AiBusinessCardParserException(
        message,
        userMessage: 'That key was rejected. Paste it again and try once more.',
      );
    }

    if (response.statusCode == 429 &&
        (errorCode.contains('quota') ||
            errorType.contains('quota') ||
            loweredMessage.contains('quota') ||
            loweredMessage.contains('billing') ||
            loweredMessage.contains('credit') ||
            loweredMessage.contains('limit'))) {
      throw AiBusinessCardParserException(
        message,
        userMessage:
            'Your $providerLabel API account needs billing or credits before this can work.',
      );
    }

    if (response.statusCode == 404 ||
        loweredMessage.contains('model') && loweredMessage.contains('not')) {
      throw AiBusinessCardParserException(
        message,
        userMessage:
            'This $providerLabel account cannot use that model right now.',
      );
    }

    if (response.statusCode == 400 &&
        (loweredMessage.contains('api key') ||
            loweredMessage.contains('api_key') ||
            loweredMessage.contains('permission') ||
            loweredMessage.contains('credential'))) {
      throw AiBusinessCardParserException(
        message,
        userMessage:
            'That $providerLabel key could not be used for this request.',
      );
    }

    if (response.statusCode == 400 &&
        (loweredMessage.contains('invalid json payload') ||
            loweredMessage.contains('unknown name') ||
            loweredMessage.contains('response_schema'))) {
      throw AiBusinessCardParserException(
        message,
        userMessage: '$providerLabel rejected this test request. Try again.',
      );
    }

    throw AiBusinessCardParserException(
      message,
      userMessage: 'Could not connect to $providerLabel right now. Try again.',
    );
  }

  String _prompt({
    required String rawText,
    required String normalizedText,
    required ContactRecord localContact,
  }) {
    return '''
Extract contact fields from this business card OCR text.

Rules:
- Return exactly one person.
- Prefer the human name over company or brand text.
- Do not put phone numbers into company or job title.
- Do not put phones, emails, or websites into address.
- Keep fields empty when unsure instead of guessing.
- Preserve the original casing when it looks intentional.
- Use the local parser values as hints only, not truth.

Return JSON matching the requested schema.

Raw OCR text:
$rawText

Normalized OCR text:
$normalizedText

Local parser hint:
${jsonEncode(localContact.toJson())}
''';
  }

  String _claudePrompt({
    required String rawText,
    required String normalizedText,
    required ContactRecord localContact,
  }) {
    return '''
${_prompt(
      rawText: rawText,
      normalizedText: normalizedText,
      localContact: localContact,
    )}

Return only this JSON object shape:
{"fullName":"","company":"","jobTitle":"","primaryEmail":"","primaryPhone":"","website":"","address":"","confidence":0.0}
''';
  }

  Map<String, dynamic> _openAiResponseSchema() {
    return {
      'type': 'object',
      'additionalProperties': false,
      'required': [
        'fullName',
        'company',
        'jobTitle',
        'primaryEmail',
        'primaryPhone',
        'website',
        'address',
        'confidence',
      ],
      'properties': {
        'fullName': {'type': 'string'},
        'company': {'type': 'string'},
        'jobTitle': {'type': 'string'},
        'primaryEmail': {'type': 'string'},
        'primaryPhone': {'type': 'string'},
        'website': {'type': 'string'},
        'address': {'type': 'string'},
        'confidence': {'type': 'number'},
      },
    };
  }

  Map<String, dynamic> _geminiResponseSchema() {
    return {
      'type': 'object',
      'required': [
        'fullName',
        'company',
        'jobTitle',
        'primaryEmail',
        'primaryPhone',
        'website',
        'address',
        'confidence',
      ],
      'properties': {
        'fullName': {'type': 'string'},
        'company': {'type': 'string'},
        'jobTitle': {'type': 'string'},
        'primaryEmail': {'type': 'string'},
        'primaryPhone': {'type': 'string'},
        'website': {'type': 'string'},
        'address': {'type': 'string'},
        'confidence': {'type': 'number'},
      },
    };
  }
}

extension<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
